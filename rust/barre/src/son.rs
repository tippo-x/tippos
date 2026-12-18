//! Le volume sans processus fils : le protocole natif de PulseAudio, que PipeWire parle aussi (`$XDG_RUNTIME_DIR/pulse/native`).
//! Une seule connexion dort sur `read` jusqu'à un événement du serveur ; rien n'est lancé, rien n'est interrogé au repos.
use std::{io::{Read, Write}, os::unix::net::UnixStream, time::Duration};

const VERSION: u32 = 35;
const INVALIDE: u32 = 0xFFFF_FFFF;
const NORME: u32 = 0x10000; // 100 %
// Numéros de commandes de pulsecore/native-common.h
const ERREUR: u32 = 0;
const REPONSE: u32 = 2;
const AUTH: u32 = 8;
const NOM_CLIENT: u32 = 9;
const INFO_SERVEUR: u32 = 20;
const INFO_SORTIE: u32 = 21;
const INFO_SORTIES: u32 = 22;
const ABONNER: u32 = 35;
const REGLER_VOLUME: u32 = 36;
const REGLER_MUET: u32 = 39;
const SORTIE_PAR_DEFAUT: u32 = 44;
const EVENEMENT: u32 = 66;
const MASQUE_SORTIE_SERVEUR: u32 = 0x0001 | 0x0080;

fn u32_(v: &mut Vec<u8>, x: u32) { v.push(b'L'); v.extend(x.to_be_bytes()) }
fn texte(v: &mut Vec<u8>, s: &str) { v.push(b't'); v.extend(s.as_bytes()); v.push(0) }

/// Lit une réponse du serveur, champ après champ.
struct Lecteur<'a>(&'a [u8]);
impl Lecteur<'_> {
    fn marque(&mut self, m: u8) -> Option<()> { if *self.0.first()? == m { self.0 = &self.0[1..]; Some(()) } else { None } }
    fn u32(&mut self) -> Option<u32> { self.marque(b'L')?; let (a, r) = self.0.split_first_chunk::<4>()?; self.0 = r; Some(u32::from_be_bytes(*a)) }
    fn chaine(&mut self) -> Option<Option<String>> {
        match *self.0.first()? {
            b'N' => { self.0 = &self.0[1..]; Some(None) }
            b't' => { let fin = self.0.iter().position(|&c| c == 0)?; let s = String::from_utf8_lossy(&self.0[1..fin]).into_owned(); self.0 = &self.0[fin + 1..]; Some(Some(s)) }
            _ => None,
        }
    }
    fn saute(&mut self, m: u8, n: usize) -> Option<()> { self.marque(m)?; self.0 = self.0.get(n..)?; Some(()) }
    fn nombre_de_voies(&mut self, m: u8) -> Option<usize> { self.marque(m)?; let n = *self.0.first()? as usize; self.0 = &self.0[1..]; Some(n) }
    /// Liste de propriétés : (clé, longueur, données) jusqu'à la marque de fin.
    fn proprietes(&mut self) -> Option<()> {
        self.marque(b'P')?;
        loop {
            match *self.0.first()? {
                b'N' => { self.0 = &self.0[1..]; return Some(()) }
                b't' => { self.chaine()?; self.u32()?; self.marque(b'x')?; let (a, r) = self.0.split_first_chunk::<4>()?; self.0 = r.get(u32::from_be_bytes(*a) as usize..)?; }
                _ => return None,
            }
        }
    }
    fn booleen(&mut self) -> Option<bool> { let b = *self.0.first()?; self.0 = &self.0[1..]; match b { b'1' => Some(true), b'0' => Some(false), _ => None } }
}

/// Une sortie sonore : nom technique et description lisible.
#[derive(Clone, Debug, PartialEq, Default)]
pub struct Sortie { pub nom: String, pub description: String }

/// Une entrée de la liste des sorties, champ par champ comme `sink_fill_tagstruct` de PulseAudio (protocole 35).
fn entree(l: &mut Lecteur) -> Option<Sortie> {
    l.u32()?; let nom = l.chaine()??; let description = l.chaine()?.unwrap_or_default();
    l.saute(b'a', 6)?;
    let n = l.nombre_de_voies(b'm')?; l.0 = l.0.get(n..)?;
    l.u32()?;
    let n = l.nombre_de_voies(b'v')?; l.0 = l.0.get(4 * n..)?;
    l.booleen()?;
    l.u32()?; l.chaine()?; // moniteur : rang, nom
    l.saute(b'U', 8)?; l.chaine()?; l.u32()?; // latence, pilote, drapeaux
    l.proprietes()?; l.saute(b'U', 8)?;
    l.saute(b'V', 4)?; l.u32()?; l.u32()?; l.u32()?; // volume de base, état, pas de volume, carte
    for _ in 0..l.u32()? { l.chaine()?; l.chaine()?; l.u32()?; l.u32()?; l.chaine()?; l.u32()?; } // ports : nom, description, priorité, disponibilité, groupe, type
    l.chaine()?; // port actif
    for _ in 0..l.nombre_de_voies(b'B')? { l.marque(b'f')?; l.saute(b'B', 1)?; l.proprietes()?; } // formats
    Some(Sortie { nom, description })
}

pub struct Pulse { s: UnixStream, tag: u32, pub change: bool }

fn cookie() -> Vec<u8> {
    let maison = std::env::var("HOME").unwrap_or_default();
    let f = std::env::var("PULSE_COOKIE").unwrap_or_else(|_| format!("{maison}/.config/pulse/cookie"));
    let mut c = std::fs::read(f).unwrap_or_default();
    c.resize(256, 0);
    c
}

/// Corps d'une réponse « informations de sortie ».
fn analyse(r: &[u8]) -> Option<(String, u32, bool, Vec<u32>)> {
    let mut l = Lecteur(r);
    l.u32()?; let nom = l.chaine()??; l.chaine()?; // rang, nom, description (le rang vient en premier)
    l.saute(b'a', 6)?;
    let n = l.nombre_de_voies(b'm')?; l.0 = l.0.get(n..)?; // plan des voies
    l.u32()?; // module
    let n = l.nombre_de_voies(b'v')?;
    let v: Vec<u32> = (0..n).map(|i| l.0.get(4 * i..4 * i + 4).map(|a| u32::from_be_bytes(a.try_into().unwrap_or_default()))).collect::<Option<_>>()?;
    l.0 = l.0.get(4 * n..)?;
    let muet = l.booleen()?;
    let moyenne = if v.is_empty() { 0 } else { v.iter().map(|x| *x as u64).sum::<u64>() / v.len() as u64 };
    Some((nom, ((moyenne * 100 + NORME as u64 / 2) / NORME as u64) as u32, muet, v))
}

impl Pulse {
    pub fn connecter() -> Option<Pulse> {
        let chemin = match std::env::var("PULSE_SERVER") { Ok(s) if s.starts_with("unix:") => s[5..].to_owned(), _ => format!("{}/pulse/native", std::env::var("XDG_RUNTIME_DIR").ok()?) };
        let s = UnixStream::connect(chemin).ok()?;
        s.set_read_timeout(Some(Duration::from_secs(3))).ok()?;
        s.set_write_timeout(Some(Duration::from_secs(3))).ok()?;
        let mut p = Pulse { s, tag: 0, change: false };
        let c = cookie();
        p.appeler(AUTH, |m| { u32_(m, VERSION); m.push(b'x'); m.extend(256u32.to_be_bytes()); m.extend(&c) })?;
        p.appeler(NOM_CLIENT, |m| {
            m.push(b'P');
            texte(m, "application.name"); u32_(m, 13); m.push(b'x'); m.extend(13u32.to_be_bytes()); m.extend(b"tippos-barre\0");
            m.push(b'N');
        })?;
        Some(p)
    }
    fn envoyer(&mut self, charge: &[u8]) -> Option<()> {
        let mut t = Vec::with_capacity(20 + charge.len());
        t.extend((charge.len() as u32).to_be_bytes()); t.extend(INVALIDE.to_be_bytes()); t.extend([0u8; 12]);
        t.extend(charge);
        self.s.write_all(&t).ok()
    }
    /// Un paquet entier : sa charge utile (les paquets de données audio ne nous concernent pas).
    pub fn lire(&mut self) -> Option<Vec<u8>> {
        let mut d = [0u8; 20];
        self.s.read_exact(&mut d).ok()?;
        let mut charge = vec![0u8; u32::from_be_bytes(d[0..4].try_into().ok()?) as usize];
        self.s.read_exact(&mut charge).ok()?;
        Some(charge)
    }
    /// Envoie une commande et rend le corps de sa réponse ; les événements croisés en chemin sont notés dans `change`.
    fn appeler(&mut self, commande: u32, corps: impl FnOnce(&mut Vec<u8>)) -> Option<Vec<u8>> {
        self.tag += 1;
        let tag = self.tag;
        let mut m = Vec::new();
        u32_(&mut m, commande); u32_(&mut m, tag); corps(&mut m);
        self.envoyer(&m)?;
        loop {
            let c = self.lire()?;
            let mut l = Lecteur(&c);
            let (cmd, t) = (l.u32()?, l.u32()?);
            match cmd {
                REPONSE if t == tag => return Some(l.0.to_vec()),
                ERREUR if t == tag => return None,
                EVENEMENT => self.change |= self.evenement(l.0),
                _ => {}
            }
        }
    }
    /// Vrai si l'événement touche une sortie sonore ou le choix de la sortie par défaut.
    pub fn evenement(&self, corps: &[u8]) -> bool {
        let mut l = Lecteur(corps);
        l.u32().is_some_and(|e| matches!(e & 0xF, 0 | 7))
    }
    /// Commande d'un paquet reçu hors réponse : `Some(corps)` si c'est un événement.
    pub fn corps_evenement(charge: &[u8]) -> Option<Vec<u8>> {
        let mut l = Lecteur(charge);
        (l.u32()? == EVENEMENT).then(|| { l.u32(); l.0.to_vec() })
    }
    pub fn abonner(&mut self) -> Option<()> { self.appeler(ABONNER, |m| u32_(m, MASQUE_SORTIE_SERVEUR)).map(|_| ()) }
    /// Nom de la sortie par défaut, d'après les informations du serveur.
    fn sortie(&mut self) -> Option<String> {
        let r = self.appeler(INFO_SERVEUR, |_| {})?;
        let mut l = Lecteur(&r);
        for _ in 0..4 { l.chaine()?; } // nom, version, utilisateur, machine
        l.saute(b'a', 6)?; // format d'échantillon
        l.chaine()?
    }
    /// Nom, volume moyen en pour cent, état muet et volumes par voie (65536 = 100 %) d'une sortie.
    fn etat(&mut self, nom: &str) -> Option<(String, u32, bool, Vec<u32>)> {
        let r = self.appeler(INFO_SORTIE, |m| { u32_(m, INVALIDE); texte(m, nom) })?;
        let e = analyse(&r);
        if e.is_none() && std::env::var_os("TIPPOS_JOURNAL").is_some() { eprintln!("son : réponse non comprise ({} octets) : {}", r.len(), r.iter().map(|o| format!("{o:02x}")).collect::<String>()) }
        e
    }
    /// La sortie par défaut : le serveur résout « @DEFAULT_SINK@ » ; sinon on demande son nom d'abord.
    fn sortie_etat(&mut self) -> Option<(String, u32, bool, Vec<u32>)> {
        let direct = self.etat("@DEFAULT_SINK@");
        if direct.is_some() { return direct }
        let nom = self.sortie()?;
        self.etat(&nom)
    }
    /// Les sorties sonores et le nom de celle par défaut. Si une entrée n'est plus comprise, on garde celles d'avant (la première est toujours lisible).
    pub fn sorties(&mut self) -> Option<(Vec<Sortie>, String)> {
        let defaut = self.sortie().unwrap_or_default();
        let r = self.appeler(INFO_SORTIES, |_| {})?;
        let (mut l, mut v) = (Lecteur(&r), vec![]);
        while !l.0.is_empty() {
            match entree(&mut l) {
                Some(s) => v.push(s),
                None => { if std::env::var_os("TIPPOS_JOURNAL").is_some() { eprintln!("son : sortie non comprise après {} entrées : {}", v.len(), l.0.iter().take(200).map(|o| format!("{o:02x}")).collect::<String>()) } break }
            }
        }
        Some((v, defaut))
    }
    pub fn definir_sortie(&mut self, nom: &str) -> Option<()> { self.appeler(SORTIE_PAR_DEFAUT, |m| texte(m, nom)).map(|_| ()) }
    /// Fixe le volume de toutes les voies de la sortie par défaut, en pour cent (0 à 100).
    pub fn regler_volume(&mut self, pct: u32) -> Option<()> {
        let (nom, _, _, v) = self.sortie_etat()?;
        let x = (pct.min(100) as u64 * NORME as u64 / 100) as u32;
        self.appeler(REGLER_VOLUME, |m| { u32_(m, INVALIDE); texte(m, &nom); m.push(b'v'); m.push(v.len() as u8); for _ in &v { m.extend(x.to_be_bytes()) } }).map(|_| ())
    }
    pub fn lire_volume(&mut self) -> Option<(u32, bool)> { self.sortie_etat().map(|(_, p, m, _)| (p, m)) }
    /// Ajoute `delta` pour cent à chaque voie, entre 0 et 100 %.
    pub fn changer_volume(&mut self, delta: i32) -> Option<()> {
        let (nom, _, _, v) = self.sortie_etat()?;
        let pas = delta as i64 * NORME as i64 / 100;
        let v: Vec<u32> = v.iter().map(|x| (*x as i64 + pas).clamp(0, NORME as i64) as u32).collect();
        self.appeler(REGLER_VOLUME, |m| { u32_(m, INVALIDE); texte(m, &nom); m.push(b'v'); m.push(v.len() as u8); for x in &v { m.extend(x.to_be_bytes()) } }).map(|_| ())
    }
    pub fn basculer_muet(&mut self) -> Option<()> {
        let (nom, _, muet, _) = self.sortie_etat()?;
        self.appeler(REGLER_MUET, |m| { u32_(m, INVALIDE); texte(m, &nom); m.push(if muet { b'0' } else { b'1' }) }).map(|_| ())
    }
    /// Reste à l'écoute : `f` reçoit le volume à chaque changement. Rend la main quand la connexion tombe.
    pub fn ecouter(mut self, mut f: impl FnMut(Option<(u32, bool)>)) {
        if self.abonner().is_none() { return }
        let _ = self.s.set_read_timeout(None); // le fil dort ici jusqu'au prochain événement
        f(self.lire_volume()); // même sans sortie : l'icône garde son état par défaut jusqu'à l'apparition d'une sortie
        loop {
            let Some(c) = self.lire() else { return };
            if Pulse::corps_evenement(&c).is_some_and(|b| self.evenement(&b)) { self.change = true }
            if std::mem::take(&mut self.change) {
                let _ = self.s.set_read_timeout(Some(Duration::from_secs(3)));
                f(self.lire_volume());
                self.change = false;
                let _ = self.s.set_read_timeout(None);
            }
        }
    }
}

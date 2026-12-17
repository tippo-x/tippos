//! L'interface D-Bus et l'état du service.
use crate::{reglages::{Machine, PLATEFORME, Profil, remplacer}, veille};
use futures_lite::StreamExt;
use std::{collections::HashMap, path::{Path, PathBuf}, process::Command, sync::{Arc, Mutex, MutexGuard, mpsc}};
use zbus::{Connection, MatchRule, MessageStream, fdo, message::{Header, Type}, object_server::SignalEmitter, proxy::MethodFlags, zvariant::{OwnedValue, Value}};

const ANCIEN: (&str, &str) = ("net.hadess.PowerProfiles", "/net/hadess/PowerProfiles");
const NOUVEAU: (&str, &str) = ("org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles");
const UPOWER: (&str, &str) = ("org.freedesktop.UPower", "/org/freedesktop/UPower");
type Infos = HashMap<&'static str, Value<'static>>;

struct Blocage { cookie: u32, profil: Profil, raison: String, appli: String, qui: String }

/// Ce qu'il faut annoncer sur le bus après un changement.
enum Annonce { Profil(Profil), Blocages(Vec<(Profil, String, String)>), Degrade(&'static str), Libere(u32) }

struct Etat {
    machine: Machine, base: Profil, actif: Profil, batterie: bool, blocages: Vec<Blocage>, degrade: &'static str, suivant: u32,
    fichier: PathBuf, annexes: mpsc::Sender<Annexe>,
}
impl Etat {
    fn passer(&mut self, p: Profil, a: &mut Vec<Annonce>) {
        let avant = self.actif; self.actif = p; self.machine.appliquer(p, self.batterie);
        if p != avant { let _ = self.annexes.send(Annexe::nouvelle(p, avant)); a.push(Annonce::Profil(p)); println!("profil : {}", p.nom()); }
        self.verifier(a);
    }
    fn verifier(&mut self, a: &mut Vec<Annonce>) { let d = self.machine.degrade(self.actif); if d != self.degrade { self.degrade = d; a.push(Annonce::Degrade(d)); } }
    fn annoncer_blocages(&self, a: &mut Vec<Annonce>) { a.push(Annonce::Blocages(self.blocages.iter().map(|b| (b.profil, b.raison.clone(), b.appli.clone())).collect())); }
    /// Choix de l'utilisateur : il efface les demandes des applis et reste au prochain démarrage.
    fn choisir(&mut self, p: Profil) -> Vec<Annonce> {
        let mut a: Vec<Annonce> = self.blocages.drain(..).map(|b| Annonce::Libere(b.cookie)).collect(); if !a.is_empty() { self.annoncer_blocages(&mut a); }
        self.base = p; if let Err(e) = remplacer(&self.fichier, &format!("{}\n", p.nom())) { eprintln!("<4>profil non mémorisé ({e})"); }
        self.passer(p, &mut a); a
    }
    /// Profil dû aux demandes des applis : l'économie l'emporte, sinon la performance, sinon le choix de l'utilisateur.
    fn effectif(&self) -> Profil { if self.blocages.iter().any(|b| b.profil == Profil::Economie) { Profil::Economie } else if self.blocages.is_empty() { self.base } else { Profil::Performance } }
    fn bloquer(&mut self, profil: Profil, raison: String, appli: String, qui: String) -> (u32, Vec<Annonce>) {
        self.suivant = self.suivant.wrapping_add(1).max(1); let cookie = self.suivant; println!("demande {cookie} : {} pour {appli} ({raison})", profil.nom());
        self.blocages.push(Blocage { cookie, profil, raison, appli, qui }); let mut a = vec![]; self.annoncer_blocages(&mut a); self.passer(self.effectif(), &mut a); (cookie, a)
    }
    fn liberer(&mut self, garde: impl Fn(&Blocage) -> bool) -> Vec<Annonce> {
        let mut a: Vec<Annonce> = self.blocages.iter().filter(|b| !garde(b)).map(|b| Annonce::Libere(b.cookie)).collect(); if a.is_empty() { return a; }
        self.blocages.retain(garde); self.annoncer_blocages(&mut a); self.passer(self.effectif(), &mut a); a
    }
}

#[derive(Clone)]
pub struct Service { etat: Arc<Mutex<Etat>>, bus: Connection }
impl Service {
    fn etat(&self) -> MutexGuard<'_, Etat> { self.etat.lock().unwrap_or_else(|e| e.into_inner()) }
    async fn annoncer(&self, annonces: Vec<Annonce>) {
        for (interface, chemin) in [ANCIEN, NOUVEAU] {
            let mut change: HashMap<&str, Value<'_>> = HashMap::new();
            for a in &annonces {
                match a {
                    Annonce::Profil(p) => { change.insert("ActiveProfile", p.nom().into()); }
                    Annonce::Degrade(d) => { change.insert("PerformanceDegraded", (*d).into()); }
                    Annonce::Blocages(b) => { change.insert("ActiveProfileHolds", b.iter().map(|(p, r, i)| blocage(*p, r, i)).collect::<Vec<Infos>>().into()); }
                    Annonce::Libere(c) => { let _ = self.bus.emit_signal(None::<&str>, chemin, interface, "ProfileReleased", c).await; }
                }
            }
            if !change.is_empty() { let _ = self.bus.emit_signal(None::<&str>, chemin, "org.freedesktop.DBus.Properties", "PropertiesChanged", &(interface, change, Vec::<&str>::new())).await; }
        }
    }
    /// Le micrologiciel a changé de profil tout seul (touche du portable).
    pub fn micrologiciel(&self) {
        let a = { let mut e = self.etat(); match e.machine.lire(PLATEFORME).as_deref().and_then(Profil::du_micrologiciel) { Some(p) if p != e.actif => e.choisir(p), _ => return } };
        zbus::block_on(self.annoncer(a));
    }
    pub fn refroidissement(&self) { let mut a = vec![]; self.etat().verifier(&mut a); zbus::block_on(self.annoncer(a)); }
    pub fn materiel_arrive(&self) { let mut e = self.etat(); let (p, b) = (e.actif, e.batterie); let n = e.machine.completer(p, b); if n > 0 { println!("matériel arrivé : {n} réglages"); }
        if p == Profil::Economie { let _ = e.annexes.send(Annexe { wifi: Some(true), jeu: None }); } }

    async fn autorise(&self, h: &Header<'_>, interface: &str, action: &str) -> fdo::Result<String> {
        let refus = |t: String| fdo::Error::AccessDenied(t); let qui = h.sender().ok_or_else(|| refus("appel sans expéditeur".into()))?.to_string();
        let sujet = ("system-bus-name", HashMap::from([("name", Value::from(qui.as_str()))]));
        let r = self.bus.call_method(Some("org.freedesktop.PolicyKit1"), "/org/freedesktop/PolicyKit1/Authority", Some("org.freedesktop.PolicyKit1.Authority"), "CheckAuthorization",
            &(sujet, format!("{interface}.{action}"), HashMap::<&str, &str>::new(), 1u32, "")).await.map_err(|e| refus(format!("polkit ne répond pas : {e}")))?;
        let (oui, ..): (bool, bool, HashMap<String, String>) = r.body().deserialize()?;
        if oui { Ok(qui) } else { Err(refus(format!("Not authorized: {interface}.{action}"))) }
    }
    async fn activer(&self, nom: &str, h: Option<Header<'_>>, interface: &str) -> fdo::Result<()> {
        let p = Profil::lire(nom).ok_or_else(|| fdo::Error::InvalidArgs(format!("Invalid profile '{nom}'")))?;
        self.autorise(&h.ok_or_else(|| fdo::Error::AccessDenied("appel sans expéditeur".into()))?, interface, "switch-profile").await?;
        let a = self.etat().choisir(p); self.annoncer(a).await; Ok(())
    }
    async fn bloquer(&self, nom: &str, raison: String, appli: String, h: Header<'_>, interface: &str) -> fdo::Result<u32> {
        let p = Profil::lire(nom).filter(|p| *p != Profil::Equilibre).ok_or_else(|| fdo::Error::InvalidArgs("Only 'power-saver' and 'performance' profiles may be held".into()))?;
        let qui = self.autorise(&h, interface, "hold-profile").await?;
        // Une appli qui plante ou se ferme ne laisse pas le PC bloqué : on écoute son départ AVANT d'accepter
        let r = MatchRule::builder().msg_type(Type::Signal).sender("org.freedesktop.DBus")?.interface("org.freedesktop.DBus")?.member("NameOwnerChanged")?.arg(0, qui.clone())?.build();
        let mut depart = MessageStream::for_match_rule(r, &self.bus, Some(4)).await?; let (c, a) = self.etat().bloquer(p, raison, appli, qui.clone());
        let moi = self.clone(); let nom = qui.clone();
        self.bus.executor().spawn(async move {
            let partie = !matches!(fdo::DBusProxy::new(&moi.bus).await, Ok(d) if matches!(d.name_has_owner(nom.as_str().try_into().expect("nom du bus")).await, Ok(true)));
            if !partie { while let Some(Ok(m)) = depart.next().await { if m.body().deserialize::<(String, String, String)>().is_ok_and(|t| t.2.is_empty()) { break; } } }
            let a = moi.etat().liberer(|b| b.cookie != c); moi.annoncer(a).await;
        }, "départ d'une appli").detach();
        self.annoncer(a).await; Ok(c)
    }
    async fn liberer(&self, cookie: u32, h: Header<'_>, interface: &str) -> fdo::Result<()> {
        let qui = self.autorise(&h, interface, "release-profile").await?;
        let a = { let mut e = self.etat(); match e.blocages.iter().find(|b| b.cookie == cookie) {
            None => return Err(fdo::Error::InvalidArgs(format!("No active hold for cookie '{cookie}'"))),
            Some(b) if b.qui != qui => return Err(fdo::Error::AccessDenied("Cannot release a profile hold initiated by another process.".into())),
            _ => e.liberer(|b| b.cookie != cookie) } };
        self.annoncer(a).await; Ok(())
    }
    /// Secteur ou batterie : demandé à UPower sans jamais le lancer nous-mêmes.
    async fn lire_batterie(&self) {
        let p = async { zbus::proxy::Builder::<zbus::Proxy<'_>>::new(&self.bus).destination(UPOWER.0)?.path(UPOWER.1)?.interface("org.freedesktop.DBus.Properties")?.cache_properties(zbus::proxy::CacheProperties::No).build().await }.await;
        let Ok(p) = p else { return }; let Ok(Some(v)) = p.call_with_flags::<_, _, OwnedValue>("Get", MethodFlags::NoAutoStart.into(), &(UPOWER.0, "OnBattery")).await else { return };
        let Ok(b) = bool::try_from(v) else { return }; let mut e = self.etat(); if b == e.batterie { return; }
        e.batterie = b; let p = e.actif; e.machine.appliquer(p, b); println!("{}", if b { "sur batterie" } else { "sur secteur" });
    }
    async fn suivre_batterie(self) -> zbus::Result<()> {
        let regle = || MatchRule::builder().msg_type(Type::Signal);
        let arrive = MessageStream::for_match_rule(regle().sender("org.freedesktop.DBus")?.member("NameOwnerChanged")?.arg(0, UPOWER.0)?.build(), &self.bus, Some(4)).await?;
        let change = MessageStream::for_match_rule(regle().sender(UPOWER.0)?.path(UPOWER.1)?.interface("org.freedesktop.DBus.Properties")?.member("PropertiesChanged")?.build(), &self.bus, Some(4)).await?;
        let mut tout = futures_lite::stream::or(arrive, change); self.lire_batterie().await;
        while tout.next().await.is_some() { self.lire_batterie().await; } Ok(())
    }
}
fn blocage(p: Profil, raison: &str, appli: &str) -> Infos { HashMap::from([("Profile", p.nom().into()), ("Reason", Value::from(raison.to_string())), ("ApplicationId", Value::from(appli.to_string()))]) }

#[allow(dead_code)]          // zbus écrit aussi de quoi envoyer chaque signal ; `annoncer` le fait pour les deux interfaces à la fois
mod interfaces {
    use super::*;
    /// Les deux noms de l'interface (l'ancien et le nouveau) : mêmes méthodes, mêmes propriétés, chacun ses actions polkit.
    macro_rules! interface { ($type:ident, $nom:tt) => {
        pub struct $type(pub Service);
        #[zbus::interface(name = $nom)]
        impl $type {
            async fn hold_profile(&self, profile: String, reason: String, application_id: String, #[zbus(header)] h: Header<'_>) -> fdo::Result<u32> { self.0.bloquer(&profile, reason, application_id, h, $nom).await }
            async fn release_profile(&self, cookie: u32, #[zbus(header)] h: Header<'_>) -> fdo::Result<()> { self.0.liberer(cookie, h, $nom).await }
            #[zbus(signal)]
            async fn profile_released(emitter: &SignalEmitter<'_>, cookie: u32) -> zbus::Result<()>;
            #[zbus(property)]
            async fn active_profile(&self) -> String { self.0.etat().actif.nom().into() }
            #[zbus(property)]
            async fn set_active_profile(&self, profile: String, #[zbus(header)] h: Option<Header<'_>>) -> fdo::Result<()> { self.0.activer(&profile, h, $nom).await }
            #[zbus(property)]
            async fn profiles(&self) -> Vec<Infos> { Profil::TOUS.iter().map(|p| HashMap::from([("Profile", p.nom().into()), ("Driver", "tippos".into())])).collect() }
            #[zbus(property)]
            async fn actions(&self) -> Vec<String> { vec![] }
            #[zbus(property)]
            async fn performance_degraded(&self) -> String { self.0.etat().degrade.into() }
            #[zbus(property)]
            async fn active_profile_holds(&self) -> Vec<Infos> { self.0.etat().blocages.iter().map(|b| blocage(b.profil, &b.raison, &b.appli)).collect() }
            #[zbus(property)]
            async fn version(&self) -> String { "0.23".into() }          // l'interface suivie, comme tuned-ppd
        }
    } }
    interface!(Ancien, "net.hadess.PowerProfiles");
    interface!(Nouveau, "org.freedesktop.UPower.PowerProfiles");
}
use interfaces::{Ancien, Nouveau};

/// Deux réglages passent par un programme, comme dans les scripts tuned de Bazzite : l'économie du Wi-Fi, et l'ordonnanceur de jeu s'il est activé.
struct Annexe { wifi: Option<bool>, jeu: Option<Profil> }
impl Annexe {
    fn nouvelle(p: Profil, avant: Profil) -> Self { Annexe { wifi: (p == Profil::Economie || avant == Profil::Economie).then_some(p == Profil::Economie), jeu: Some(p) } }
    fn faire(self) {
        let lancer = |c: &str, a: &[&str]| Command::new(c).args(a).output();
        if let Some(eco) = self.wifi {
            for i in std::fs::read_to_string("/proc/net/wireless").unwrap_or_default().lines().filter(|l| !l.contains('|')).filter_map(|l| l.split_once(':')) {
                let _ = lancer("/usr/bin/iw", &["dev", i.0.trim(), "set", "power_save", if eco { "on" } else { "off" }]);
            }
        }
        let Some(p) = self.jeu else { return };
        if lancer("/usr/bin/systemctl", &["is-enabled", "scx_loader.service"]).is_ok_and(|s| s.stdout.trim_ascii() == b"enabled") {
            let _ = lancer("/usr/bin/scxctl", &["switch", "-m", match p { Profil::Economie => "powersave", Profil::Equilibre => "auto", Profil::Performance => "gaming" }]);
        }
    }
}

/// Le service, jusqu'à l'arrêt demandé par systemd. Au repos, seul un fil de la crate `blocking` (tirée par zbus) se réveille encore, deux fois par seconde.
pub fn servir() -> zbus::Result<()> {
    let (s, fil) = zbus::block_on(preparer())?; veille::lancer(&s);
    signal_hook::iterator::Signals::new([signal_hook::consts::SIGTERM, signal_hook::consts::SIGINT])?.forever().next();
    // Arrêt : tout revient comme avant
    zbus::block_on(async { let _ = s.bus.release_name(ANCIEN.0).await; let _ = s.bus.release_name(NOUVEAU.0).await; });
    { let mut e = s.etat(); e.machine.rendre(); if e.actif == Profil::Economie { let _ = e.annexes.send(Annexe { wifi: Some(false), jeu: None }); } let (vide, _) = mpsc::channel(); e.annexes = vide; }
    let _ = fil.join(); Ok(())
}
async fn preparer() -> zbus::Result<(Service, std::thread::JoinHandle<()>)> {
    let dossier = |v: &str, d: &str| PathBuf::from(std::env::var(v).unwrap_or_else(|_| d.into()));
    let fichier = dossier("STATE_DIRECTORY", "/var/lib/tippos-energie").join("profil"); let memoire = dossier("RUNTIME_DIRECTORY", "/run/tippos-energie").join("avant");
    // Première fois : on reprend le choix fait du temps de tuned-ppd
    let base = [fichier.as_path(), Path::new("/etc/tuned/ppd_base_profile")].iter().find_map(|f| Profil::lire(&std::fs::read_to_string(f).ok()?)).unwrap_or(Profil::Equilibre);
    let (annexes, file) = mpsc::channel::<Annexe>(); let mut machine = Machine::new("/", Some(memoire)); machine.appliquer(base, false);
    let fil = std::thread::spawn(move || { for a in file { a.faire(); } });
    let _ = annexes.send(Annexe::nouvelle(base, Profil::Equilibre));
    let bus = zbus::connection::Builder::system()?.build().await?;
    let mut e = Etat { machine, base, actif: base, batterie: false, blocages: vec![], degrade: "", suivant: 0, fichier, annexes }; e.verifier(&mut vec![]);
    let s = Service { etat: Arc::new(Mutex::new(e)), bus: bus.clone() };
    bus.object_server().at(ANCIEN.1, Ancien(s.clone())).await?; bus.object_server().at(NOUVEAU.1, Nouveau(s.clone())).await?;
    bus.request_name(NOUVEAU.0).await?; bus.request_name(ANCIEN.0).await?; println!("prêt, profil : {}", base.nom());          // l'ancien en dernier : c'est lui que systemd attend
    let t = s.clone(); bus.executor().spawn(async move { if let Err(e) = t.suivre_batterie().await { eprintln!("<4>batterie non suivie ({e})"); } }, "batterie").detach();
    Ok((s, fil))
}

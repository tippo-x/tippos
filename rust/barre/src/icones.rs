//! La zone d'icônes de la barre : où elle est, comment elle se dessine, ce que font les clics.
//! Mesures prises sur la barre de KDE (1080, échelle 1) : à partir du bord gauche de l'heure, le centre du bouton de contrôle est à 30,8 px, la flèche à 63,8, le son à 93,8, le réseau à 127,8 ; puis 34 px d'une icône à l'autre.
use crate::{App, Place, applis, dessin, popup::{Action, Ligne}, zone::{self, Etat, Item, Statut}};
use resvg::tiny_skia::{PixmapMut, PixmapPaint, Transform};

const PAS: f32 = 34.;
const TAILLE: f32 = 22.;
const BARRE: f32 = 34.;

/// Arrondi horizontal et décalage de la zone : `TIPPOS_ZONE_ARRONDI` (r : au plus proche, f : vers le bas, c : vers le haut) et `TIPPOS_ZONE_DEC` (pixels physiques) servent au banc à chercher ce que fait KDE.
fn arrondir_x(u: f32) -> i32 {
    static R: std::sync::OnceLock<(char, f32)> = std::sync::OnceLock::new();
    let (m, d) = *R.get_or_init(|| (std::env::var("TIPPOS_ZONE_ARRONDI").ok().and_then(|s| s.chars().next()).unwrap_or(ARRONDI_X), std::env::var("TIPPOS_ZONE_DEC").ok().and_then(|s| s.parse().ok()).unwrap_or(0.25)));
    let u = u + d;
    (match m { 'f' => u.floor(), 'c' => u.ceil(), _ => u.round() }) as i32
}
const ARRONDI_X: char = 'r';

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Cible { Item(usize), Batterie, Reseau, Son, Fleche, Controle }

pub fn cellules(x0: f32, e: &Etat) -> Vec<(Cible, f32)> {
    let mut v = vec![(Cible::Controle, x0 - 30.8), (Cible::Fleche, x0 - 63.8), (Cible::Son, x0 - 93.8), (Cible::Reseau, x0 - 127.8)];
    let mut x = x0 - 127.8;
    if e.batterie.is_some() { x -= PAS; v.push((Cible::Batterie, x)) }
    for (i, _) in e.items.iter().enumerate().filter(|(_, it)| it.statut != Statut::Passif) { x -= PAS; v.push((Cible::Item(i), x)) }
    v
}
pub(crate) fn texte3(en: &'static str, fr: &'static str, ja: &'static str) -> &'static str {
    let l = applis::langue();
    if l.starts_with("fr") { fr } else if l.starts_with("ja") { ja } else { en }
}

impl App {
    fn etat(&self) -> std::sync::MutexGuard<'_, Etat> { self.zone.etat.lock().unwrap_or_else(|x| x.into_inner()) }
    pub fn cellule_sous(&self) -> Option<usize> {
        if self.sur != Some(Place::Barre) || self.x0 <= 0. { return None }
        cellules(self.x0, &self.etat()).iter().position(|(_, cx)| (self.x - cx).abs() <= PAS / 2.)
    }
    fn item(&self, i: usize) -> Option<Item> { self.etat().items.get(i).cloned() }

    /// Prépare l'image d'une case (gardée tant que l'état n'a pas changé) et rend sa clé.
    fn preparer(&mut self, e: &Etat, cible: Cible, n: u32) -> Option<String> {
        let (nom, item, icone) = match cible {
            Cible::Item(i) => {
                let it = e.items.get(i)?;
                let ic = if it.statut == Statut::Attention && (!it.attention.nom.is_empty() || it.attention.pixmap.is_some()) { &it.attention } else { &it.icone };
                (ic.nom.clone(), Some(it), Some(ic))
            }
            Cible::Batterie => (zone::icone_batterie(e.batterie?), None, None),
            Cible::Reseau => (zone::icone_reseau(e.reseau), None, None),
            Cible::Son => (zone::icone_son(e.son.unwrap_or((50, false))).into(), None, None),
            Cible::Fleche => ("arrow-down".into(), None, None),
            Cible::Controle => ("tippos-controle".into(), None, None),
        };
        let cle = format!("{}|{}|{}", item.map_or("", |i| i.cle.as_str()), nom, n);
        if self.cache.contains_key(&cle) { return Some(cle) }
        let dossier = item.map_or("", |i| i.dossier.as_str());
        let mut image = None;
        if !nom.is_empty() && let Some(m) = dessin::icone_zone(&self.theme, &nom, dossier, self.couleurs.texte) { image = Some(dessin::tracer_icone(&m, n, n, n as f32 / 2., n as f32 / 2., n as f32)) }
        if image.is_none() && let Some((l, h, o)) = icone.and_then(|i| i.pixmap.as_ref()) { image = dessin::pixmap_zone(*l, *h, o, n) }
        if image.is_none() && let Some(m) = dessin::icone(&self.theme, "application-x-executable") { image = Some(dessin::tracer_icone(&m, n, n, n as f32 / 2., n as f32 / 2., n as f32)) }
        self.cache.insert(cle.clone(), image?);
        Some(cle)
    }

    /// Dessine la zone à gauche de l'heure. `self.x0` est le bord gauche de l'heure, en pixels logiques.
    pub fn dessiner_zone(&mut self, p: &mut PixmapMut, s: f32) {
        let partage = self.zone.etat.clone();
        let e = partage.lock().unwrap_or_else(|x| x.into_inner());
        if e.version != self.zone_vue { self.zone_vue = e.version; self.cache.clear(); self.survol = None }
        let c = self.couleurs;
        for (k, (cible, cx)) in cellules(self.x0, &e).into_iter().enumerate() {
            let taille = if cible == Cible::Controle { 16. } else { TAILLE };
            let n = (taille * s).round() as u32;
            if self.survol == Some(k) {
                let appuye = self.appui_zone.is_some_and(|(a, _)| a == k);
                dessin::plaque(p, ((cx - 16.) * s).round(), (3. * s).round(), (32. * s).round(), (28. * s).round(), 14. * s, c.texte, if appuye { 0.18 } else { 0.12 })
            }
            let Some(cle) = self.preparer(&e, cible, n) else { continue };
            // KDE (Qt) pose l'icône au pixel entier en arrondissant vers le bas en hauteur (7,5 donne 7, mesuré à 125 %)
            let y = { let v = (BARRE - taille) / 2. * s; if cible == Cible::Controle { v.round() } else { (v + 1e-3).floor() } } as i32; // le bouton de contrôle (16 px) est arrondi au plus proche : 13,5 donne 14 chez KDE
            if let Some(i) = self.cache.get(&cle) { p.draw_pixmap(arrondir_x(cx * s - n as f32 / 2.), y, i.as_ref(), &PixmapPaint::default(), Transform::identity(), None) }
        }
    }

    // ─── Clics ───
    pub fn cliquer_zone(&mut self, k: usize, bouton: u32, serial: u32) {
        let Some(&(cible, cx)) = self.cellules_actuelles().get(k) else { return };
        let gauche = bouton == 0x110;
        match cible {
            Cible::Item(i) => {
                let Some(it) = self.item(i) else { return };
                match bouton {
                    0x110 if !(it.est_menu && it.menu.is_some()) => self.zone.activer(&it, cx as i32, BARRE as i32, false),
                    0x110 | 0x111 if it.menu.is_some() => { self.attente_menu = Some((it.cle.clone(), cx, serial)); self.zone.charger_menu(&it, 0) }
                    0x111 => self.zone.contexte(&it, cx as i32, BARRE as i32),
                    0x112 => self.zone.activer(&it, cx as i32, BARRE as i32, true),
                    _ => {}
                }
            }
            // Les panneaux de KDE (réseau, son, batterie) sont des applets de plasmashell : en attendant, la page de réglages correspondante
            Cible::Reseau if gauche => self.lancer(vec!["kcmshell6".into(), "kcm_networkmanagement".into()]),
            Cible::Batterie if gauche => self.lancer(vec!["kcmshell6".into(), "kcm_powerdevilprofilesconfig".into()]),
            Cible::Son if gauche => { self.attente_son = Some(serial); self.zone.son(zone::CmdSon::Lister) } // le panneau s'ouvre quand la liste des sorties est arrivée
            Cible::Son if bouton == 0x112 => self.zone.muet(),
            Cible::Fleche if gauche => {
                let lignes: Vec<Ligne> = self.etat().items.iter().enumerate().filter(|(_, it)| it.statut == Statut::Passif).map(|(i, it)| Ligne {
                    texte: if it.titre.is_empty() { it.id.clone() } else { it.titre.clone() }, separateur: false, actif: true, coche: None, sous: false, action: Action::Icone(i),
                }).collect();
                let lignes = if lignes.is_empty() { vec![Ligne { texte: texte3("No hidden icons", "Aucune icône masquée", "非表示のアイコンはありません").into(), separateur: false, actif: false, coche: None, sous: false, action: Action::Rien }] } else { lignes };
                self.ouvrir_popup(lignes, String::new(), cx, serial)
            }
            _ => {}
        }
    }
    fn cellules_actuelles(&self) -> Vec<(Cible, f32)> { cellules(self.x0, &self.etat()) }

    pub fn defiler_zone(&mut self, k: usize, valeur: f64) {
        let Some(&(cible, _)) = self.cellules_actuelles().get(k) else { return };
        let haut = valeur < 0.;
        match cible {
            Cible::Son => self.zone.volume(if haut { 5 } else { -5 }),
            Cible::Item(i) => if let Some(it) = self.item(i) { self.zone.defiler(&it, if haut { 120 } else { -120 }) },
            _ => {}
        }
    }

    /// Réponse de la zone : changement d'état ou menu prêt.
    pub fn zone_changee(&mut self) {
        let (v, menu, sorties) = { let mut e = self.etat(); (e.version, e.menu_pret.take(), std::mem::take(&mut e.sorties_prete)) };
        if v != self.zone_vue { self.barre.a_dessiner = true }
        if self.panneau_ouvert() { if let Some(p) = self.popup.as_mut() && !p.glissant { p.glisse = None } self.dessiner_panneau() }
        if sorties && let Some(serial) = self.attente_son.take() { self.ouvrir_panneau_son(serial) }
        let Some((cle, parent, lignes)) = menu else { return };
        let en_lignes = |l: Vec<zone::Entree>| -> Vec<Ligne> { l.into_iter().map(|e| Ligne { texte: e.texte, separateur: e.separateur, actif: e.actif, coche: e.coche, sous: e.sous_menu, action: Action::Menu(e.id) }).collect() };
        if parent != 0 { // sous-menu demandé par le survol d'une ligne
            if self.attente_sous.take().is_some_and(|(c, id, _)| c == cle && id == parent) && !lignes.is_empty() && self.popup.is_some() {
                let i = self.popup.as_ref().and_then(|p| p.ligne_de(parent)).unwrap_or(0);
                self.ouvrir_sous(i, en_lignes(lignes))
            }
            return
        }
        let Some((attendu, cx, serial)) = self.attente_menu.take() else { return };
        if attendu != cle { return }
        let Some(it) = self.etat().items.iter().find(|i| i.cle == cle).cloned() else { return };
        if lignes.is_empty() { return self.zone.contexte(&it, cx as i32, BARRE as i32) }
        self.ouvrir_popup(en_lignes(lignes), cle, cx, serial)
    }

    /// Texte de l'infobulle de la case sous la souris : l'appli donne le sien, le système est décrit ici.
    pub fn montrer_bulle(&mut self) {
        if self.popup.is_some() || self.sur != Some(Place::Barre) { return }
        let Some(&(cible, cx)) = self.cellules_actuelles().get(self.survol.unwrap_or(usize::MAX)) else { return };
        let e = self.etat();
        let (titre, texte) = match cible {
            Cible::Item(i) => match e.items.get(i) {
                Some(it) => (if it.infobulle.0.is_empty() { if it.titre.is_empty() { it.id.clone() } else { it.titre.clone() } } else { it.infobulle.0.clone() }, it.infobulle.1.clone()),
                None => return,
            },
            Cible::Son => {
                let (pct, muet) = e.son.unwrap_or((0, false));
                (texte3("Volume", "Volume", "音量").into(), if muet { texte3("Muted", "Muet", "ミュート").into() } else { format!("{pct} %") })
            }
            Cible::Reseau => (texte3("Network", "Réseau", "ネットワーク").into(), match e.reseau {
                zone::Reseau::Filaire => texte3("Connected by cable", "Connecté par câble", "有線で接続").into(),
                zone::Reseau::SansFil(f) => format!("{} {f} %", texte3("Wi-Fi", "Wi-Fi", "Wi-Fi")),
                zone::Reseau::Hors => texte3("Not connected", "Non connecté", "未接続").into(),
                zone::Reseau::Inconnu => String::new(),
            }),
            Cible::Batterie => (texte3("Battery", "Batterie", "バッテリー").into(), e.batterie.map_or(String::new(), |(p, c)| format!("{p} %{}", if c { texte3(", charging", ", en charge", "(充電中)") } else { "" }))),
            Cible::Controle => (texte3("Control Center", "Centre de contrôle", "コントロールセンター").into(), String::new()),
            Cible::Fleche => (texte3("Hidden icons", "Icônes masquées", "非表示のアイコン").into(), String::new()),
        };
        drop(e);
        if !titre.is_empty() { self.ouvrir_bulle(titre, texte, cx) }
    }
}

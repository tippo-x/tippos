//! La zone d'icônes de la barre : où elle est, comment elle se dessine, ce que font les clics.
//! Mesures prises sur la barre de KDE (1080, échelle 1) : à partir du bord gauche de l'heure, le centre du bouton de contrôle est à 31,8 px, la flèche à 64,8, le son à 94,8, le réseau à 128,8 ; puis 34 px d'une icône à l'autre.
use crate::{App, Place, applis, dessin, popup::{Action, Ligne}, zone::{self, Etat, Item, Statut}};
use resvg::tiny_skia::{PixmapMut, PixmapPaint, Transform};

const PAS: f32 = 34.;
const TAILLE: f32 = 22.;
const BARRE: f32 = 34.;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Cible { Item(usize), Batterie, Reseau, Son, Fleche, Controle }

pub fn cellules(x0: f32, e: &Etat) -> Vec<(Cible, f32)> {
    let mut v = vec![(Cible::Controle, x0 - 31.8), (Cible::Fleche, x0 - 64.8), (Cible::Son, x0 - 94.8), (Cible::Reseau, x0 - 128.8)];
    let mut x = x0 - 128.8;
    if e.batterie.is_some() { x -= PAS; v.push((Cible::Batterie, x)) }
    for (i, _) in e.items.iter().enumerate().filter(|(_, it)| it.statut != Statut::Passif) { x -= PAS; v.push((Cible::Item(i), x)) }
    v
}
fn texte3(en: &'static str, fr: &'static str, ja: &'static str) -> &'static str {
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
            if let Some(i) = self.cache.get(&cle) { p.draw_pixmap((cx * s - n as f32 / 2.).round() as i32, ((BARRE - taille) / 2. * s).round() as i32, i.as_ref(), &PixmapPaint::default(), Transform::identity(), None) }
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
                    0x110 | 0x111 if it.menu.is_some() => { self.attente_menu = Some((it.cle.clone(), cx, serial)); self.zone.charger_menu(&it) }
                    0x111 => self.zone.contexte(&it, cx as i32, BARRE as i32),
                    0x112 => self.zone.activer(&it, cx as i32, BARRE as i32, true),
                    _ => {}
                }
            }
            // Les panneaux de KDE (réseau, son, batterie) sont des applets de plasmashell : en attendant, la page de réglages correspondante
            Cible::Reseau if gauche => self.lancer(vec!["kcmshell6".into(), "kcm_networkmanagement".into()]),
            Cible::Batterie if gauche => self.lancer(vec!["kcmshell6".into(), "kcm_powerdevilprofilesconfig".into()]),
            Cible::Son if gauche => self.lancer(vec!["kcmshell6".into(), "kcm_pulseaudio".into()]),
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
        let (v, menu) = { let mut e = self.etat(); (e.version, e.menu_pret.take()) };
        if v != self.zone_vue { self.barre.a_dessiner = true }
        let Some((cle, lignes)) = menu else { return };
        let Some((attendu, cx, serial)) = self.attente_menu.take() else { return };
        if attendu != cle { return }
        let Some(it) = self.etat().items.iter().find(|i| i.cle == cle).cloned() else { return };
        if lignes.is_empty() { return self.zone.contexte(&it, cx as i32, BARRE as i32) }
        let lignes = lignes.into_iter().map(|e| Ligne { texte: e.texte, separateur: e.separateur, actif: e.actif, coche: e.coche, sous: e.sous_menu, action: Action::Menu(e.id) }).collect();
        self.ouvrir_popup(lignes, cle, cx, serial)
    }
}

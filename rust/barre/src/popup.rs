//! Le menu d'une icône (dbusmenu) et la liste des icônes masquées : une fenêtre xdg_popup posée sur la barre, avec grab du clic.
use crate::{App, Place, Qh, Tampon, dessin, poser_ombre, region, tampon, wayland::*};
use resvg::tiny_skia::{Color, PixmapMut};
use std::sync::atomic::Ordering::Relaxed;
use wayland_client::{Connection, Dispatch};
use wayland_protocols::xdg::shell::client::{xdg_popup, xdg_positioner, xdg_surface, xdg_wm_base};

pub use xdg_wm_base::XdgWmBase as Base;

#[derive(Clone, Debug)]
pub enum Action { Rien, Menu(i32), Icone(usize) }
pub struct Ligne { pub texte: String, pub separateur: bool, pub actif: bool, pub coche: Option<bool>, pub sous: bool, pub action: Action }
#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Genre { Menu, Bulle, Panneau }
pub struct Popup {
    pub surface: wl_surface::WlSurface, xdg: xdg_surface::XdgSurface, popup: xdg_popup::XdgPopup, pub(crate) vue: Option<wp_viewport::WpViewport>, pub(crate) flou: Option<flou::ExtBackgroundEffectSurfaceV1>,
    pub(crate) taille: (u32, u32), pub(crate) pret: bool, pub(crate) pose: bool, pub(crate) tampons: Vec<Tampon>, pub(crate) ombres: Vec<Tampon>, lignes: Vec<Ligne>, pub survol: Option<usize>, pub cle: String,
    pub(crate) genre: Genre, ouvert: Option<usize>, pub(crate) glisse: Option<u32>, pub(crate) glissant: bool, // panneau du son : volume en cours de glissement // ouvert : la ligne dont le sous-menu est affiché
}
const LIGNE: f32 = 30.;
const SEPARATEUR: f32 = 9.;
const MARGE: f32 = 10.;
const RAYON: f32 = 22.;
fn hauteur(l: &Ligne) -> f32 { if l.separateur { SEPARATEUR } else { LIGNE } }
fn melange(a: [u8; 3], b: [u8; 3], t: f32) -> [u8; 3] { [0, 1, 2].map(|i| (a[i] as f32 * t + b[i] as f32 * (1. - t)).round() as u8) }
/// Le niveau 0 est le menu, le 1 son sous-menu, le 2 l'infobulle.
macro_rules! creneau { ($s:expr, $n:expr) => { match $n { 0 => &mut $s.popup, 1 => &mut $s.sous, _ => &mut $s.bulle } } }

impl App {
    pub fn ouvrir_popup(&mut self, lignes: Vec<Ligne>, cle: String, cx: f32, serial: u32) {
        self.fermer_popup();
        self.poser_popup(0, Genre::Menu, lignes, cle, ((cx + 16.) as i32, 36), serial);
    }
    /// Sous-menu de la ligne `i` du menu ouvert, à droite de celui-ci.
    pub fn ouvrir_sous(&mut self, i: usize, lignes: Vec<Ligne>) {
        let Some(p) = &mut self.popup else { return };
        let y = MARGE + p.lignes[..i].iter().map(hauteur).sum::<f32>();
        let (x, cle) = (p.taille.0 as f32 - 4., p.cle.clone());
        p.ouvert = Some(i);
        self.poser_popup(1, Genre::Menu, lignes, cle, (x as i32, (y - MARGE) as i32), 0);
        self.dessiner_popup(0);
    }
    /// Infobulle : une ligne de titre, éventuellement une ligne de texte, sous le point `(cx, 36)`.
    pub fn ouvrir_bulle(&mut self, titre: String, texte: String, cx: f32) {
        let l = |texte: String| Ligne { texte, separateur: false, actif: true, coche: None, sous: false, action: Action::Rien };
        let lignes = if texte.is_empty() { vec![l(titre)] } else { vec![l(titre), l(texte)] };
        self.poser_popup(2, Genre::Bulle, lignes, String::new(), (cx as i32, 37), 0);
    }
    pub(crate) fn poser_popup(&mut self, n: u8, genre: Genre, lignes: Vec<Ligne>, cle: String, (ax, ay): (i32, i32), serial: u32) {
        self.fermer_niveau(n);
        let (Some(base), Some(siege)) = (self.base.clone(), self.siege.clone()) else { return };
        let (qh, g) = (self.qh.clone(), self.g.clone());
        let (l, h) = match genre {
            Genre::Menu => {
                let plus_large = lignes.iter().map(|l| self.texte.mettre_en_ligne(&l.texte, 14., 600., false).largeur).fold(0., f32::max);
                ((plus_large + 2. * MARGE + 2. * 14. + 22.).max(if n == 0 { 200. } else { 160. }).ceil() as u32, (2. * MARGE + lignes.iter().map(hauteur).sum::<f32>()).ceil() as u32)
            }
            Genre::Panneau => (crate::panneau::LARGEUR as u32, crate::panneau::page(&self.zone.etat.lock().unwrap_or_else(|x| x.into_inner())).hauteur.ceil() as u32),
            Genre::Bulle => {
                let t = self.texte.mettre_en_ligne(&lignes[0].texte, 14., 650., false).largeur;
                let s = lignes.get(1).map_or(0., |l| self.texte.mettre_en_ligne(&l.texte, 13., 500., false).largeur);
                ((t.max(s) + 2. * BULLE_MARGE).ceil() as u32, if lignes.len() > 1 { 62 } else { 40 })
            }
        };
        let surface = g.0.create_surface(&qh, ());
        let xdg = base.get_xdg_surface(&surface, &qh, n);
        let pos = base.create_positioner(&qh, ());
        pos.set_size(l as i32, h as i32);
        pos.set_anchor_rect(ax, ay, 1, 1);
        pos.set_anchor(xdg_positioner::Anchor::TopLeft);
        pos.set_gravity(match n { 0 => xdg_positioner::Gravity::BottomLeft, 1 => xdg_positioner::Gravity::BottomRight, _ => xdg_positioner::Gravity::Bottom });
        pos.set_constraint_adjustment(if n == 1 { xdg_positioner::ConstraintAdjustment::FlipX | xdg_positioner::ConstraintAdjustment::SlideY } else { xdg_positioner::ConstraintAdjustment::SlideX | xdg_positioner::ConstraintAdjustment::SlideY });
        let popup = xdg.get_popup(if n == 1 { self.popup.as_ref().map(|p| &p.xdg) } else { None }, &pos, &qh, n);
        if n != 1 { self.barre.couche.get_popup(&popup) }
        if n == 0 { popup.grab(&siege, serial) } // le sous-menu et l'infobulle profitent de la prise du menu ou n'en ont pas besoin
        if n == 2 { let vide = g.0.create_region(&qh, ()); surface.set_input_region(Some(&vide)); vide.destroy() } // la souris traverse l'infobulle
        surface.commit();
        pos.destroy();
        let vue = self.vues.as_ref().map(|v| v.get_viewport(&surface, &qh, ()));
        let flou = self.flous.as_ref().map(|f| f.get_background_effect(&surface, &qh, ()));
        *creneau!(self, n) = Some(Popup { surface, xdg, popup, vue, flou, taille: (l, h), pret: false, pose: false, tampons: vec![], ombres: vec![], lignes, survol: None, cle, genre, ouvert: None, glisse: None, glissant: false });
    }
    pub fn fermer_popup(&mut self) { self.fermer_niveau(0) }
    /// Ferme un niveau et ceux qui en dépendent (un sous-menu avant son menu).
    pub fn fermer_niveau(&mut self, n: u8) {
        if n == 0 { self.fermer_niveau(1); self.fermer_niveau(2); self.sur_menu = None } else if n == 1 { self.sur_menu = self.sur_menu.filter(|m| *m != 1); self.attente_sous = None }
        if n == 1 && let Some(p) = &mut self.popup { p.ouvert = None }
        let Some(p) = creneau!(self, n).take() else { return };
        p.popup.destroy(); p.xdg.destroy();
        if let Some(v) = &p.vue { v.destroy() }
        if let Some(f) = &p.flou { f.destroy() }
        p.surface.destroy();
        for t in p.tampons.iter().chain(p.ombres.iter()) { t.wl.destroy() }
    }
    pub fn dessiner_popup(&mut self, n: u8) {
        if n == 0 && self.panneau_ouvert() { return self.dessiner_panneau() }
        let (s, qh, g, c, ombres) = (self.echelle, self.qh.clone(), self.g.clone(), self.couleurs, self.ombres.clone());
        let Some(p) = creneau!(self, n) else { return };
        if !p.pret { return }
        let (l, h) = ((p.taille.0 as f32 * s).round() as u32, (p.taille.1 as f32 * s).round() as u32);
        p.tampons.retain(|t| t.taille == (l, h) || { t.wl.destroy(); false });
        let mut t = match p.tampons.iter().position(|t| t.libre.load(Relaxed)) { Some(i) => p.tampons.swap_remove(i), None => tampon(&g, &qh, l, h) };
        let mut image = PixmapMut::from_bytes(&mut t.memoire, l, h).unwrap();
        image.fill(Color::TRANSPARENT);
        let rayon = if p.genre == Genre::Bulle { BULLE_RAYON } else { RAYON };
        dessin::cadre_arrondi(&mut image, l as f32, h as f32, s, &c, rayon);
        let mut y = MARGE;
        let largeur = p.taille.0 as f32;
        if p.genre == Genre::Bulle {
            let m = self.texte.mettre_en_ligne(&p.lignes[0].texte, 14. * s, 650., false);
            self.texte.ecrire(&mut image, &m, BULLE_MARGE * s, (25. * s).round() as i32, c.texte);
            if let Some(l2) = p.lignes.get(1) { let m = self.texte.mettre_en_ligne(&l2.texte, 13. * s, 500., false); self.texte.ecrire(&mut image, &m, BULLE_MARGE * s, (45. * s).round() as i32, melange(c.texte, c.fond, 0.7)) }
        } else {
            for (i, lg) in p.lignes.iter().enumerate() {
                if lg.separateur { dessin::rectangle(&mut image, (MARGE + 8.) * s, ((y + SEPARATEUR / 2.) * s).round(), (largeur - 2. * MARGE - 16.) * s, s.round().max(1.), c.texte, 0.18) }
                else {
                    if (p.survol == Some(i) || p.ouvert == Some(i)) && lg.actif { dessin::plaque(&mut image, (MARGE * s).round(), (y * s).round(), ((largeur - 2. * MARGE) * s).round(), (LIGNE * s).round(), 10. * s, c.texte, 0.14) }
                    let couleur = if lg.actif { c.texte } else { melange(c.texte, c.fond, 0.4) };
                    let marque = match lg.coche { Some(true) => "✓", _ => "" };
                    if !marque.is_empty() { let m = self.texte.mettre_en_ligne(marque, 14. * s, 600., false); self.texte.ecrire(&mut image, &m, (MARGE + 12.) * s, ((y + 20.) * s).round() as i32, couleur) }
                    let m = self.texte.mettre_en_ligne(&lg.texte, 14. * s, 600., false);
                    self.texte.ecrire(&mut image, &m, (MARGE + 14. + if lg.coche.is_some() { 18. } else { 0. }) * s, ((y + 20.) * s).round() as i32, couleur);
                    if lg.sous { let m = self.texte.mettre_en_ligne("›", 14. * s, 600., false); self.texte.ecrire(&mut image, &m, (largeur - MARGE - 22.) * s, ((y + 20.) * s).round() as i32, couleur) }
                }
                y += hauteur(lg);
            }
        }
        t.libre.store(false, Relaxed);
        p.surface.attach(Some(&t.wl), 0, 0);
        p.surface.damage_buffer(0, 0, l as i32, h as i32);
        if let Some(v) = &p.vue { v.set_destination(p.taille.0 as i32, p.taille.1 as i32) }
        if !p.pose {
            p.pose = true;
            if let Some(f) = &p.flou { let r = region(&g, &qh, p.taille, rayon as i32); f.set_blur_region(Some(&r)); r.destroy() }
            if let Some(o) = ombres { p.ombres = poser_ombre(&o.create(&p.surface, &qh, ()), &g, &qh, &c, Place::Dock) }
        }
        p.surface.commit();
        p.tampons.push(t);
    }
    pub fn survoler_popup(&mut self, n: u8) {
        if n == 0 && self.panneau_ouvert() { return self.panneau_survol() }
        let y = self.y;
        let Some(p) = creneau!(self, n) else { return };
        let mut haut = MARGE;
        let mut sous = None;
        for (i, l) in p.lignes.iter().enumerate() { if y >= haut && y < haut + hauteur(l) && !l.separateur { sous = Some(i) } haut += hauteur(l) }
        if sous == p.survol { return }
        p.survol = sous;
        // Dans le menu : une ligne à sous-menu l'ouvre, une autre ligne ferme celui qui était ouvert
        let (mut ouvrir, mut fermer) = (None, false);
        if n == 0 && let Some(i) = sous {
            let l = &p.lignes[i];
            if l.sous && l.actif { if p.ouvert != Some(i) { ouvrir = Some((i, l.action.clone(), p.cle.clone())) } } else { fermer = p.ouvert.is_some() }
        }
        self.dessiner_popup(n);
        if fermer { self.fermer_niveau(1); self.dessiner_popup(0) }
        if let Some((i, Action::Menu(id), cle)) = ouvrir {
            self.fermer_niveau(1);
            self.attente_sous = Some((cle.clone(), id, i));
            let it = self.zone.etat.lock().unwrap_or_else(|x| x.into_inner()).items.iter().find(|x| x.cle == cle).cloned();
            if let Some(it) = it { self.zone.charger_menu(&it, id) }
        }
    }
    pub fn cliquer_popup(&mut self, n: u8) {
        let Some(p) = creneau!(self, n) else { return };
        let Some(i) = p.survol else { return };
        let (action, actif, sous, cle) = (p.lignes[i].action.clone(), p.lignes[i].actif, p.lignes[i].sous, p.cle.clone());
        if !actif || sous { return }
        self.fermer_popup();
        let items = self.zone.etat.lock().unwrap_or_else(|x| x.into_inner()).items.clone();
        match action {
            Action::Menu(id) => if let Some(it) = items.iter().find(|i| i.cle == cle) { self.zone.declencher(it, id) },
            Action::Icone(n) => if let Some(it) = items.get(n) { self.zone.activer(it, 0, 34, false) },
            Action::Rien => {}
        }
    }
}
impl Popup {
    /// Rang de la ligne qui porte cet identifiant dbusmenu.
    pub fn ligne_de(&self, id: i32) -> Option<usize> { self.lignes.iter().position(|l| matches!(l.action, Action::Menu(i) if i == id)) }
}
const BULLE_MARGE: f32 = 14.;
const BULLE_RAYON: f32 = 14.;

impl Dispatch<xdg_wm_base::XdgWmBase, ()> for App {
    fn event(_: &mut Self, b: &xdg_wm_base::XdgWmBase, e: xdg_wm_base::Event, _: &(), _: &Connection, _: &Qh) { if let xdg_wm_base::Event::Ping { serial } = e { b.pong(serial) } }
}
impl Dispatch<xdg_surface::XdgSurface, u8> for App {
    fn event(a: &mut Self, s: &xdg_surface::XdgSurface, e: xdg_surface::Event, n: &u8, _: &Connection, _: &Qh) {
        if let xdg_surface::Event::Configure { serial } = e { s.ack_configure(serial); if let Some(p) = creneau!(a, *n) { p.pret = true } a.dessiner_popup(*n) }
    }
}
impl Dispatch<xdg_popup::XdgPopup, u8> for App {
    fn event(a: &mut Self, _: &xdg_popup::XdgPopup, e: xdg_popup::Event, n: &u8, _: &Connection, _: &Qh) { if let xdg_popup::Event::PopupDone = e { a.fermer_niveau(*n) } }
}
wayland_client::delegate_noop!(App: ignore xdg_positioner::XdgPositioner);

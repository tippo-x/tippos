//! Le menu d'une icône (dbusmenu) et la liste des icônes masquées : une fenêtre xdg_popup posée sur la barre, avec grab du clic.
use crate::{App, Place, Qh, Tampon, dessin, poser_ombre, region, tampon, wayland::*};
use resvg::tiny_skia::{Color, PixmapMut};
use wayland_client::{Connection, Dispatch};
use wayland_protocols::xdg::shell::client::{xdg_popup, xdg_positioner, xdg_surface, xdg_wm_base};

pub use xdg_wm_base::XdgWmBase as Base;

#[derive(Clone, Debug)]
pub enum Action { Rien, Menu(i32), Icone(usize) }
pub struct Ligne { pub texte: String, pub separateur: bool, pub actif: bool, pub coche: Option<bool>, pub sous: bool, pub action: Action }
pub struct Popup {
    pub surface: wl_surface::WlSurface, xdg: xdg_surface::XdgSurface, popup: xdg_popup::XdgPopup, vue: Option<wp_viewport::WpViewport>, flou: Option<flou::ExtBackgroundEffectSurfaceV1>,
    taille: (u32, u32), pret: bool, pose: bool, tampons: Vec<Tampon>, ombres: Vec<Tampon>, lignes: Vec<Ligne>, pub survol: Option<usize>, pub cle: String,
}
const LIGNE: f32 = 30.;
const SEPARATEUR: f32 = 9.;
const MARGE: f32 = 10.;
const RAYON: f32 = 22.;
fn hauteur(l: &Ligne) -> f32 { if l.separateur { SEPARATEUR } else { LIGNE } }
fn melange(a: [u8; 3], b: [u8; 3], t: f32) -> [u8; 3] { [0, 1, 2].map(|i| (a[i] as f32 * t + b[i] as f32 * (1. - t)).round() as u8) }

impl App {
    pub fn ouvrir_popup(&mut self, lignes: Vec<Ligne>, cle: String, cx: f32, serial: u32) {
        self.fermer_popup();
        let (Some(base), Some(siege)) = (self.base.clone(), self.siege.clone()) else { return };
        let (qh, g) = (self.qh.clone(), self.g.clone());
        let plus_large = lignes.iter().map(|l| self.texte.mettre_en_ligne(&l.texte, 14., 600., false).largeur).fold(0., f32::max);
        let l = (plus_large + 2. * MARGE + 2. * 14. + 22.).max(200.).ceil() as u32;
        let h = (2. * MARGE + lignes.iter().map(hauteur).sum::<f32>()).ceil() as u32;
        let surface = g.0.create_surface(&qh, ());
        let xdg = base.get_xdg_surface(&surface, &qh, ());
        let pos = base.create_positioner(&qh, ());
        pos.set_size(l as i32, h as i32);
        pos.set_anchor_rect((cx + 16.) as i32, 36, 1, 1);
        pos.set_anchor(xdg_positioner::Anchor::TopLeft);
        pos.set_gravity(xdg_positioner::Gravity::BottomLeft);
        pos.set_constraint_adjustment(xdg_positioner::ConstraintAdjustment::SlideX | xdg_positioner::ConstraintAdjustment::SlideY); // glisse dans l'écran
        let popup = xdg.get_popup(None, &pos, &qh, ());
        self.barre.couche.get_popup(&popup);
        popup.grab(&siege, serial);
        surface.commit();
        pos.destroy();
        let vue = self.vues.as_ref().map(|v| v.get_viewport(&surface, &qh, ()));
        let flou = self.flous.as_ref().map(|f| f.get_background_effect(&surface, &qh, ()));
        self.popup = Some(Popup { surface, xdg, popup, vue, flou, taille: (l, h), pret: false, pose: false, tampons: vec![], ombres: vec![], lignes, survol: None, cle });
    }
    pub fn fermer_popup(&mut self) {
        self.sur_menu = false;
        let Some(p) = self.popup.take() else { return };
        p.popup.destroy(); p.xdg.destroy();
        if let Some(v) = &p.vue { v.destroy() }
        if let Some(f) = &p.flou { f.destroy() }
        p.surface.destroy();
        for t in p.tampons.iter().chain(p.ombres.iter()) { t.wl.destroy() }
    }
    pub fn dessiner_popup(&mut self) {
        let (s, qh, g, c, ombres) = (self.echelle, self.qh.clone(), self.g.clone(), self.couleurs, self.ombres.clone());
        let Some(p) = &mut self.popup else { return };
        if !p.pret { return }
        let (l, h) = ((p.taille.0 as f32 * s).round() as u32, (p.taille.1 as f32 * s).round() as u32);
        p.tampons.retain(|t| t.taille == (l, h) || { t.wl.destroy(); false });
        let mut t = match p.tampons.iter().position(|t| t.libre.load(std::sync::atomic::Ordering::Relaxed)) { Some(i) => p.tampons.swap_remove(i), None => tampon(&g, &qh, l, h) };
        let mut image = PixmapMut::from_bytes(&mut t.memoire, l, h).unwrap();
        image.fill(Color::TRANSPARENT);
        dessin::cadre_arrondi(&mut image, l as f32, h as f32, s, &c, RAYON);
        let mut y = MARGE;
        let largeur = p.taille.0 as f32;
        for (i, lg) in p.lignes.iter().enumerate() {
            if lg.separateur { dessin::rectangle(&mut image, (MARGE + 8.) * s, ((y + SEPARATEUR / 2.) * s).round(), (largeur - 2. * MARGE - 16.) * s, s.round().max(1.), c.texte, 0.18) }
            else {
                if p.survol == Some(i) && lg.actif { dessin::plaque(&mut image, (MARGE * s).round(), (y * s).round(), ((largeur - 2. * MARGE) * s).round(), (LIGNE * s).round(), 10. * s, c.texte, 0.14) }
                let couleur = if lg.actif { c.texte } else { melange(c.texte, c.fond, 0.4) };
                let marque = match lg.coche { Some(true) => "✓", _ => "" };
                if !marque.is_empty() { let m = self.texte.mettre_en_ligne(marque, 14. * s, 600., false); self.texte.ecrire(&mut image, &m, (MARGE + 12.) * s, ((y + 20.) * s).round() as i32, couleur) }
                let m = self.texte.mettre_en_ligne(&lg.texte, 14. * s, 600., false);
                self.texte.ecrire(&mut image, &m, (MARGE + 14. + if lg.coche.is_some() { 18. } else { 0. }) * s, ((y + 20.) * s).round() as i32, couleur);
                if lg.sous { let m = self.texte.mettre_en_ligne("›", 14. * s, 600., false); self.texte.ecrire(&mut image, &m, (largeur - MARGE - 22.) * s, ((y + 20.) * s).round() as i32, couleur) }
            }
            y += hauteur(lg);
        }
        t.libre.store(false, std::sync::atomic::Ordering::Relaxed);
        p.surface.attach(Some(&t.wl), 0, 0);
        p.surface.damage_buffer(0, 0, l as i32, h as i32);
        if let Some(v) = &p.vue { v.set_destination(p.taille.0 as i32, p.taille.1 as i32) }
        if !p.pose {
            p.pose = true;
            if let Some(f) = &p.flou { let r = region(&g, &qh, p.taille, RAYON as i32); f.set_blur_region(Some(&r)); r.destroy() }
            if let Some(o) = ombres { p.ombres = poser_ombre(&o.create(&p.surface, &qh, ()), &g, &qh, &c, Place::Dock) }
        }
        p.surface.commit();
        p.tampons.push(t);
    }
    pub fn survoler_popup(&mut self) {
        let y = self.y;
        let Some(p) = &mut self.popup else { return };
        let mut haut = MARGE;
        let mut sous = None;
        for (i, l) in p.lignes.iter().enumerate() { if y >= haut && y < haut + hauteur(l) && !l.separateur { sous = Some(i) } haut += hauteur(l) }
        if sous != p.survol { p.survol = sous; self.dessiner_popup() }
    }
    pub fn cliquer_popup(&mut self) {
        let Some(p) = &self.popup else { return };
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

impl Dispatch<xdg_wm_base::XdgWmBase, ()> for App {
    fn event(_: &mut Self, b: &xdg_wm_base::XdgWmBase, e: xdg_wm_base::Event, _: &(), _: &Connection, _: &Qh) { if let xdg_wm_base::Event::Ping { serial } = e { b.pong(serial) } }
}
impl Dispatch<xdg_surface::XdgSurface, ()> for App {
    fn event(a: &mut Self, s: &xdg_surface::XdgSurface, e: xdg_surface::Event, _: &(), _: &Connection, _: &Qh) {
        if let xdg_surface::Event::Configure { serial } = e { s.ack_configure(serial); if let Some(p) = &mut a.popup { p.pret = true } a.dessiner_popup() }
    }
}
impl Dispatch<xdg_popup::XdgPopup, ()> for App {
    fn event(a: &mut Self, _: &xdg_popup::XdgPopup, e: xdg_popup::Event, _: &(), _: &Connection, _: &Qh) { if let xdg_popup::Event::PopupDone = e { a.fermer_popup() } }
}
wayland_client::delegate_noop!(App: ignore xdg_positioner::XdgPositioner);

//! Prototype : la barre du haut et le Dock de TippOS en Rust, sur KWin.
//! Tout est dessiné par le processeur dans de petits tampons partagés : ni OpenGL, ni Mesa, ni Qt. Rien n'est redessiné au repos.
mod applis;
mod dessin;
mod exec;
mod icones;
mod panneau;
mod popup;
mod son;
mod wayland;
mod zone;

use applis::{Appli, Applis, Couleurs};
use dessin::{MARGES, Modele, Texte};
use memmap2::MmapMut;
use resvg::tiny_skia::{Color, FilterQuality, Pixmap, PixmapMut, PixmapPaint, Transform};
use std::{collections::HashMap, fs::File, io::Read, os::fd::{AsFd, AsRawFd, FromRawFd, OwnedFd}, process::{Child, Command}, sync::{Arc, atomic::{AtomicBool, Ordering::Relaxed}}, time::Instant};
use wayland::*;
use zone::Zone;
use wayland_client::{Connection, QueueHandle, backend::ObjectId, globals::{GlobalList, registry_queue_init}};

// Mesures prises sur les captures de la 1.6 (écran de 1080, échelle 1)
const BARRE: u32 = 34;
const DOCK: u32 = 62;
const PAS: f32 = 68.; // d'une icône à la suivante
const GAUCHE: f32 = 44.; // du bord du Dock au milieu de la première icône
const DROITE: f32 = 45.;
const ICONE: f32 = 53.;
const PLEIN: f32 = 1.22; // loupe
const ACTIVE: u32 = 1;
const REDUITE: u32 = 2;
const HORS_BARRE: u32 = 0x1000;

type Qh = QueueHandle<App>;
type Globaux = (wl_compositor::WlCompositor, wl_shm::WlShm);

struct Tampon { wl: wl_buffer::WlBuffer, libre: Arc<AtomicBool>, memoire: MmapMut, taille: (u32, u32) }
fn tampon(g: &Globaux, qh: &Qh, l: u32, h: u32) -> Tampon {
    let octets = (l * h * 4) as usize;
    let f = File::from(unsafe { OwnedFd::from_raw_fd(libc::memfd_create(c"tippos-barre".as_ptr(), libc::MFD_CLOEXEC)) });
    f.set_len(octets as u64).expect("mémoire partagée");
    let memoire = unsafe { MmapMut::map_mut(&f) }.expect("mémoire partagée");
    let libre = Arc::new(AtomicBool::new(true));
    let fond = g.1.create_pool(f.as_fd(), octets as i32, qh, ());
    let wl = fond.create_buffer(0, l as i32, h as i32, l as i32 * 4, wl_shm::Format::Argb8888, qh, libre.clone());
    fond.destroy();
    Tampon { wl, libre, memoire, taille: (l, h) }
}

/// Une fenêtre collée au bord de l'écran.
struct Panneau {
    surface: wl_surface::WlSurface, couche: couche::ZwlrLayerSurfaceV1, vue: Option<wp_viewport::WpViewport>, flou: Option<flou::ExtBackgroundEffectSurfaceV1>,
    taille: (u32, u32), pret: bool, a_dessiner: bool, attend: bool, tampons: Vec<Tampon>, ombres: Vec<Tampon>, flou_pose: (u32, u32),
}
#[derive(Clone, Copy, PartialEq, Debug)]
enum Place { Barre, Dock }

struct Fenetre { wl: fenetre::OrgKdePlasmaWindow, appli: String, titre: String, etat: u32, pid: u32, connue: bool, rang: u32 }
/// Une icône du Dock, avec le ressort de sa loupe.
struct Case { appli: Appli, cle: String, repos: Pixmap, grande: Pixmap, zoom: f32, vitesse: f32, fenetres: Vec<ObjectId> }

struct App {
    qh: Qh, g: Globaux, ombres: Option<ombres::OrgKdeKwinShadowManager>, curseurs: Option<curseurs::WpCursorShapeManagerV1>, curseur: Option<curseur::WpCursorShapeDeviceV1>,
    activation: Option<activation::XdgActivationV1>, siege: Option<wl_seat::WlSeat>, souris: Option<wl_pointer::WlPointer>,
    barre: Panneau, dock: Panneau, echelle: f32, couleurs: Couleurs, theme: String, texte: Texte, logo: Option<(Pixmap, f32)>,
    applis: Applis, epingles: Vec<Appli>, cases: Vec<Case>, fenetres: HashMap<ObjectId, Fenetre>, numero: u32,
    sur: Option<Place>, x: f32, appui: Option<usize>, dernier: Instant, reste: f32, titre: String, heure: String,
    a_lancer: Option<Vec<String>>, enfants: Vec<Child>, debut: Instant, images: u64, annonce: bool, journal: bool,
    // Zone d'icônes
    zone: zone::Zone, zone_vue: u64, cache: HashMap<String, Pixmap>, x0: f32, y: f32, survol: Option<usize>, appui_zone: Option<(usize, u32)>,
    popup: Option<popup::Popup>, sous: Option<popup::Popup>, bulle: Option<popup::Popup>, sur_menu: Option<u8>, attente_menu: Option<(String, f32, u32)>, attente_sous: Option<(String, i32, usize)>, attente_son: Option<u32>, bulle_prevue: Option<Instant>, base: Option<popup::Base>,
    vues: Option<wp_viewporter::WpViewporter>, flous: Option<flous::ExtBackgroundEffectManagerV1>,
}

impl App {
    fn panneau(&mut self, p: Place) -> &mut Panneau { match p { Place::Barre => &mut self.barre, Place::Dock => &mut self.dock } }

    // ─── Contenu ───
    fn nommer(&mut self) {
        let l = applis::langue();
        let active = self.fenetres.values().find(|f| f.connue && f.etat & ACTIVE != 0 && f.etat & HORS_BARRE == 0).map(|f| (f.appli.clone(), f.titre.clone(), f.pid));
        let t = match active {
            Some((a, t, pid)) => self.applis.de_fenetre(&a, pid).map(|a| a.nom).unwrap_or(t),
            None => (if l.starts_with("fr") { "Bureau" } else if l.starts_with("ja") { "デスクトップ" } else { "Desktop" }).into(),
        };
        if t != self.titre { self.titre = t; self.barre.a_dessiner = true }
    }
    /// Épingles d'abord, puis les applis ouvertes qui n'en font pas partie, dans l'ordre d'ouverture.
    fn ranger(&mut self) {
        let mut l: Vec<(Appli, Vec<ObjectId>)> = vec![(Appli::simple("", "", "tippos-start"), vec![])];
        l.extend(self.epingles.iter().map(|a| (a.clone(), vec![])));
        let mut f: Vec<(u32, ObjectId, String, String, u32)> = self.fenetres.iter().filter(|(_, f)| f.connue && f.etat & HORS_BARRE == 0).map(|(i, f)| (f.rang, i.clone(), f.appli.clone(), f.titre.clone(), f.pid)).collect();
        f.sort_by_key(|f| f.0);
        for (_, i, id, titre, pid) in f {
            if self.journal { eprintln!("fenêtre : {id} « {titre} » ({pid})") }
            let a = self.applis.de_fenetre(&id, pid).unwrap_or_else(|| Appli::simple(if id.is_empty() { &titre } else { &id }, &titre, &id));
            match l.iter_mut().find(|(b, _)| b.id == a.id) { Some((_, v)) => v.push(i), None => l.push((a, vec![i])) }
        }
        let mut anciennes = std::mem::take(&mut self.cases);
        for (appli, fenetres) in l {
            let cle = format!("{}@{}", appli.icone, self.echelle);
            if let Some(i) = anciennes.iter().position(|c| c.cle == cle && c.appli.id == appli.id) { let mut c = anciennes.swap_remove(i); c.fenetres = fenetres; self.cases.push(c); continue }
            let s = self.echelle;
            let m = dessin::icone(&self.theme, &appli.icone).or_else(|| dessin::icone(&self.theme, "application-x-executable"));
            let faire = |t: f32, cote: f32| m.as_ref().map(|m: &Modele| { let n = (cote * s).round() as u32; dessin::tracer_icone(m, n, n, n as f32 / 2., n as f32 / 2., t * s) }).unwrap_or_else(|| Pixmap::new(1, 1).unwrap());
            let t = if appli.id.is_empty() { ICONE - 1. } else { ICONE };
            self.cases.push(Case { repos: faire(t, 62.), grande: faire(t * PLEIN, 66.), appli, cle, zoom: 1., vitesse: 0., fenetres });
        }
        let l = (GAUCHE + DROITE + PAS * (self.cases.len() as f32 - 1.)) as u32;
        if l != self.dock.taille.0 { self.dock.couche.set_size(l, DOCK); self.dock.surface.commit(); self.dock.pret = false } // la taille revient ensuite de KWin
        self.dock.a_dessiner = true;
        unsafe { libc::malloc_trim(0) }; // les dessins vectoriels lus ne servent plus
    }
    fn milieu(i: usize) -> f32 { GAUCHE + PAS * i as f32 }
    fn case_sous(&self) -> Option<usize> {
        if self.sur != Some(Place::Dock) { return None }
        let i = ((self.x - GAUCHE) / PAS + 0.5).floor();
        (i >= 0. && (i as usize) < self.cases.len()).then_some(i as usize)
    }

    /// Ressort de Qt (spring 6, damping 0,42, mass 0,7), par pas de 16 ms. Rend vrai tant que ça bouge.
    fn animer(&mut self) -> bool {
        let t = self.dernier.elapsed().as_secs_f32().min(0.1) * 1000. + self.reste;
        self.dernier = Instant::now();
        let (pas, portee, sous, appui, sur, x) = ((t / 16.) as u32, PAS * 2.3, self.case_sous(), self.appui, self.sur, self.x);
        self.reste = t - pas as f32 * 16.;
        let mut bouge = false;
        for (i, c) in self.cases.iter_mut().enumerate() {
            let e = match i {
                0 => if sous == Some(0) { 0. } else { portee }, // le menu ne suit que sa propre place
                _ if sur == Some(Place::Dock) && sous != Some(0) => (x - Self::milieu(i)).abs().min(portee),
                _ => portee,
            };
            let but = (1. + (PLEIN - 1.) * (1. + (std::f32::consts::PI * e / portee).cos()) / 2.) * if appui == Some(i) { 0.88 } else { 1. };
            for _ in 0..pas { c.vitesse += (6. * (but - c.zoom) - 0.42 * c.vitesse) / 0.7; c.zoom += c.vitesse * 0.016 }
            if (but - c.zoom).abs() < 0.002 && c.vitesse.abs() < 0.02 { c.zoom = but; c.vitesse = 0. } else { bouge = true }
        }
        bouge
    }

    // ─── Dessin ───
    fn dessiner(&mut self, place: Place) {
        let p = self.panneau(place);
        if !p.pret || !p.a_dessiner || p.attend { return }
        p.a_dessiner = false;
        let bouge = place == Place::Dock && self.animer();
        let (s, qh, g, couleurs, ombres) = (self.echelle, self.qh.clone(), self.g.clone(), self.couleurs, self.ombres.clone());
        let p = self.panneau(place);
        let (l, h) = (((p.taille.0 as f32) * s).round() as u32, ((p.taille.1 as f32) * s).round() as u32);
        p.tampons.retain(|t| t.taille == (l, h) || { t.wl.destroy(); false });
        let mut t = match p.tampons.iter().position(|t| t.libre.load(Relaxed)) { Some(i) => p.tampons.swap_remove(i), None => tampon(&g, &qh, l, h) };
        let mut image = PixmapMut::from_bytes(&mut t.memoire, l, h).unwrap();
        image.fill(Color::TRANSPARENT);
        match place { Place::Barre => self.dessiner_barre(&mut image, s), Place::Dock => self.dessiner_dock(&mut image, s) }
        let p = self.panneau(place);
        t.libre.store(false, Relaxed);
        p.surface.attach(Some(&t.wl), 0, 0);
        p.surface.damage_buffer(0, 0, l as i32, h as i32);
        if let Some(v) = &p.vue { v.set_destination(p.taille.0 as i32, p.taille.1 as i32) }
        if p.flou_pose != p.taille {
            p.flou_pose = p.taille;
            if let Some(f) = &p.flou { let r = region(&g, &qh, p.taille, if place == Place::Dock { 22 } else { 0 }); f.set_blur_region(Some(&r)); r.destroy() }
            if p.ombres.is_empty() && let Some(o) = ombres { p.ombres = poser_ombre(&o.create(&p.surface, &qh, ()), &g, &qh, &couleurs, place) } // créée avec son contenu : KWin lit l'ombre une seule fois, quand la surface l'apprend
        }
        p.surface.frame(&qh, place); // aucun autre dessin avant que KWin ait montré celui-ci
        p.attend = true;
        p.a_dessiner = bouge;
        p.surface.commit();
        p.tampons.push(t);
        self.images += 1;
        if place == Place::Barre || bouge { return }
        for (i, f) in self.cases.iter().enumerate().flat_map(|(i, c)| c.fenetres.iter().map(move |f| (i, f))) {
            if let Some(f) = self.fenetres.get(f) { f.wl.set_minimized_geometry(&self.dock.surface, (Self::milieu(i) - PAS / 2.) as u32, 0, PAS as u32, DOCK) } // où la fenêtre se range
        }
    }
    fn dessiner_barre(&mut self, p: &mut PixmapMut, s: f32) {
        let (c, v) = (self.couleurs, dessin::verre(&self.couleurs));
        let (l, h) = (p.width() as f32, p.height() as f32);
        dessin::rectangle(p, 0., 0., l, h, v.barre.0, v.barre.1);
        if self.logo.as_ref().is_none_or(|(_, e)| *e != s) {
            let n = (24. * s).round() as u32;
            self.logo = dessin::icone(&self.theme, "tippos-start").map(|m| (dessin::tracer_icone(&m, n, n, n as f32 / 2., n as f32 / 2., 22. * s), s));
        }
        if let Some((i, _)) = &self.logo { p.draw_pixmap((14. * s).round() as i32, (5. * s).round() as i32, i.as_ref(), &PixmapPaint::default(), Transform::identity(), None) }
        let base = (20. * s + 2.).round() as i32; // ligne de base de KDE : 22, 27 et 32 px à 100, 125 et 150 % (mesuré)
        let t = self.texte.ligne_bornee(&self.titre, 14. * s, 600., 320. * s);
        self.texte.ecrire(p, &t, 52. * s, base, c.texte);
        let (jour, heure) = self.heure.rsplit_once('\u{2002}').unwrap_or(("", &self.heure));
        let t = self.texte.date_heure(jour, heure, 14. * s, 600.);
        self.texte.ecrire(p, &t, l - 14.75 * s - t.largeur, base, c.texte);
        self.x0 = (l - 14.75 * s - t.largeur) / s;
        self.dessiner_zone(p, s);
    }
    fn dessiner_dock(&mut self, p: &mut PixmapMut, s: f32) {
        let c = self.couleurs;
        let (l, h) = (p.width() as f32, p.height() as f32);
        dessin::cadre(p, l, h, s, &c);
        for (i, k) in self.cases.iter().enumerate() {
            let x = Self::milieu(i);
            let etats: Vec<u32> = k.fenetres.iter().filter_map(|f| self.fenetres.get(f)).map(|f| f.etat).collect();
            let active = etats.iter().any(|e| e & ACTIVE != 0);
            let gauche = ((x - PAS / 2.) * s).round();
            if active { dessin::plaque(p, gauche, 0., (PAS * s).round(), h, 15. * s, c.texte, if c.clair { 0.10 } else { 0.11 }) }
            if !etats.is_empty() {
                let (t, a) = if active { (c.accent, 1.) } else { (c.texte, match (etats.iter().all(|e| e & REDUITE != 0), c.clair) { (true, true) => 0.4, (true, false) => 0.28, (false, true) => 0.7, (false, false) => 0.55 }) };
                let e = (3. * s).round();
                dessin::rectangle(p, gauche + (15. * s).round(), h - e, (38. * s).round(), e, t, a);
            }
            let y = if i == 0 { 29.6 } else { 30. } * s;
            if k.zoom == 1. {
                let n = k.repos.width() as f32 / 2.;
                p.draw_pixmap((x * s - n).round() as i32, (y - n).round() as i32, k.repos.as_ref(), &PixmapPaint::default(), Transform::identity(), None);
            } else {
                let (z, n) = (k.zoom / PLEIN, k.grande.width() as f32 / 2.);
                p.draw_pixmap(0, 0, k.grande.as_ref(), &PixmapPaint { quality: FilterQuality::Bilinear, ..Default::default() }, Transform::from_row(z, 0., 0., z, x * s - n * z, y - n * z), None);
            }
        }
    }

    // ─── Gestes ───
    fn cliquer(&mut self, i: usize, serie: u32) {
        let Some(c) = self.cases.get(i) else { return };
        if c.appli.id.is_empty() { // le menu reste celui de KDE dans ce prototype
            return self.lancer(["busctl", "--user", "call", "org.kde.kglobalaccel", "/component/plasmashell", "org.kde.kglobalaccel.Component", "invokeShortcut", "s", "activate application launcher"].map(String::from).to_vec());
        }
        if c.fenetres.is_empty() {
            let mut commande = ["systemd-run", "--user", "--quiet", "--collect", "--slice=app.slice", "-E", "XDG_ACTIVATION_TOKEN=", "--"].map(String::from).to_vec();
            commande.extend(c.appli.commande.iter().cloned());
            if let (Some(a), Some(s)) = (self.activation.clone(), self.siege.clone()) { // le jeton permet à KWin de mettre la nouvelle fenêtre devant
                let j = a.get_activation_token(&self.qh, ());
                j.set_serial(serie, &s); j.set_surface(&self.dock.surface); j.commit();
                self.a_lancer = Some(commande);
            } else { self.lancer(commande) }
            return
        }
        // Une fenêtre active seule est rangée ; sinon la suivante du groupe passe devant
        let a = c.fenetres.iter().position(|f| self.fenetres.get(f).is_some_and(|f| f.etat & ACTIVE != 0));
        let cible = &c.fenetres[a.map_or(0, |a| (a + 1) % c.fenetres.len())];
        let Some(f) = self.fenetres.get(cible) else { return };
        if a.is_some() && c.fenetres.len() == 1 { f.wl.set_state(REDUITE, REDUITE) } else { f.wl.set_state(REDUITE, 0); f.wl.set_state(ACTIVE, ACTIVE) }
    }
    fn lancer(&mut self, c: Vec<String>) {
        match Command::new(&c[0]).args(&c[1..]).spawn() { Ok(e) => self.enfants.push(e), Err(e) => eprintln!("lancement impossible : {} ({e})", c[0]) }
    }
    fn minute(&mut self) {
        self.enfants.retain_mut(|e| matches!(e.try_wait(), Ok(None)));
        let h = applis::date();
        if h != self.heure { self.heure = h; self.barre.a_dessiner = true }
        if self.journal { eprintln!("images dessinées : {}", self.images) }
    }
}

fn region(g: &Globaux, qh: &Qh, (l, h): (u32, u32), r: i32) -> wl_region::WlRegion {
    let z = g.0.create_region(qh, ());
    let (l, h) = (l as i32, h as i32);
    z.add(0, r, l, h - 2 * r);
    for y in 0..r { // coins ronds, ligne par ligne
        let d = r as f32 - (y as f32 + 0.5);
        let x = (r as f32 - ((r * r) as f32 - d * d).sqrt()).round() as i32;
        z.add(x, y, l - 2 * x, 1); z.add(x, h - 1 - y, l - 2 * x, 1);
    }
    z
}
fn poser_ombre(o: &ombre::OrgKdeKwinShadow, g: &Globaux, qh: &Qh, c: &Couleurs, place: Place) -> Vec<Tampon> {
    let t: Vec<Tampon> = dessin::ombres(c).iter().map(|i| { let mut t = tampon(g, qh, i.width(), i.height()); t.memoire.copy_from_slice(i.data()); t }).collect();
    let b: Vec<_> = t.iter().map(|t| &t.wl).collect();
    if place == Place::Dock {
        o.attach_left(&b[0]); o.attach_top_left(&b[1]); o.attach_top(&b[2]); o.attach_top_right(&b[3]); o.attach_right(&b[4]); o.attach_bottom_right(&b[5]); o.attach_bottom(&b[6]); o.attach_bottom_left(&b[7]);
        o.set_top_offset(MARGES[0] as f64); o.set_right_offset(MARGES[1] as f64); o.set_bottom_offset(MARGES[2] as f64); o.set_left_offset(MARGES[3] as f64);
    } else { o.attach_bottom(&b[6]); o.set_bottom_offset(MARGES[2] as f64) }
    o.commit();
    t
}

struct Outils { couches: couches::ZwlrLayerShellV1, vues: Option<wp_viewporter::WpViewporter>, echelles: Option<echelles::WpFractionalScaleManagerV1>, flous: Option<flous::ExtBackgroundEffectManagerV1>, ombres: Option<ombres::OrgKdeKwinShadowManager> }
fn ouvrir(place: Place, largeur: u32, g: &Globaux, o: &Outils, qh: &Qh) -> Panneau {
    let surface = g.0.create_surface(qh, ());
    // « dock » : KWin y reconnaît une barre, avec le même flou, les mêmes règles et la même place réservée que celles de Plasma
    let c = o.couches.get_layer_surface(&surface, None, couches::Layer::Top, "dock".into(), qh, place);
    use couche::Anchor as A;
    match place {
        Place::Barre => { c.set_anchor(A::Top | A::Left | A::Right); c.set_size(0, BARRE); c.set_exclusive_zone(BARRE as i32) }
        Place::Dock => { c.set_anchor(A::Bottom); c.set_size(largeur, DOCK); c.set_margin(0, 0, 8, 0); c.set_exclusive_zone(DOCK as i32) }
    }
    if let Some(e) = &o.echelles { e.get_fractional_scale(&surface, qh, ()); }
    let p = Panneau { vue: o.vues.as_ref().map(|v| v.get_viewport(&surface, qh, ())), flou: o.flous.as_ref().map(|f| f.get_background_effect(&surface, qh, ())),
        surface, couche: c, taille: (largeur, 0), pret: false, a_dessiner: false, attend: false, tampons: vec![], ombres: vec![], flou_pose: (0, 0) };
    p.surface.commit();
    p
}

/// Pour peser le lecteur d'écran : la liaison AccessKit est ouverte, l'arbre des boutons reste à décrire.
#[cfg(feature = "acces")]
struct Acces;
#[cfg(feature = "acces")]
impl accesskit::ActivationHandler for Acces { fn request_initial_tree(&mut self) -> Option<accesskit::TreeUpdate> { None } }
#[cfg(feature = "acces")]
impl accesskit::ActionHandler for Acces { fn do_action(&mut self, _: accesskit::ActionRequest) {} }
#[cfg(feature = "acces")]
impl accesskit::DeactivationHandler for Acces { fn deactivate_accessibility(&mut self) {} }

fn main() {
    let _contexte = exec::entrer();
    let debut = Instant::now();
    applis::preparer_dates();
    let co = Connection::connect_to_env().expect("KWin ne répond pas");
    let (globaux, mut file): (GlobalList, _) = registry_queue_init::<App>(&co).expect("KWin ne répond pas");
    let qh = file.handle();
    let g: Globaux = (globaux.bind(&qh, 4..=6, ()).expect("wl_compositor"), globaux.bind(&qh, 1..=1, ()).expect("wl_shm"));
    let o = Outils { couches: globaux.bind(&qh, 1..=4, ()).expect("ce bureau ne sait pas poser de barre (wlr-layer-shell)"), vues: globaux.bind(&qh, 1..=1, ()).ok(),
        echelles: globaux.bind(&qh, 1..=1, ()).ok(), flous: globaux.bind(&qh, 1..=1, ()).ok(), ombres: globaux.bind(&qh, 1..=2, ()).ok() };
    let liste: Option<fenetres::OrgKdePlasmaWindowManagement> = globaux.bind(&qh, 13..=18, ()).ok();
    if liste.is_none() { eprintln!("KWin refuse la liste des fenêtres : il manque le .desktop avec X-KDE-Wayland-Interfaces") }
    if o.flous.is_none() { eprintln!("KWin ne propose pas le flou") }

    let mut applis = Applis::default();
    let epingles = applis.epinglees();
    let largeur = (GAUCHE + DROITE + PAS * epingles.len() as f32) as u32;
    let mut app = App {
        barre: ouvrir(Place::Barre, 0, &g, &o, &qh), dock: ouvrir(Place::Dock, largeur, &g, &o, &qh),
        curseurs: globaux.bind(&qh, 1..=1, ()).ok(), curseur: None, activation: globaux.bind(&qh, 1..=1, ()).ok(), siege: globaux.bind(&qh, 5..=8, ()).ok(), souris: None,
        qh: qh.clone(), g, ombres: o.ombres.clone(), echelle: 1., couleurs: applis::couleurs(), theme: applis::theme_icones(), texte: Texte::new(), logo: None, applis, epingles, cases: vec![], fenetres: HashMap::new(), numero: 0,
        sur: None, x: 0., appui: None, dernier: Instant::now(), reste: 0., titre: String::new(), heure: applis::date(), a_lancer: None, enfants: vec![],
        debut, images: 0, annonce: false, journal: std::env::var_os("TIPPOS_JOURNAL").is_some(),
        zone: Zone::demarrer(), zone_vue: 0, cache: HashMap::new(), x0: 0., y: 0., survol: None, appui_zone: None, popup: None, sous: None, bulle: None, sur_menu: None, attente_menu: None, attente_sous: None, attente_son: None, bulle_prevue: None,
        base: globaux.bind(&qh, 1..=5, ()).ok(), vues: o.vues.clone(), flous: o.flous.clone(),
    };
    // Deux allers-retours : la taille, l'échelle et les fenêtres déjà ouvertes sont connues avant la première image
    for _ in 0..2 { file.roundtrip(&mut app).expect("KWin ne répond plus"); }
    app.nommer(); app.ranger();
    #[cfg(feature = "acces")]
    let _acces = accesskit_unix::Adapter::new(Acces, Acces, Acces);

    // Réveil à la minute exacte, et tout de suite si l'heure est réglée ou si le PC sort de veille
    let reveil = unsafe { OwnedFd::from_raw_fd(libc::timerfd_create(libc::CLOCK_REALTIME, libc::TFD_CLOEXEC | libc::TFD_NONBLOCK)) };
    let armer = || unsafe {
        let mut t: libc::itimerspec = std::mem::zeroed();
        t.it_value.tv_sec = (libc::time(std::ptr::null_mut()) / 60 + 1) * 60;
        libc::timerfd_settime(reveil.as_raw_fd(), libc::TFD_TIMER_ABSTIME | libc::TFD_TIMER_CANCEL_ON_SET, &t, std::ptr::null_mut());
    };
    armer();
    loop {
        file.dispatch_pending(&mut app).expect("KWin a coupé la liaison");
        app.dessiner(Place::Barre); app.dessiner(Place::Dock);
        co.flush().ok();
        let Some(lecture) = file.prepare_read() else { continue };
        let mut f = [lecture.connection_fd().as_raw_fd(), reveil.as_raw_fd(), app.zone.lecture.as_raw_fd()].map(|fd| libc::pollfd { fd, events: libc::POLLIN, revents: 0 });
        let delai = app.bulle_prevue.map_or(-1, |t| t.saturating_duration_since(Instant::now()).as_millis().min(60_000) as i32); // l'infobulle attend une demi-seconde ; sinon le programme dort sans limite
        unsafe { libc::poll(f.as_mut_ptr(), 3, delai) };
        if f[0].revents != 0 { lecture.read().ok(); } else { drop(lecture) }
        if f[2].revents != 0 { let mut o = [0u8; 64]; while matches!((&app.zone.lecture).read(&mut o), Ok(n) if n > 0) {} app.zone_changee() }
        if app.bulle_prevue.is_some_and(|t| Instant::now() >= t) { app.bulle_prevue = None; app.montrer_bulle() }
        if f[1].revents != 0 { let mut n = [0u8; 8]; unsafe { libc::read(reveil.as_raw_fd(), n.as_mut_ptr().cast(), 8) }; armer(); app.minute() }
    }
}

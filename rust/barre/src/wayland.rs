//! Ce que KWin nous dit, et comment l'appli y répond.
use crate::{ACTIVE, App, Fenetre, HORS_BARRE, Place, Qh};
use std::{sync::{Arc, atomic::{AtomicBool, Ordering::Relaxed}}, time::Instant};
pub use wayland_client::protocol::{wl_buffer, wl_callback, wl_compositor, wl_pointer, wl_region, wl_registry, wl_seat, wl_shm, wl_shm_pool, wl_surface};
use wayland_client::{Connection, Dispatch, Proxy, WEnum, delegate_noop, globals::GlobalListContents};
pub use wayland_protocols::{
    ext::background_effect::v1::client::{ext_background_effect_manager_v1 as flous, ext_background_effect_surface_v1 as flou},
    wp::{cursor_shape::v1::client::{wp_cursor_shape_device_v1 as curseur, wp_cursor_shape_manager_v1 as curseurs},
         fractional_scale::v1::client::{wp_fractional_scale_manager_v1 as echelles, wp_fractional_scale_v1 as echelle},
         viewporter::client::{wp_viewport, wp_viewporter}},
    xdg::activation::v1::client::{xdg_activation_token_v1 as jeton, xdg_activation_v1 as activation},
};
pub use wayland_protocols_plasma::{
    shadow::client::{org_kde_kwin_shadow as ombre, org_kde_kwin_shadow_manager as ombres},
    plasma_window_management::client::{org_kde_plasma_window as fenetre, org_kde_plasma_window_management as fenetres},
};
pub use wayland_protocols_wlr::layer_shell::v1::client::{zwlr_layer_shell_v1 as couches, zwlr_layer_surface_v1 as couche};

impl Dispatch<wl_registry::WlRegistry, GlobalListContents> for App { fn event(_: &mut Self, _: &wl_registry::WlRegistry, _: wl_registry::Event, _: &GlobalListContents, _: &Connection, _: &Qh) {} }
impl Dispatch<wl_buffer::WlBuffer, Arc<AtomicBool>> for App {
    fn event(_: &mut Self, _: &wl_buffer::WlBuffer, e: wl_buffer::Event, libre: &Arc<AtomicBool>, _: &Connection, _: &Qh) { if let wl_buffer::Event::Release = e { libre.store(true, Relaxed) } }
}
impl Dispatch<wl_callback::WlCallback, Place> for App {
    fn event(a: &mut Self, _: &wl_callback::WlCallback, _: wl_callback::Event, p: &Place, _: &Connection, _: &Qh) {
        a.panneau(*p).attend = false;
        if !a.annonce && !a.barre.attend && !a.dock.attend && a.images >= 2 { a.annonce = true; eprintln!("première image complète : {:.1} ms", a.debut.elapsed().as_secs_f64() * 1000.) }
    }
}
impl Dispatch<couche::ZwlrLayerSurfaceV1, Place> for App {
    fn event(a: &mut Self, c: &couche::ZwlrLayerSurfaceV1, e: couche::Event, p: &Place, _: &Connection, _: &Qh) {
        match e {
            couche::Event::Configure { serial, width, height } => { c.ack_configure(serial); let p = a.panneau(*p); p.taille = (width, height); p.pret = true; p.a_dessiner = true }
            couche::Event::Closed => std::process::exit(0), // écran débranché : systemd relance
            _ => {}
        }
    }
}
impl Dispatch<echelle::WpFractionalScaleV1, ()> for App {
    fn event(a: &mut Self, _: &echelle::WpFractionalScaleV1, e: echelle::Event, _: &(), _: &Connection, _: &Qh) {
        if let echelle::Event::PreferredScale { scale } = e && a.echelle != scale as f32 / 120. {
            a.echelle = scale as f32 / 120.; a.barre.a_dessiner = true;
            if !a.cases.is_empty() { a.ranger() }
        }
    }
}
impl Dispatch<wl_seat::WlSeat, ()> for App {
    fn event(a: &mut Self, s: &wl_seat::WlSeat, e: wl_seat::Event, _: &(), _: &Connection, qh: &Qh) {
        if let wl_seat::Event::Capabilities { capabilities: WEnum::Value(c) } = e && c.contains(wl_seat::Capability::Pointer) && a.souris.is_none() {
            let p = s.get_pointer(qh, ());
            a.curseur = a.curseurs.as_ref().map(|c| c.get_pointer(&p, qh, ()));
            a.souris = Some(p);
        }
    }
}
impl App {
    fn survoler_barre(&mut self) {
        let k = self.cellule_sous();
        if k != self.survol {
            self.survol = k; self.barre.a_dessiner = true;
            self.fermer_niveau(2);
            self.bulle_prevue = (k.is_some() && self.popup.is_none()).then(|| Instant::now() + std::time::Duration::from_millis(500));
        }
    }
    /// La souris quitte un menu : plus de ligne choisie, mais un sous-menu ouvert reste.
    pub fn quitter_popup(&mut self, n: u8) {
        let p = if n == 0 { &mut self.popup } else { &mut self.sous };
        if let Some(p) = p { p.survol = None; self.dessiner_popup(n) }
    }
    fn reveiller(&mut self) {
        if self.dock.a_dessiner { return }
        self.dock.a_dessiner = true;
        if !self.dock.attend { self.dernier = Instant::now(); self.reste = 16. } // le Dock dormait : l'animation part de maintenant
    }
}
impl Dispatch<wl_pointer::WlPointer, ()> for App {
    fn event(a: &mut Self, _: &wl_pointer::WlPointer, e: wl_pointer::Event, _: &(), _: &Connection, _: &Qh) {
        match e {
            wl_pointer::Event::Enter { serial, surface, surface_x, surface_y, .. } => {
                if let Some(c) = &a.curseur { c.set_shape(serial, curseur::Shape::Default) }
                a.sur_menu = [&a.popup, &a.sous].iter().position(|p| p.as_ref().is_some_and(|p| p.surface == surface)).map(|n| n as u8);
                a.sur = if a.sur_menu.is_some() { None } else { Some(if surface == a.dock.surface { Place::Dock } else { Place::Barre }) };
                a.x = surface_x as f32; a.y = surface_y as f32;
                if let Some(n) = a.sur_menu { a.survoler_popup(n) }
                if a.sur == Some(Place::Barre) { a.survoler_barre() }
                if a.sur == Some(Place::Dock) { a.reveiller() }
            }
            wl_pointer::Event::Leave { .. } => {
                if a.sur == Some(Place::Dock) { a.reveiller() }
                let barre = a.sur == Some(Place::Barre);
                let menu = a.sur_menu.take();
                a.sur = None; a.appui = None; a.appui_zone = None;
                if barre { a.survoler_barre() }
                if let Some(n) = menu { a.quitter_popup(n) }
            }
            wl_pointer::Event::Motion { surface_x, surface_y, .. } => {
                a.x = surface_x as f32; a.y = surface_y as f32;
                if a.sur == Some(Place::Dock) { a.reveiller() }
                if a.sur == Some(Place::Barre) { a.survoler_barre() }
                if let Some(n) = a.sur_menu { a.survoler_popup(n) }
            }
            wl_pointer::Event::Button { button, state, .. } if a.panneau_ouvert() && a.sur_menu == Some(0) => {
                if button == 0x110 { if state == WEnum::Value(wl_pointer::ButtonState::Pressed) { a.panneau_appui() } else { a.panneau_relache() } }
            }
            wl_pointer::Event::Axis { axis: WEnum::Value(wl_pointer::Axis::VerticalScroll), value, .. } if a.panneau_ouvert() && a.sur_menu == Some(0) => a.panneau_molette(value),
            wl_pointer::Event::Button { button, state, .. } if a.sur_menu.is_some() => { if let Some(n) = a.sur_menu && button == 0x110 && state == WEnum::Value(wl_pointer::ButtonState::Released) { a.cliquer_popup(n) } }
            wl_pointer::Event::Button { serial, button, state, .. } if a.sur == Some(Place::Barre) && matches!(button, 0x110 | 0x111 | 0x112) => {
                let sous = a.cellule_sous();
                a.fermer_niveau(2); a.bulle_prevue = None;
                if state == WEnum::Value(wl_pointer::ButtonState::Pressed) { a.appui_zone = sous.map(|k| (k, button)) }
                else if let Some((k, b)) = a.appui_zone.take() && sous == Some(k) && b == button { a.cliquer_zone(k, button, serial) }
                a.barre.a_dessiner = true
            }
            wl_pointer::Event::Axis { axis: WEnum::Value(wl_pointer::Axis::VerticalScroll), value, .. } if a.sur == Some(Place::Barre) => { if let Some(k) = a.cellule_sous() { a.defiler_zone(k, value) } }
            wl_pointer::Event::Button { serial, button: 0x110, state, .. } if a.sur == Some(Place::Dock) => {
                let sous = a.case_sous();
                if state == WEnum::Value(wl_pointer::ButtonState::Pressed) { a.appui = sous } else if let Some(i) = a.appui.take() && sous == Some(i) { a.cliquer(i, serial) }
                a.reveiller()
            }
            _ => {}
        }
    }
}
impl Dispatch<jeton::XdgActivationTokenV1, ()> for App {
    fn event(a: &mut Self, j: &jeton::XdgActivationTokenV1, e: jeton::Event, _: &(), _: &Connection, _: &Qh) {
        if let jeton::Event::Done { token } = e { j.destroy(); if let Some(mut c) = a.a_lancer.take() { c[6].push_str(&token); a.lancer(c) } }
    }
}
impl Dispatch<fenetres::OrgKdePlasmaWindowManagement, ()> for App {
    fn event(a: &mut Self, m: &fenetres::OrgKdePlasmaWindowManagement, e: fenetres::Event, _: &(), _: &Connection, qh: &Qh) {
        if let fenetres::Event::WindowWithUuid { uuid, .. } = e {
            let wl = m.get_window_by_uuid(uuid, qh, ()); a.numero += 1;
            a.fenetres.insert(wl.id(), Fenetre { wl, appli: String::new(), titre: String::new(), etat: 0, pid: 0, connue: false, rang: a.numero });
        }
    }
}
impl Dispatch<fenetre::OrgKdePlasmaWindow, ()> for App {
    fn event(a: &mut Self, w: &fenetre::OrgKdePlasmaWindow, e: fenetre::Event, _: &(), _: &Connection, _: &Qh) {
        let Some(f) = a.fenetres.get_mut(&w.id()) else { return };
        match e {
            fenetre::Event::TitleChanged { title } => { f.titre = title; if f.connue && f.etat & ACTIVE != 0 { a.nommer() } return }
            fenetre::Event::AppIdChanged { app_id } => f.appli = app_id,
            fenetre::Event::PidChanged { pid } => f.pid = pid,
            fenetre::Event::StateChanged { flags } => {
                let avant = std::mem::replace(&mut f.etat, flags);
                if !f.connue || avant == flags { return }
                if (avant ^ flags) & HORS_BARRE == 0 { a.dock.a_dessiner = true; return a.nommer() }
            }
            fenetre::Event::InitialState => f.connue = true,
            fenetre::Event::Unmapped => { if let Some(f) = a.fenetres.remove(&w.id()) { f.wl.destroy() } }
            _ => return,
        }
        if a.fenetres.get(&w.id()).is_none_or(|f| f.connue) && !a.cases.is_empty() { a.nommer(); a.ranger() }
    }
}
delegate_noop!(App: ignore wl_compositor::WlCompositor);
delegate_noop!(App: ignore wl_surface::WlSurface);
delegate_noop!(App: ignore wl_region::WlRegion);
delegate_noop!(App: ignore wl_shm::WlShm);
delegate_noop!(App: ignore wl_shm_pool::WlShmPool);
delegate_noop!(App: ignore wp_viewporter::WpViewporter);
delegate_noop!(App: ignore wp_viewport::WpViewport);
delegate_noop!(App: ignore echelles::WpFractionalScaleManagerV1);
delegate_noop!(App: ignore curseurs::WpCursorShapeManagerV1);
delegate_noop!(App: ignore curseur::WpCursorShapeDeviceV1);
delegate_noop!(App: ignore activation::XdgActivationV1);
delegate_noop!(App: ignore couches::ZwlrLayerShellV1);
delegate_noop!(App: ignore flous::ExtBackgroundEffectManagerV1);
delegate_noop!(App: ignore flou::ExtBackgroundEffectSurfaceV1);
delegate_noop!(App: ignore ombres::OrgKdeKwinShadowManager);
delegate_noop!(App: ignore ombre::OrgKdeKwinShadow);

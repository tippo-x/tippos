//! Le panneau du son, en Rust : curseur de volume, sourdine, choix de la sortie. Même mise en page que le panneau Son de TippOS (capture `regard`, `06-son.png`) :
//! 360 px de large, marge de 20, rayon de 24, fiche arrondie pour la sortie, curseur de 24 px à pastille blanche, interrupteur.
//! Une fenêtre `xdg_popup` comme les menus ; ni fil ni minuterie : elle n'est redessinée que par un geste ou un changement annoncé par le serveur de son.
use crate::{App, applis::Couleurs, dessin::{self, Texte}, icones::texte3, popup::Genre, region, poser_ombre, tampon, Place, zone::{self, CmdSon, Etat}};
use resvg::tiny_skia::{Color, Pixmap, PixmapMut, PixmapPaint, Transform};
use std::{collections::HashMap, sync::atomic::Ordering::Relaxed};

pub const LARGEUR: f32 = 360.;
pub const RAYON: f32 = 24.;
const PISTE: [f32; 4] = [32., 183., 254., 24.];

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Cible { Reglage, Piste, Sourdine, Sortie(usize) }
pub struct Page { pub hauteur: f32, pub regions: Vec<(Cible, [f32; 4])>, rangee: [f32; 4], carte2: Option<[f32; 4]>, autres: Vec<usize> }

/// Positions (pixels logiques, depuis le coin du panneau) de tout ce qui se dessine et se touche.
pub fn page(e: &Etat) -> Page {
    let autres: Vec<usize> = e.sorties.iter().enumerate().filter(|(_, s)| s.nom != e.sortie_defaut).map(|(i, _)| i).collect();
    let rangee = [20., 234., 320., 44.];
    let mut regions = vec![(Cible::Reglage, [306., 21., 36., 32.]), (Cible::Piste, [PISTE[0], PISTE[1] - 4., PISTE[2], PISTE[3] + 8.]), (Cible::Sourdine, rangee)];
    let (mut hauteur, mut carte2) = (298., None);
    if !autres.is_empty() {
        let c2 = [20., 311., 320., 10. + 40. * autres.len() as f32];
        for k in 0..autres.len() { regions.push((Cible::Sortie(autres[k]), [28., c2[1] + 5. + 40. * k as f32, 304., 40.])) }
        hauteur = c2[1] + c2[3] + 20.; carte2 = Some(c2);
    }
    Page { hauteur, regions, rangee, carte2, autres }
}
fn melange(a: [u8; 3], b: [u8; 3], t: f32) -> [u8; 3] { [0, 1, 2].map(|i| (a[i] as f32 * t + b[i] as f32 * (1. - t)).round() as u8) }
fn icone<'a>(cache: &'a mut HashMap<String, Pixmap>, theme: &str, noms: &[&str], n: u32, c: [u8; 3]) -> Option<&'a Pixmap> {
    let cle = format!("p|{}|{n}|{c:?}", noms[0]);
    if !cache.contains_key(&cle) {
        let m = noms.iter().find_map(|nom| dessin::icone_zone(theme, nom, "", c))?;
        cache.insert(cle.clone(), dessin::tracer_icone(&m, n, n, n as f32 / 2., n as f32 / 2., n as f32));
    }
    cache.get(&cle)
}
/// Écrit une ligne ; `droite` : `x` est le bord droit. Rend la largeur.
#[allow(clippy::too_many_arguments)]
fn ecrire(t: &mut Texte, img: &mut PixmapMut, s: f32, txt: &str, taille: f32, graisse: f32, x: f32, base: f32, col: [u8; 3], droite: bool, max: f32) -> f32 {
    let l = t.ligne_bornee(txt, taille * s, graisse, max * s);
    let x = if droite { x * s - l.largeur } else { x * s };
    t.ecrire(img, &l, x, (base * s).round() as i32, col);
    l.largeur / s
}
fn px(v: f32, s: f32) -> f32 { (v * s).round() }

#[allow(clippy::too_many_arguments)]
fn tracer(img: &mut PixmapMut, s: f32, c: &Couleurs, t: &mut Texte, cache: &mut HashMap<String, Pixmap>, theme: &str, e: &Etat, pg: &Page, glisse: Option<u32>, survol: Option<Cible>) {
    let (pct, muet) = e.son.unwrap_or((0, false));
    let pct = glisse.unwrap_or(pct).min(100);
    let discret = melange(c.texte, c.fond, 0.62);
    let fiche = if c.clair { 0.06 } else { 0.075 };
    // Titre et réglages
    ecrire(t, img, s, texte3("Volume", "Volume audio", "音量"), 27., 700., 20., 46., c.texte, false, 280.);
    if survol == Some(Cible::Reglage) { dessin::plaque(img, px(310., s), px(23., s), px(28., s), px(28., s), 14. * s, c.texte, 0.12) }
    match icone(cache, theme, &["configure", "preferences-system"], px(16., s) as u32, c.texte) {
        Some(i) => img.draw_pixmap(px(316., s) as i32, px(29., s) as i32, i.as_ref(), &PixmapPaint::default(), Transform::identity(), None),
        None => { ecrire(t, img, s, "···", 14., 700., 324., 41., c.texte, true, 30.); }
    }
    // La sortie courante : nom, curseur, pourcentage
    ecrire(t, img, s, texte3("Output device", "Périphérique de sortie", "出力デバイス"), 12.5, 600., 30., 130., discret, false, 300.);
    dessin::plaque(img, px(20., s), px(137., s), px(320., s), px(85., s), 16. * s, c.texte, fiche);
    let nom = e.sorties.iter().find(|x| x.nom == e.sortie_defaut).map(|x| x.description.clone()).filter(|d| !d.is_empty()).unwrap_or_else(|| if e.sorties.is_empty() { texte3("No sound output", "Aucune sortie sonore", "出力デバイスがありません").into() } else { texte3("Output", "Sortie", "出力").into() });
    ecrire(t, img, s, &nom, 14., 650., 32., 166., c.texte, false, 296.);
    let [x, y, l, h] = PISTE;
    dessin::plaque(img, px(x, s), px(y, s), px(l, s), px(h, s), 12. * s, c.texte, 0.12);
    let kx = x + 10. + (l - 20.) * pct as f32 / 100.;
    let rempli = (kx + 10. - x).max(h);
    if muet { dessin::plaque(img, px(x, s), px(y, s), px(rempli, s), px(h, s), 12. * s, c.texte, 0.28) } else { dessin::plaque(img, px(x, s), px(y, s), px(rempli, s), px(h, s), 12. * s, c.accent, 1.) }
    dessin::plaque(img, px(kx - 10., s), px(y + 2., s), px(20., s), px(20., s), 10. * s, [255, 255, 255], 1.);
    let teinte = if muet && c.clair { c.texte } else { [255, 255, 255] };
    if let Some(i) = icone(cache, theme, &[zone::icone_son((pct, muet))], px(14., s) as u32, teinte) { img.draw_pixmap(px(x + 8., s) as i32, px(y + 5., s) as i32, i.as_ref(), &PixmapPaint::default(), Transform::identity(), None) }
    ecrire(t, img, s, &format!("{pct} %"), 13., 600., 328., 200., discret, true, 60.);
    // Sourdine
    let r = pg.rangee;
    if survol == Some(Cible::Sourdine) { dessin::plaque(img, px(r[0], s), px(r[1], s), px(r[2], s), px(r[3], s), 12. * s, c.texte, 0.08) }
    ecrire(t, img, s, texte3("Mute", "Couper le son", "ミュート"), 14., 600., 32., r[1] + 27., c.texte, false, 240.);
    let (ix, iy) = (288., r[1] + 9.);
    dessin::plaque(img, px(ix, s), px(iy, s), px(42., s), px(26., s), 13. * s, if muet { c.accent } else { c.texte }, if muet { 1. } else { 0.18 });
    dessin::plaque(img, px(if muet { ix + 19. } else { ix + 3. }, s), px(iy + 3., s), px(20., s), px(20., s), 10. * s, [255, 255, 255], 1.);
    // Les autres sorties
    if let Some(c2) = pg.carte2 {
        ecrire(t, img, s, texte3("Other outputs", "Autres sorties", "他の出力"), 12.5, 600., 30., 304., discret, false, 300.);
        dessin::plaque(img, px(c2[0], s), px(c2[1], s), px(c2[2], s), px(c2[3], s), 16. * s, c.texte, fiche);
        for (k, i) in pg.autres.iter().enumerate() {
            let y = c2[1] + 5. + 40. * k as f32;
            if survol == Some(Cible::Sortie(*i)) { dessin::plaque(img, px(28., s), px(y, s), px(304., s), px(40., s), 12. * s, c.texte, 0.10) }
            let d = &e.sorties[*i];
            ecrire(t, img, s, if d.description.is_empty() { &d.nom } else { &d.description }, 14., 600., 40., y + 25., c.texte, false, 280.);
        }
    }
}

impl App {
    pub fn panneau_ouvert(&self) -> bool { self.popup.as_ref().is_some_and(|p| p.genre == Genre::Panneau) }
    pub fn ouvrir_panneau_son(&mut self, serial: u32) {
        self.fermer_popup();
        let bord = self.barre.taille.0 as i32 - 14; // 14 px du bord de l'écran, 12 px sous la barre
        self.poser_popup(0, Genre::Panneau, vec![], "son".into(), (bord, 46), serial);
    }
    pub fn dessiner_panneau(&mut self) {
        let (s, qh, g, c, ombres) = (self.echelle, self.qh.clone(), self.g.clone(), self.couleurs, self.ombres.clone());
        let partage = self.zone.etat.clone();
        let e = partage.lock().unwrap_or_else(|x| x.into_inner());
        let Some(p) = self.popup.as_mut() else { return };
        if !p.pret { return }
        let (l, h) = ((p.taille.0 as f32 * s).round() as u32, (p.taille.1 as f32 * s).round() as u32);
        p.tampons.retain(|t| t.taille == (l, h) || { t.wl.destroy(); false });
        let mut t = match p.tampons.iter().position(|t| t.libre.load(Relaxed)) { Some(i) => p.tampons.swap_remove(i), None => tampon(&g, &qh, l, h) };
        let mut image = PixmapMut::from_bytes(&mut t.memoire, l, h).unwrap();
        image.fill(Color::TRANSPARENT);
        dessin::cadre_arrondi(&mut image, l as f32, h as f32, s, &c, RAYON);
        let pg = page(&e);
        let survol = p.survol.and_then(|i| pg.regions.get(i)).map(|r| r.0);
        tracer(&mut image, s, &c, &mut self.texte, &mut self.cache, &self.theme, &e, &pg, p.glisse, survol);
        t.libre.store(false, Relaxed);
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
    fn region_panneau(&self) -> Option<usize> {
        let (x, y) = (self.x, self.y);
        let e = self.zone.etat.lock().unwrap_or_else(|x| x.into_inner());
        page(&e).regions.iter().position(|(_, r)| x >= r[0] && x < r[0] + r[2] && y >= r[1] && y < r[1] + r[3])
    }
    fn cible_panneau(&self, i: usize) -> Option<Cible> { page(&self.zone.etat.lock().unwrap_or_else(|x| x.into_inner())).regions.get(i).map(|r| r.0) }
    fn volume_sous_la_souris(&self) -> u32 { (((self.x - PISTE[0] - 10.) / (PISTE[2] - 20.)) * 100.).round().clamp(0., 100.) as u32 }
    pub fn panneau_survol(&mut self) {
        let k = self.region_panneau();
        let pct = self.volume_sous_la_souris();
        let Some(p) = self.popup.as_mut() else { return };
        let mut change = k != p.survol;
        p.survol = k;
        if p.glissant && p.glisse != Some(pct) { p.glisse = Some(pct); change = true; self.zone.son(CmdSon::Volume(pct)) }
        if change { self.dessiner_panneau() }
    }
    pub fn panneau_appui(&mut self) {
        let Some(cible) = self.region_panneau().and_then(|i| self.cible_panneau(i)) else { return };
        match cible {
            Cible::Piste => {
                let pct = self.volume_sous_la_souris();
                if let Some(p) = self.popup.as_mut() { p.glissant = true; p.glisse = Some(pct) }
                self.zone.son(CmdSon::Volume(pct));
                self.dessiner_panneau();
            }
            Cible::Sourdine => self.zone.son(CmdSon::Muet),
            Cible::Sortie(i) => { let nom = self.zone.etat.lock().unwrap_or_else(|x| x.into_inner()).sorties.get(i).map(|s| s.nom.clone()); if let Some(n) = nom { self.zone.son(CmdSon::Sortie(n)) } }
            Cible::Reglage => { self.fermer_popup(); self.lancer(vec!["kcmshell6".into(), "kcm_pulseaudio".into()]) }
        }
    }
    pub fn panneau_relache(&mut self) { if let Some(p) = self.popup.as_mut() { p.glissant = false } }
    pub fn panneau_molette(&mut self, valeur: f64) { self.zone.volume(if valeur < 0. { 5 } else { -5 }) }
}

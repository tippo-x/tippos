//! Dessin direct dans la mémoire partagée avec KWin. Le tampon est en BGRA : toutes les couleurs sont échangées à l'entrée, jamais recopiées ensuite.
use crate::applis::{Couleurs, donnees};
use memmap2::Mmap;
use resvg::{tiny_skia::*, usvg};
use std::{fs::File, path::PathBuf, process::Command};
use swash::{FontRef, scale::{Render, ScaleContext, Source}, shape::ShapeContext, text::{Codepoint, Script}, zeno::{Format, Vector}};

pub fn teinte(c: [u8; 3], a: f32) -> Color { Color::from_rgba8(c[2], c[1], c[0], (a * 255.).round() as u8) }
fn peinture<'a>(c: [u8; 3], a: f32) -> Paint<'a> { let mut p = Paint { anti_alias: true, ..Default::default() }; p.set_color(teinte(c, a)); p }

pub fn rectangle(p: &mut PixmapMut, x: f32, y: f32, l: f32, h: f32, c: [u8; 3], a: f32) {
    if let Some(r) = Rect::from_xywh(x, y, l, h) { p.fill_rect(r, &peinture(c, a), Transform::identity(), None) }
}
fn arrondi(b: &mut PathBuilder, x: f32, y: f32, l: f32, h: f32, r: f32) {
    let k = r * (1. - 0.552_285);
    b.move_to(x + r, y); b.line_to(x + l - r, y); b.cubic_to(x + l - k, y, x + l, y + k, x + l, y + r);
    b.line_to(x + l, y + h - r); b.cubic_to(x + l, y + h - k, x + l - k, y + h, x + l - r, y + h);
    b.line_to(x + r, y + h); b.cubic_to(x + k, y + h, x, y + h - k, x, y + h - r);
    b.line_to(x, y + r); b.cubic_to(x, y + k, x + k, y, x + r, y); b.close();
}
#[allow(clippy::too_many_arguments)]
pub fn plaque(p: &mut PixmapMut, x: f32, y: f32, l: f32, h: f32, r: f32, c: [u8; 3], a: f32) {
    let mut b = PathBuilder::new(); arrondi(&mut b, x, y, l, h, r);
    if let Some(t) = b.finish() { p.fill_path(&t, &peinture(c, a), FillRule::Winding, Transform::identity(), None) }
}
fn degrade<'a>(a: Point, b: Point, arrets: &[(f32, f32)], blanc: f32) -> Paint<'a> {
    let s = arrets.iter().map(|(o, v)| GradientStop::new(*o, Color::from_rgba(blanc, blanc, blanc, *v).unwrap())).collect();
    Paint { shader: LinearGradient::new(a, b, s, SpreadMode::Pad, Transform::identity()).unwrap(), anti_alias: true, ..Default::default() }
}
/// Les mêmes valeurs que desktoptheme/tippos*/translucent/widgets/panel-background.svg
pub struct Verre { pub barre: ([u8; 3], f32), fond: f32, liseres: [f32; 3], ombre: f32 }
// La barre de KDE est un peu plus dense que son SVG : teinte calculée sur les captures
pub fn verre(c: &Couleurs) -> Verre {
    if c.clair { Verre { barre: (c.fond, 0.756), fond: 0.48, liseres: [0.95, 0.775, 0.6], ombre: 0.11 } } else { Verre { barre: ([16, 16, 46], 0.373), fond: 0.30, liseres: [0.36, 0.23, 0.1], ombre: 0.34 } }
}
/// Fond du Dock : teinte sur le flou de KWin, liseré plus lumineux en haut.
pub fn cadre(p: &mut PixmapMut, l: f32, h: f32, s: f32, c: &Couleurs) { cadre_arrondi(p, l, h, s, c, 22.) }
pub fn cadre_arrondi(p: &mut PixmapMut, l: f32, h: f32, s: f32, c: &Couleurs, rayon: f32) {
    let (v, r) = (verre(c), rayon * s);
    plaque(p, 0., 0., l, h, r, c.fond, v.fond);
    let e = s.round().max(1.);
    let mut b = PathBuilder::new(); arrondi(&mut b, 0., 0., l, h, r); arrondi(&mut b, e, e, l - 2. * e, h - 2. * e, r - e);
    let d = degrade(Point::from_xy(0., 0.), Point::from_xy(0., h), &[(0., v.liseres[0]), (r / h, v.liseres[1]), (1. - r / h, v.liseres[1]), (1., v.liseres[2])], 1.);
    if let Some(t) = b.finish() { p.fill_path(&t, &d, FillRule::EvenOdd, Transform::identity(), None) }
}

// ─── Ombres (protocole org_kde_kwin_shadow, dessinées par KWin autour de la fenêtre) ───
const CHUTE: [(f32, f32); 7] = [(0., 1.), (0.12, 0.74), (0.28, 0.46), (0.46, 0.25), (0.66, 0.1), (0.84, 0.03), (1., 0.)];
pub const MARGES: [u32; 4] = [24, 30, 36, 30]; // haut, droite, bas, gauche
/// Les huit morceaux, dans l'ordre du protocole : gauche, haut gauche, haut, haut droite, droite, bas droite, bas, bas gauche.
pub fn ombres(c: &Couleurs) -> [Pixmap; 8] {
    let o = verre(c).ombre;
    let bande = |l: u32, h: u32, a: Point, b: Point, force: f32| {
        let mut p = Pixmap::new(l, h).unwrap();
        let d = degrade(a, b, &CHUTE.map(|(x, v)| (x, v * o * force)), 0.);
        p.fill_rect(Rect::from_xywh(0., 0., l as f32, h as f32).unwrap(), &d, Transform::identity(), None); p
    };
    let pt = Point::from_xy;
    // Un coin fait 52 px de large : 22 de rayon et 30 d'ombre ; son centre est le centre de l'arrondi
    let coin = |h: u32, cx: f32, cy: f32, portee: f32, force: f32| {
        let mut p = Pixmap::new(52, h).unwrap();
        for y in 0..h { for x in 0..52 {
            let (dx, dy) = (x as f32 + 0.5 - cx, y as f32 + 0.5 - cy);
            let dehors = (dx.hypot(dy) - 22. + 0.5).clamp(0., 1.);
            let d = ((dx.hypot(dy / portee) - 22.) / 30.).clamp(0., 1.);
            let i = CHUTE.iter().rposition(|(x, _)| *x <= d).unwrap().min(5);
            let ((a, va), (b, vb)) = (CHUTE[i], CHUTE[i + 1]);
            p.pixels_mut()[(y * 52 + x) as usize] = PremultipliedColorU8::from_rgba(0, 0, 0, ((va + (vb - va) * (d - a) / (b - a)) * o * force * dehors * 255.).round() as u8).unwrap();
        } }
        p
    };
    [bande(30, 24, pt(30., 0.), pt(0., 0.), 0.85), coin(46, 52., 46., 0.8846, 0.7), bande(24, 24, pt(0., 24.), pt(0., 0.), 0.7), coin(46, 0., 46., 0.8846, 0.7),
     bande(30, 24, pt(0., 0.), pt(30., 0.), 0.85), coin(58, 0., 0., 1.1154, 1.), bande(24, 36, pt(0., 0.), pt(0., 36.), 1.), coin(58, 52., 0., 1.1154, 1.)]
}

// ─── Icônes ───
fn fichier(theme: &str, nom: &str) -> Option<PathBuf> {
    if nom.starts_with('/') { return Some(nom.into()) }
    const DOSSIERS: [&str; 18] = ["status/scalable", "actions/scalable", "status/22", "status/16", "symbolic/status", "symbolic/apps", "apps/scalable", "scalable/apps", "apps/64", "apps/48", "512x512/apps", "256x256/apps", "128x128/apps", "96x96/apps", "64x64/apps", "48x48/apps", "32x32/apps", "places/scalable"];
    let d = donnees();
    for t in [theme, "TippOS", "Colloid-Dark", "Colloid", "breeze", "hicolor"] { for s in DOSSIERS { for p in &d { for e in ["svg", "svgz", "png"] {
        let f = p.join(format!("icons/{t}/{s}/{nom}.{e}")); if f.exists() { return Some(f) }
    } } } }
    d.iter().flat_map(|p| ["svg", "png"].map(|e| p.join(format!("pixmaps/{nom}.{e}")))).find(|f| f.exists())
}
/// Icône d'une appli de la zone d'icônes : dans le dossier qu'elle indique, sinon dans le thème. Une icône « symbolique » prend la couleur du texte.
pub fn icone_zone(theme: &str, nom: &str, dossier: &str, teinte: [u8; 3]) -> Option<Modele> {
    let local = (!dossier.is_empty()).then(|| ["svg", "png"].map(|e| PathBuf::from(dossier).join(format!("{nom}.{e}")))).and_then(|f| f.into_iter().find(|f| f.exists()));
    let f = local.or_else(|| fichier(theme, &format!("{nom}-symbolic"))).or_else(|| fichier(theme, nom))?;
    if f.extension().is_some_and(|e| e == "png") { return Some(Modele::Image(Pixmap::load_png(&f).ok()?)) }
    let mut t = std::fs::read_to_string(&f).ok()?;
    if let Some(i) = t.find(".ColorScheme-Text{color:#") { // la couleur du thème est écrite dans le fichier : on met celle du texte
        let a = i + ".ColorScheme-Text{color:".len();
        if t.is_char_boundary(a + 7) { t.replace_range(a..a + 7, &format!("#{:02x}{:02x}{:02x}", teinte[0], teinte[1], teinte[2])) }
    }
    let o = usvg::Options { resources_dir: f.parent().map(Into::into), ..Default::default() };
    usvg::Tree::from_data(t.as_bytes(), &o, &usvg::Resolvers::default()).ok().map(Modele::Trait)
}
/// Image envoyée par l'appli (ARGB 32 bits, octets dans l'ordre du réseau), redimensionnée dans un carré de `n` pixels, dans l'ordre des octets du tampon (BGRA).
pub fn pixmap_zone(l: i32, h: i32, octets: &[u8], n: u32) -> Option<Pixmap> {
    let mut source = Pixmap::new(l as u32, h as u32)?;
    for (d, s) in source.data_mut().chunks_exact_mut(4).zip(octets.chunks_exact(4)) {
        let a = s[0] as u32;
        let m = |c: u8| ((c as u32 * a + 127) / 255) as u8; // les couleurs du tampon sont pré-multipliées
        d.copy_from_slice(&[m(s[3]), m(s[2]), m(s[1]), s[0]]);
    }
    let mut p = Pixmap::new(n.max(1), n.max(1))?;
    let e = n as f32 / l.max(h) as f32;
    p.draw_pixmap(0, 0, source.as_ref(), &PixmapPaint { quality: FilterQuality::Bicubic, ..Default::default() }, Transform::from_row(e, 0., 0., e, (n as f32 - l as f32 * e) / 2., (n as f32 - h as f32 * e) / 2.), None);
    Some(p)
}
#[allow(clippy::large_enum_variant)]
pub enum Modele { Trait(usvg::Tree), Image(Pixmap) }
pub fn icone(theme: &str, nom: &str) -> Option<Modele> {
    let f = fichier(theme, nom).or_else(|| fichier(theme, "application-x-executable"))?;
    if f.extension().is_some_and(|e| e == "png") { return Some(Modele::Image(Pixmap::load_png(&f).ok()?)) }
    let o = usvg::Options { resources_dir: f.parent().map(Into::into), ..Default::default() };
    usvg::Tree::from_data(&std::fs::read(&f).ok()?, &o, &usvg::Resolvers::default()).ok().map(Modele::Trait)
}
/// Image de `l` × `h` avec l'icône de côté `t` placée au centre (cx, cy), au centième de pixel.
pub fn tracer_icone(m: &Modele, l: u32, h: u32, cx: f32, cy: f32, t: f32) -> Pixmap {
    let mut p = Pixmap::new(l.max(1), h.max(1)).unwrap();
    let placer = |a: f32, b: f32| { let e = t / a.max(b); Transform::from_row(e, 0., 0., e, cx - a * e / 2., cy - b * e / 2.) };
    match m {
        Modele::Trait(a) => resvg::render(a, placer(a.size().width(), a.size().height()), &mut p.as_mut()),
        Modele::Image(i) => p.draw_pixmap(0, 0, i.as_ref(), &PixmapPaint { quality: FilterQuality::Bicubic, ..Default::default() }, placer(i.width() as f32, i.height() as f32), None),
    }
    for c in p.data_mut().chunks_exact_mut(4) { c.swap(0, 2) }
    p
}

// ─── Texte ───
struct Police { octets: Mmap, rang: usize }
impl Police {
    fn ouvrir(chemin: &str, rang: usize) -> Option<Self> {
        let octets = unsafe { Mmap::map(&File::open(chemin).ok()?) }.ok()?;
        FontRef::from_index(&octets, rang)?;
        Some(Self { octets, rang })
    }
    /// Demande à fontconfig la police qui connaît ce caractère : un petit programme lancé une fois, rien ne reste en mémoire.
    fn pour(famille: &str, c: Option<char>) -> Option<Self> {
        let m = c.map_or(String::new(), |c| format!(":charset={:x}", c as u32));
        let r = Command::new("fc-match").args(["-f", "%{file}\n%{index}", &format!("{famille}:weight=180{m}")]).output().ok()?;
        let t = String::from_utf8(r.stdout).ok()?;
        let (f, i) = t.split_once('\n')?;
        Self::ouvrir(f, i.trim().parse::<usize>().ok()? & 0xffff)
    }
    fn vue(&self) -> FontRef<'_> { FontRef::from_index(&self.octets, self.rang).unwrap() }
}
pub struct Texte { polices: Vec<Police>, famille: String }
struct Lettre { police: usize, id: u16, x: f32, y: f32 }
pub struct Ligne { lettres: Vec<Lettre>, pub largeur: f32, taille: f32, graisse: f32 }
impl Texte {
    pub fn new() -> Self {
        let famille = "Google Sans Flex".to_owned();
        Self { polices: Police::pour(&famille, None).into_iter().collect(), famille }
    }
    fn police(&mut self, c: char) -> Option<usize> {
        if let Some(i) = self.polices.iter().position(|p| p.vue().charmap().map(c) != 0) { return Some(i) }
        if c.is_whitespace() || c.is_control() { return None }
        let p = Police::pour(&self.famille, Some(c))?;
        (p.vue().charmap().map(c) != 0).then(|| { self.polices.push(p); self.polices.len() - 1 })
    }
    pub fn mettre_en_ligne(&mut self, texte: &str, taille: f32, graisse: f32, colonnes: bool) -> Ligne {
        let mut morceaux: Vec<(Option<usize>, Script, String)> = Vec::new();
        for c in texte.chars() {
            let (p, e) = (self.police(c), c.script());
            let neutre = matches!(e, Script::Common | Script::Inherited | Script::Unknown);
            match morceaux.last_mut() {
                Some((q, s, t)) if *q == p && (neutre || *s == e || matches!(s, Script::Common)) => { if !neutre { *s = e } t.push(c) }
                _ => morceaux.push((p, if neutre { Script::Common } else { e }, c.to_string())),
            }
        }
        let (mut l, mut x) = (Vec::new(), 0.);
        let mut formes = ShapeContext::with_max_entries(2);
        for (p, e, t) in morceaux {
            let Some(p) = p else { x += taille * 0.5 * t.chars().count() as f32; continue };
            let script = if matches!(e, Script::Common) { Script::Latin } else { e };
            let mut s = formes.builder(self.polices[p].vue()).script(script).size(taille).variations([("wght", graisse)]).features(if colonnes { &[("tnum", 1u16)][..] } else { &[] }).build();
            s.add_str(&t);
            s.shape_with(|g| for g in g.glyphs { l.push(Lettre { police: p, id: g.id, x: x + g.x, y: g.y }); x += g.advance });
        }
        Ligne { lettres: l, largeur: x, taille, graisse }
    }
    /// « ven. 18 déc.  03:06 » comme l'horloge de KDE : les chiffres de même largeur seulement dans l'heure, pas dans la date (sinon elle est 9 px plus large).
    pub fn date_heure(&mut self, jour: &str, heure: &str, taille: f32, graisse: f32) -> Ligne {
        let mut a = self.mettre_en_ligne(&format!("{jour}\u{2002}"), taille, graisse, false);
        a.largeur += taille / 14.; // KDE laisse 1 px de plus entre la date et l'heure (mesuré sur les captures)
        let b = self.mettre_en_ligne(heure, taille, graisse, true);
        let x = a.largeur;
        a.lettres.extend(b.lettres.into_iter().map(|l| Lettre { x: l.x + x, ..l }));
        a.largeur += b.largeur;
        a
    }
    /// Coupe avec « … » au-delà de `max`.
    pub fn ligne_bornee(&mut self, texte: &str, taille: f32, graisse: f32, max: f32) -> Ligne {
        let mut l = self.mettre_en_ligne(texte, taille, graisse, false);
        let mut t = texte.to_owned();
        while l.largeur > max && t.pop().is_some() { l = self.mettre_en_ligne(&format!("{}…", t.trim_end()), taille, graisse, false) }
        l
    }
    /// Lettres posées au quart de pixel près, sans ajustement à la grille, comme Qt avec « hintnone ».
    pub fn ecrire(&self, p: &mut PixmapMut, l: &Ligne, x: f32, base: i32, c: [u8; 3]) {
        let (largeur, hauteur) = (p.width() as i32, p.height() as i32);
        let mut echelle = ScaleContext::with_max_entries(2);
        for g in &l.lettres {
            let mut s = echelle.builder(self.polices[g.police].vue()).size(l.taille).hint(false).variations([("wght", l.graisse)]).build();
            let gx = ((x + g.x) * 4.).round() / 4.;
            let Some(i) = Render::new(&[Source::Outline]).format(Format::Alpha).offset(Vector::new(gx.fract(), 0.)).render(&mut s, g.id) else { continue };
            let (ox, oy, w) = (gx as i32 + i.placement.left, base - g.y.round() as i32 - i.placement.top, i.placement.width as i32);
            for (n, a) in i.data.iter().enumerate().filter(|(_, a)| **a > 0) {
                let (px, py) = (ox + n as i32 % w, oy + n as i32 / w);
                if px < 0 || py < 0 || px >= largeur || py >= hauteur { continue }
                let d = &mut p.data_mut()[((py * largeur + px) * 4) as usize..][..4];
                let a = *a as u32;
                for (d, s) in d.iter_mut().zip([c[2], c[1], c[0], 255]) { *d = ((s as u32 * a + *d as u32 * (255 - a) + 127) / 255) as u8 }
            }
        }
    }
}

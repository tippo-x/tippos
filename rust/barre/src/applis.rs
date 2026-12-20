//! Ce que la barre lit du système : couleurs, applis (.desktop), épingles, date.
use std::{collections::HashMap, ffi::{CStr, CString}, fs, path::{Path, PathBuf}};

/// « fr », « ja », « en »… tiré de LC_ALL, LC_TIME ou LANG.
pub fn langue() -> String {
    ["LC_ALL", "LC_TIME", "LANG"].iter().filter_map(|v| std::env::var(v).ok()).find(|v| !v.is_empty()).unwrap_or_default()
        .split(['.', '@']).next().unwrap_or("").to_owned()
}
fn maison() -> PathBuf { PathBuf::from(std::env::var("HOME").unwrap_or_default()) }
fn config() -> PathBuf { std::env::var("XDG_CONFIG_HOME").map(PathBuf::from).unwrap_or_else(|_| maison().join(".config")) }
pub fn donnees() -> Vec<PathBuf> {
    let mut d = vec![std::env::var("XDG_DATA_HOME").map(PathBuf::from).unwrap_or_else(|_| maison().join(".local/share"))];
    d.push(maison().join(".local/share/flatpak/exports/share"));
    let s = std::env::var("XDG_DATA_DIRS").ok().filter(|s| !s.is_empty()).unwrap_or_else(|| "/usr/local/share:/usr/share".into());
    d.extend(s.split(':').map(PathBuf::from));
    d.push("/var/lib/flatpak/exports/share".into());
    let mut vus = Vec::new();
    for p in d { if !vus.contains(&p) { vus.push(p) } }
    vus
}

/// Première valeur d'une clé dans un groupe d'un fichier .ini / .desktop.
fn lire(texte: &str, groupe: &str, cle: &str) -> Option<String> {
    let mut dedans = false;
    for l in texte.lines() {
        if let Some(g) = l.strip_prefix('[') { dedans = g.strip_suffix(']') == Some(groupe); continue }
        if dedans && let Some((k, v)) = l.split_once('=') && k.trim() == cle { return Some(v.trim().to_owned()) }
    }
    None
}

#[derive(Clone, Copy)]
pub struct Couleurs { pub fond: [u8; 3], pub texte: [u8; 3], pub accent: [u8; 3], pub clair: bool }
fn kde(groupe: &str, cle: &str) -> Option<String> {
    [config().join("kdeglobals"), "/etc/xdg/kdeglobals".into()].iter().find_map(|f| lire(&fs::read_to_string(f).ok()?, groupe, cle))
}
pub fn couleurs() -> Couleurs {
    let c = |cle: &str, defaut: [u8; 3]| kde("Colors:Window", cle).and_then(|v| {
        let n: Vec<u8> = v.split(',').filter_map(|x| x.trim().parse().ok()).collect();
        (n.len() >= 3).then(|| [n[0], n[1], n[2]])
    }).unwrap_or(defaut);
    let fond = c("BackgroundNormal", [28, 28, 48]);
    Couleurs { fond, texte: c("ForegroundNormal", [250, 250, 255]), accent: c("DecorationFocus", [92, 125, 255]), clair: fond[0] as u32 + fond[1] as u32 + fond[2] as u32 > 384 }
}
pub fn theme_icones() -> String { kde("Icons", "Theme").unwrap_or_else(|| "TippOS".into()) }

// ─── Applis ───
#[derive(Clone, Debug)]
pub struct Appli { pub id: String, pub nom: String, pub icone: String, pub commande: Vec<String>, classe: String }

impl Appli { pub fn simple(id: &str, nom: &str, icone: &str) -> Self { Self { id: id.into(), nom: nom.into(), icone: icone.into(), commande: vec![], classe: String::new() } } }
fn decouper(exec: &str) -> Vec<String> {
    let (mut mots, mut mot, mut cite, mut echappe, mut ouvert) = (Vec::new(), String::new(), false, false, false);
    for c in exec.chars() {
        match c {
            _ if echappe => { mot.push(c); echappe = false }
            '\\' => echappe = true,
            '"' => { cite = !cite; ouvert = true }
            ' ' if !cite => { if ouvert || !mot.is_empty() { mots.push(std::mem::take(&mut mot)) } ouvert = false }
            _ => mot.push(c),
        }
    }
    if ouvert || !mot.is_empty() { mots.push(mot) }
    mots.retain(|m| !(m.len() == 2 && m.starts_with('%')) && m != "@@" && m != "@@u");
    mots
}
fn charger(f: &Path, id: &str) -> Option<Appli> {
    let t = fs::read_to_string(f).ok()?;
    let g = "Desktop Entry";
    let l = langue();
    let nom = lire(&t, g, &format!("Name[{l}]")).or_else(|| lire(&t, g, &format!("Name[{}]", l.split('_').next()?))).or_else(|| lire(&t, g, "Name"))?;
    Some(Appli { id: id.into(), nom, icone: lire(&t, g, "Icon").unwrap_or_default(), commande: decouper(&lire(&t, g, "Exec").unwrap_or_default()), classe: lire(&t, g, "StartupWMClass").unwrap_or_default() })
}
#[derive(Default)]
pub struct Applis { connues: HashMap<String, Option<Appli>> }
impl Applis {
    /// Trouve une appli par le nom de son fichier, sinon par la classe de ses fenêtres. Le résultat est gardé.
    pub fn trouver(&mut self, id: &str) -> Option<Appli> {
        if id.is_empty() { return None }
        let id = id.trim_end_matches(".desktop");
        if let Some(a) = self.connues.get(id) { return a.clone() }
        let a = Self::chercher(id);
        self.connues.insert(id.into(), a.clone());
        a
    }
    /// Appli d'une fenêtre. Une appli Flatpak qui porte un autre nom (Chrome) se reconnaît à son groupe de processus.
    pub fn de_fenetre(&mut self, id: &str, pid: u32) -> Option<Appli> {
        if let Some(a) = self.trouver(id) { return Some(a) }
        let g = fs::read_to_string(format!("/proc/{pid}/cgroup")).ok()?;
        let a = self.trouver(g.trim().rsplit('/').next()?.strip_prefix("app-flatpak-")?.rsplit_once('-')?.0)?;
        self.connues.insert(id.into(), Some(a.clone()));
        Some(a)
    }
    fn chercher(id: &str) -> Option<Appli> {
        let d = donnees();
        if let Some(a) = d.iter().find_map(|p| charger(&p.join(format!("applications/{id}.desktop")), id)) { return Some(a) }
        let mut proche = None;
        for f in d.iter().filter_map(|p| fs::read_dir(p.join("applications")).ok()).flatten().flatten().map(|e| e.path()) {
            let Some(n) = f.file_name().and_then(|n| n.to_str()).and_then(|n| n.strip_suffix(".desktop")) else { continue };
            if n.eq_ignore_ascii_case(id) { return charger(&f, n) }
            if proche.is_none() && let Some(a) = charger(&f, n) && a.classe.eq_ignore_ascii_case(id) { proche = Some(a) }
        }
        proche
    }
    /// Applis épinglées : celles du Dock de KDE si elles sont déjà choisies, sinon celles de barre-dock.js.
    pub fn epinglees(&mut self) -> Vec<Appli> {
        let choisies = fs::read_to_string(config().join("plasma-org.kde.plasma.desktop-appletsrc")).ok()
            .and_then(|t| t.lines().find_map(|l| l.strip_prefix("launchers=").map(str::to_owned)))
            .unwrap_or_else(|| "preferred://filemanager,preferred://browser,applications:steam.desktop,applications:io.github.kolunmi.Bazaar.desktop,applications:systemsettings.desktop".into());
        choisies.split(',').filter_map(|l| match l {
            "preferred://browser" => par_defaut("x-scheme-handler/https"),
            "preferred://filemanager" => par_defaut("inode/directory"),
            _ => l.strip_prefix("applications:").map(str::to_owned),
        }).filter_map(|i| self.trouver(&i)).collect()
    }
}
fn par_defaut(genre: &str) -> Option<String> {
    let mut f = vec![config().join("kde-mimeapps.list"), config().join("mimeapps.list"), "/etc/xdg/kde-mimeapps.list".into(), "/etc/xdg/mimeapps.list".into()];
    for d in donnees() { f.extend([d.join("applications/kde-mimeapps.list"), d.join("applications/mimeapps.list")]) }
    f.iter().filter_map(|f| lire(&fs::read_to_string(f).ok()?, "Default Applications", genre)).find_map(|v| {
        v.split(';').find(|i| !i.is_empty() && donnees().iter().any(|d| d.join("applications").join(i).exists())).map(str::to_owned)
    })
}

// ─── Date ───
/// Choisit la langue des dates ; à appeler une fois, au départ.
pub fn preparer_dates() { unsafe { libc::setlocale(libc::LC_TIME, c"".as_ptr()) }; }
/// « jeu. 17 déc.  15:21 », « Thu Dec 17  3:21 PM », « 12月17日(木)  15:26 »
pub fn date() -> String {
    unsafe extern "C" { fn tzset(); }
    let mut t: libc::tm = unsafe { std::mem::zeroed() };
    unsafe { tzset(); let s = libc::time(std::ptr::null_mut()); libc::localtime_r(&s, &mut t); }
    let ecrire = |f: &str| {
        let (f, mut b) = (CString::new(f).unwrap(), [0 as libc::c_char; 128]);
        unsafe { libc::strftime(b.as_mut_ptr(), b.len(), f.as_ptr(), &t); CStr::from_ptr(b.as_ptr()).to_string_lossy().into_owned() }
    };
    let info = |i| unsafe { CStr::from_ptr(libc::nl_langinfo(i)).to_string_lossy().into_owned() };
    let l = langue();
    let jour = match l.get(..2).unwrap_or("") {
        "ja" => "%-m月%-d日(%a)".into(), "ko" => "%-m월 %-d일(%a)".into(), "zh" => "%-m月%-d日 %a".into(),
        _ => { let f = info(libc::D_FMT); if f.contains("%D") || f.find("%m") < f.find("%d") { "%a %b %-d".to_owned() } else { "%a %-d %b".into() } }
    };
    let mut jour = ecrire(&jour);
    if l.starts_with("fr") && t.tm_mday == 1 { jour = jour.replacen(" 1 ", " 1er ", 1) }
    let h = info(libc::T_FMT);
    let heure = ecrire(if h.contains("%r") || h.contains("%I") || h.contains("%p") { "%-I:%M\u{a0}%p" } else { "%H:%M" });
    format!("{jour}\u{2002}{heure}")
}

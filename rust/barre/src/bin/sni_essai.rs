//! Outil d'essai : trois fausses applis dans la zone d'icônes (StatusNotifierItem), une avec un menu dbusmenu.
//! Elles se réinscrivent toutes seules quand l'observateur redémarre (plasmashell relancé par le banc).
use std::{collections::HashMap, thread, time::Duration};
#[path = "../exec.rs"]
mod exec;
use exec::bloquer;
use zbus::{Connection, interface, zvariant::{ObjectPath, OwnedValue, StructureBuilder, Value}};

type Image = (i32, i32, Vec<u8>);
struct Appli { id: &'static str, statut: &'static str, nom: &'static str, image: Option<Image>, menu: bool }

/// Disque plein de 32 px, octets ARGB dans l'ordre du réseau.
fn disque(r: u8, v: u8, b: u8) -> Image {
    let mut o = Vec::new();
    for y in 0..32 { for x in 0..32 {
        let d = ((x as f32 - 15.5).powi(2) + (y as f32 - 15.5).powi(2)).sqrt();
        let a = (15.5 - d + 0.5).clamp(0., 1.);
        o.extend([(a * 255.) as u8, r, v, b]);
    } }
    (32, 32, o)
}
#[interface(name = "org.kde.StatusNotifierItem")]
impl Appli {
    #[zbus(property)] fn category(&self) -> String { "ApplicationStatus".into() }
    #[zbus(property)] fn id(&self) -> String { self.id.into() }
    #[zbus(property)] fn title(&self) -> String { format!("Essai {}", self.id) }
    #[zbus(property)] fn status(&self) -> String { self.statut.into() }
    #[zbus(property)] fn icon_name(&self) -> String { self.nom.into() }
    #[zbus(property)] fn icon_pixmap(&self) -> Vec<Image> { self.image.clone().into_iter().collect() }
    #[zbus(property)] fn overlay_icon_name(&self) -> String { String::new() }
    #[zbus(property)] fn attention_icon_name(&self) -> String { String::new() }
    #[zbus(property)] fn attention_icon_pixmap(&self) -> Vec<Image> { vec![] }
    #[zbus(property)] fn tool_tip(&self) -> (String, Vec<Image>, String, String) { (String::new(), vec![], format!("Essai {}", self.id), "Infobulle de l'appli d'essai".into()) }
    #[zbus(property)] fn item_is_menu(&self) -> bool { false }
    #[zbus(property)] fn menu(&self) -> ObjectPath<'static> { ObjectPath::try_from(if self.menu { "/MenuBar" } else { "/" }).unwrap() }
    fn activate(&self, x: i32, y: i32) { eprintln!("{} : Activate({x},{y})", self.id) }
    fn secondary_activate(&self, x: i32, y: i32) { eprintln!("{} : SecondaryActivate({x},{y})", self.id) }
    fn context_menu(&self, x: i32, y: i32) { eprintln!("{} : ContextMenu({x},{y})", self.id) }
    fn scroll(&self, delta: i32, orientation: String) { eprintln!("{} : Scroll({delta},{orientation})", self.id) }
}

struct Menu;
fn ov<'a>(v: impl Into<Value<'a>>) -> OwnedValue { OwnedValue::try_from(v.into()).unwrap() }
fn proprietes(id: i32) -> HashMap<String, OwnedValue> {
    let mut m = HashMap::new();
    match id {
        2 => { m.insert("type".to_owned(), ov("separator")); }
        4 => { m.insert("label".to_owned(), ov("Désactivé")); m.insert("enabled".to_owned(), ov(false)); }
        5 => { m.insert("label".to_owned(), ov("_Plus")); m.insert("children-display".to_owned(), ov("submenu")); }
        1 => { m.insert("label".to_owned(), ov("_Ouvrir l'essai")); }
        3 => { m.insert("label".to_owned(), ov("_Quitter")); }
        6 => { m.insert("label".to_owned(), ov("Sous-entrée A")); }
        _ => { m.insert("label".to_owned(), ov("Sous-entrée B")); }
    }
    m
}
#[interface(name = "com.canonical.dbusmenu")]
impl Menu {
    fn get_layout(&self, parent: i32, _profondeur: i32, _noms: Vec<String>) -> (u32, (i32, HashMap<String, OwnedValue>, Vec<OwnedValue>)) {
        let ids: Vec<i32> = if parent == 5 { vec![6, 7] } else { (1..=5).collect() };
        let enfants = ids.into_iter().map(|i| {
            let s = StructureBuilder::new().add_field(i).add_field(proprietes(i).into_iter().map(|(k, v)| (k, Value::from(v))).collect::<HashMap<String, Value>>()).add_field(Vec::<Value>::new()).build().unwrap();
            ov(Value::Structure(s))
        }).collect();
        (1, (parent, HashMap::new(), enfants))
    }
    fn get_group_properties(&self, ids: Vec<i32>, _noms: Vec<String>) -> Vec<(i32, HashMap<String, OwnedValue>)> { ids.into_iter().map(|i| (i, proprietes(i))).collect() }
    fn about_to_show(&self, _id: i32) -> bool { false }
    fn event(&self, id: i32, genre: String, _donnee: Value<'_>, _heure: u32) { eprintln!("menu : entrée {id} « {genre} »") }
    #[zbus(property)] fn version(&self) -> u32 { 3 }
    #[zbus(property)] fn status(&self) -> String { "normal".into() }
}

fn main() {
    let _contexte = exec::entrer();
    let c = bloquer(Connection::session()).expect("bus de session");
    let appli = [
        ("/SNI1", Appli { id: "essai-un", statut: "Active", nom: "", image: Some(disque(70, 130, 255)), menu: true }),
        ("/SNI2", Appli { id: "essai-deux", statut: "Active", nom: "audio-volume-high", image: None, menu: false }),
        ("/SNI3", Appli { id: "essai-trois", statut: "Passive", nom: "", image: Some(disque(60, 200, 120)), menu: false }),
    ];
    for (chemin, a) in appli { bloquer(c.object_server().at(chemin, a)).expect("objet"); }
    bloquer(c.object_server().at("/MenuBar", Menu)).expect("menu");
    loop {
        let m = bloquer(c.call_method(Some("org.kde.StatusNotifierWatcher"), "/StatusNotifierWatcher", Some("org.freedesktop.DBus.Properties"), "Get", &("org.kde.StatusNotifierWatcher", "RegisteredStatusNotifierItems")));
        let inscrits: Vec<String> = m.ok().and_then(|m| m.body().deserialize::<OwnedValue>().ok()).and_then(|v| Vec::<String>::try_from(v).ok()).unwrap_or_default();
        for chemin in ["/SNI1", "/SNI2", "/SNI3"] {
            if m_absent(&inscrits, chemin) {
                let r = bloquer(c.call_method(Some("org.kde.StatusNotifierWatcher"), "/StatusNotifierWatcher", Some("org.kde.StatusNotifierWatcher"), "RegisterStatusNotifierItem", &(chemin,)));
                if let Err(e) = r { eprintln!("inscription de {chemin} impossible : {e}") }
            }
        }
        thread::sleep(Duration::from_secs(2));
    }
}
fn m_absent(l: &[String], chemin: &str) -> bool { !l.iter().any(|s| s.ends_with(chemin)) }

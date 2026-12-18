//! La zone d'icônes : hôte StatusNotifierItem, menus dbusmenu, batterie (UPower), réseau (NetworkManager) et son (pactl).
//! Tout se passe dans deux fils qui dorment sur un message D-Bus ou une ligne de `pactl subscribe` ; le fil principal n'est réveillé que par un octet sur une paire de sockets.
use std::{collections::HashMap, io::{BufRead, BufReader, Write}, os::unix::net::UnixStream, process::{Command, Stdio}, sync::{Arc, Mutex, OnceLock, mpsc}, thread};
use crate::son::Pulse;
use zbus::{blocking::{Connection, MessageIterator}, message::Type as Genre, proxy::CacheProperties, zvariant::{OwnedObjectPath, OwnedValue, Value}};

const OBSERVATEUR: &str = "org.kde.StatusNotifierWatcher";
const BUS: &str = "org.freedesktop.DBus";

/// Journal bavard (TIPPOS_JOURNAL) : chaque signal D-Bus reçu est écrit, pour voir qui réveille le programme.
fn journal() -> bool { static J: OnceLock<bool> = OnceLock::new(); *J.get_or_init(|| std::env::var_os("TIPPOS_JOURNAL").is_some()) }

type Pixmap = (i32, i32, Vec<u8>); // largeur, hauteur, ARGB 32 bits dans l'ordre du réseau

#[zbus::proxy(interface = "org.kde.StatusNotifierItem", gen_async = false, blocking_name = "ProxyItem")]
trait Item {
    fn activate(&self, x: i32, y: i32) -> zbus::Result<()>;
    fn secondary_activate(&self, x: i32, y: i32) -> zbus::Result<()>;
    fn context_menu(&self, x: i32, y: i32) -> zbus::Result<()>;
    fn scroll(&self, delta: i32, orientation: &str) -> zbus::Result<()>;
    #[zbus(property)] fn id(&self) -> zbus::Result<String>;
    #[zbus(property)] fn title(&self) -> zbus::Result<String>;
    #[zbus(property)] fn status(&self) -> zbus::Result<String>;
    #[zbus(property)] fn icon_name(&self) -> zbus::Result<String>;
    #[zbus(property)] fn icon_pixmap(&self) -> zbus::Result<Vec<Pixmap>>;
    #[zbus(property)] fn attention_icon_name(&self) -> zbus::Result<String>;
    #[zbus(property)] fn attention_icon_pixmap(&self) -> zbus::Result<Vec<Pixmap>>;
    #[zbus(property)] fn icon_theme_path(&self) -> zbus::Result<String>;
    #[zbus(property)] fn item_is_menu(&self) -> zbus::Result<bool>;
    #[zbus(property)] fn menu(&self) -> zbus::Result<OwnedObjectPath>;
    #[zbus(property)] fn tool_tip(&self) -> zbus::Result<(String, Vec<Pixmap>, String, String)>;
}
#[zbus::proxy(interface = "org.kde.StatusNotifierWatcher", default_service = "org.kde.StatusNotifierWatcher", default_path = "/StatusNotifierWatcher", gen_async = false, blocking_name = "ProxyObservateur")]
trait Observateur {
    fn register_status_notifier_host(&self, service: &str) -> zbus::Result<()>;
    #[zbus(property)] fn registered_status_notifier_items(&self) -> zbus::Result<Vec<String>>;
}
#[zbus::proxy(interface = "com.canonical.dbusmenu", gen_async = false, blocking_name = "ProxyMenu")]
trait Menu {
    fn get_layout(&self, parent: i32, profondeur: i32, noms: &[&str]) -> zbus::Result<(u32, (i32, HashMap<String, OwnedValue>, Vec<OwnedValue>))>;
    fn get_group_properties(&self, ids: &[i32], noms: &[&str]) -> zbus::Result<Vec<(i32, HashMap<String, OwnedValue>)>>;
    fn about_to_show(&self, id: i32) -> zbus::Result<bool>;
    fn event(&self, id: i32, genre: &str, donnee: &Value<'_>, heure: u32) -> zbus::Result<()>;
}

#[derive(Clone, Default, Debug)]
pub struct Icone { pub nom: String, pub pixmap: Option<Pixmap> }
#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Statut { Passif, Actif, Attention }
#[derive(Clone, Debug)]
pub struct Item {
    pub cle: String, pub bus: String, pub chemin: String, pub proprietaire: String,
    pub id: String, pub titre: String, pub statut: Statut, pub icone: Icone, pub attention: Icone, pub dossier: String,
    pub infobulle: (String, String), pub menu: Option<String>, pub est_menu: bool,
}
#[derive(Clone, Copy, PartialEq, Default, Debug)]
pub enum Reseau { #[default] Inconnu, Filaire, SansFil(u8), Hors }
#[derive(Clone, Debug)]
pub struct Entree { pub id: i32, pub texte: String, pub separateur: bool, pub actif: bool, pub coche: Option<bool>, pub sous_menu: bool }

#[derive(Default)]
pub struct Etat {
    pub version: u64, pub items: Vec<Item>, pub batterie: Option<(u32, bool)>, pub reseau: Reseau, pub son: Option<(u32, bool)>,
    pub menu_pret: Option<(String, i32, Vec<Entree>)>, // icône, ligne parente (0 : le menu lui-même), lignes
}
pub type Partage = Arc<Mutex<Etat>>;

pub struct Zone { pub etat: Partage, pub lecture: UnixStream, conn: Option<Connection>, reveil: Arc<UnixStream> }

fn changer(e: &Partage, r: &UnixStream, f: impl FnOnce(&mut Etat)) {
    if let Ok(mut e) = e.lock() { f(&mut e); e.version += 1 }
    let mut w = r;
    let _ = w.write(&[1]);
}
fn meilleur(mut v: Vec<Pixmap>) -> Option<Pixmap> { v.retain(|p| p.0 > 0 && p.1 > 0 && p.2.len() == (p.0 * p.1 * 4) as usize); v.into_iter().max_by_key(|p| p.0) }
fn proxy<'a>(c: &Connection, bus: &'a str, chemin: &'a str) -> Option<ProxyItem<'a>> {
    ProxyItem::builder(c).destination(bus).ok()?.path(chemin).ok()?.cache_properties(CacheProperties::No).build().ok()
}
fn proxy_menu<'a>(c: &Connection, bus: &'a str, chemin: &'a str) -> Option<ProxyMenu<'a>> {
    ProxyMenu::builder(c).destination(bus).ok()?.path(chemin).ok()?.cache_properties(CacheProperties::No).build().ok()
}
fn prop<T: TryFrom<OwnedValue>>(c: &Connection, bus: &str, chemin: &str, interface: &str, nom: &str) -> Option<T> {
    let m = c.call_method(Some(bus), chemin, Some("org.freedesktop.DBus.Properties"), "Get", &(interface, nom)).ok()?;
    let v: OwnedValue = m.body().deserialize().ok()?;
    T::try_from(v).ok()
}
fn proprietaire(c: &Connection, nom: &str) -> Option<String> {
    c.call_method(Some(BUS), "/org/freedesktop/DBus", Some(BUS), "GetNameOwner", &(nom,)).ok()?.body().deserialize::<String>().ok()
}

// ─── Notre propre StatusNotifierWatcher, quand plasmashell (ou kded) n'a pas pris le nom ───
type Liste = Arc<Mutex<Vec<String>>>;
struct Observateur { items: Liste, hotes: Liste, tx: mpsc::Sender<String> }
#[zbus::interface(name = "org.kde.StatusNotifierWatcher")]
impl Observateur {
    /// `service` est un chemin (« /SNI1 », l'expéditeur est alors le nom) ou un nom de bus (le chemin est « /StatusNotifierItem »).
    fn register_status_notifier_item(&self, #[zbus(header)] h: zbus::message::Header<'_>, service: &str) {
        let cle = if service.starts_with('/') { format!("{}{service}", h.sender().map(|s| s.as_str()).unwrap_or_default()) } else if service.contains('/') { service.to_owned() } else { format!("{service}/StatusNotifierItem") };
        if cle.starts_with('/') { return } // expéditeur inconnu
        let nouveau = self.items.lock().is_ok_and(|mut l| if l.contains(&cle) { false } else { l.push(cle.clone()); true });
        if nouveau { let _ = self.tx.send(cle); }
    }
    fn register_status_notifier_host(&self, service: &str) { if let Ok(mut l) = self.hotes.lock() && !l.iter().any(|h| h == service) { l.push(service.to_owned()) } }
    #[zbus(property)] fn registered_status_notifier_items(&self) -> Vec<String> { self.items.lock().map(|l| l.clone()).unwrap_or_default() }
    #[zbus(property)] fn is_status_notifier_host_registered(&self) -> bool { true } // la barre est elle-même l'hôte
    #[zbus(property)] fn protocol_version(&self) -> i32 { 0 }
}
/// Prend le nom d'observateur s'il est libre. Vrai si c'est nous.
fn reclamer(c: &Connection) -> bool {
    use zbus::fdo::{RequestNameFlags, RequestNameReply};
    matches!(c.request_name_with_flags(OBSERVATEUR, RequestNameFlags::DoNotQueue.into()), Ok(RequestNameReply::PrimaryOwner | RequestNameReply::AlreadyOwner))
}
fn emettre(c: &Connection, membre: &str, valeur: &str) {
    let _ = c.emit_signal(None::<&str>, "/StatusNotifierWatcher", OBSERVATEUR, membre, &(valeur,));
}

// ─── Icônes des applis ───
fn lire_item(c: &Connection, cle: &str) -> Option<Item> {
    let (bus, chemin) = match cle.find('/') { Some(i) => (&cle[..i], &cle[i..]), None => (cle, "/StatusNotifierItem") };
    let p = proxy(c, bus, chemin)?;
    let statut = match p.status().unwrap_or_default().as_str() { "Passive" => Statut::Passif, "NeedsAttention" => Statut::Attention, _ => Statut::Actif };
    let (titre, texte) = p.tool_tip().map(|t| (t.2.clone(), t.3.clone())).unwrap_or_default(); // (icône, images, titre, texte)
    let menu = p.menu().ok().map(|m| m.as_str().to_owned()).filter(|m| m != "/");
    let titre_item = p.title().unwrap_or_default();
    Some(Item {
        cle: cle.into(), bus: bus.into(), chemin: chemin.into(), proprietaire: proprietaire(c, bus).unwrap_or_else(|| bus.into()),
        id: p.id().unwrap_or_default(), titre: if titre_item.is_empty() { titre.clone() } else { titre_item }, statut,
        icone: Icone { nom: p.icon_name().unwrap_or_default(), pixmap: meilleur(p.icon_pixmap().unwrap_or_default()) },
        attention: Icone { nom: p.attention_icon_name().unwrap_or_default(), pixmap: meilleur(p.attention_icon_pixmap().unwrap_or_default()) },
        dossier: p.icon_theme_path().unwrap_or_default(), infobulle: (titre, texte), menu, est_menu: p.item_is_menu().unwrap_or(false),
    })
}
fn ajouter(c: &Connection, cle: &str, e: &Partage, r: &UnixStream) {
    let Some(i) = lire_item(c, cle) else { return };
    changer(e, r, |e| match e.items.iter_mut().find(|x| x.cle == cle) { Some(x) => *x = i, None => e.items.push(i) });
}
fn retirer(e: &Partage, r: &UnixStream, ote: impl Fn(&Item) -> bool) {
    if e.lock().is_ok_and(|e| e.items.iter().any(&ote)) { changer(e, r, |e| e.items.retain(|x| !ote(x))) }
}
fn enregistrer(c: &Connection, hote: &str, e: &Partage, r: &UnixStream) {
    let Ok(o) = ProxyObservateur::new(c) else { return };
    let _ = o.register_status_notifier_host(hote);
    for s in o.registered_status_notifier_items().unwrap_or_default() { ajouter(c, &s, e, r) }
}

// ─── Système ───
fn batterie(c: &Connection) -> Option<(u32, bool)> {
    let (b, d, i) = ("org.freedesktop.UPower", "/org/freedesktop/UPower/devices/DisplayDevice", "org.freedesktop.UPower.Device");
    if !prop::<bool>(c, b, d, i, "IsPresent")? { return None }
    let p = prop::<f64>(c, b, d, i, "Percentage")?.round().clamp(0., 100.) as u32;
    Some((p, matches!(prop::<u32>(c, b, d, i, "State"), Some(1 | 5))))
}
fn reseau(c: &Connection) -> Reseau {
    let (b, d, i) = ("org.freedesktop.NetworkManager", "/org/freedesktop/NetworkManager", "org.freedesktop.NetworkManager");
    let Some(etat) = prop::<u32>(c, b, d, i, "State") else { return Reseau::Inconnu };
    if etat < 50 { return Reseau::Hors }
    if prop::<String>(c, b, d, i, "PrimaryConnectionType").as_deref() != Some("802-11-wireless") { return Reseau::Filaire }
    let force = (|| {
        let actif = prop::<OwnedObjectPath>(c, b, d, i, "PrimaryConnection")?;
        let appareils = prop::<Vec<OwnedObjectPath>>(c, b, actif.as_str(), "org.freedesktop.NetworkManager.Connection.Active", "Devices")?;
        let point = prop::<OwnedObjectPath>(c, b, appareils.first()?.as_str(), "org.freedesktop.NetworkManager.Device.Wireless", "ActiveAccessPoint")?;
        prop::<u8>(c, b, point.as_str(), "org.freedesktop.NetworkManager.AccessPoint", "Strength")
    })();
    Reseau::SansFil(force.unwrap_or(100))
}
fn pactl(args: &[&str]) -> String {
    Command::new("pactl").args(args).env("LC_ALL", "C").stdin(Stdio::null()).stderr(Stdio::null()).output().map(|o| String::from_utf8_lossy(&o.stdout).into_owned()).unwrap_or_default()
}
fn son() -> Option<(u32, bool)> {
    let v = pactl(&["get-sink-volume", "@DEFAULT_SINK@"]);
    let pct = v.split('/').find_map(|s| s.trim().strip_suffix('%')?.trim().parse::<u32>().ok())?;
    Some((pct, pactl(&["get-sink-mute", "@DEFAULT_SINK@"]).contains("yes")))
}
fn surveiller_son(e: Partage, r: Arc<UnixStream>) {
    let mise_a_jour = |s: Option<(u32, bool)>| { if journal() { eprintln!("son : {s:?}") } if e.lock().is_ok_and(|e| e.son != s) { changer(&e, &r, |e| e.son = s) } };
    // Protocole natif de PulseAudio (PipeWire le parle) : aucun processus fils. `pactl` ne sert que si la connexion échoue.
    if let Some(p) = Pulse::connecter() { p.ecouter(mise_a_jour); if journal() { eprintln!("son : connexion native perdue, repli sur pactl") } } else if journal() { eprintln!("son : pas de connexion native, repli sur pactl") }
    let mise_a_jour = |s: Option<(u32, bool)>| { if e.lock().is_ok_and(|e| e.son != s) { changer(&e, &r, |e| e.son = s) } };
    mise_a_jour(son());
    let Ok(mut enfant) = Command::new("pactl").arg("subscribe").env("LC_ALL", "C").stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::null()).spawn() else { return };
    let Some(sortie) = enfant.stdout.take() else { return };
    for l in BufReader::new(sortie).lines().map_while(Result::ok) {
        if l.contains(" on sink #") || l.ends_with(" on server") { mise_a_jour(son()) }
    }
}

// ─── Le fil D-Bus ───
fn surveiller(c: Connection, e: Partage, r: Arc<UnixStream>) {
    for regle in [
        "type='signal',interface='org.kde.StatusNotifierItem'",
        "type='signal',sender='org.kde.StatusNotifierWatcher'",
        "type='signal',sender='org.freedesktop.DBus',member='NameOwnerChanged'",
    ] { let _ = c.call_method(Some(BUS), "/org/freedesktop/DBus", Some(BUS), "AddMatch", &(regle,)); }
    let flux = MessageIterator::from(c.clone()); // ouvert avant les premières lectures : aucun changement n'est perdu
    let hote = format!("org.kde.StatusNotifierHost-{}", std::process::id());
    let _ = c.request_name(hote.as_str());
    // Observateur : celui de Plasma s'il existe, sinon le nôtre
    let (items, hotes): (Liste, Liste) = Default::default();
    let (tx, rx) = mpsc::channel::<String>();
    let _ = c.object_server().at("/StatusNotifierWatcher", Observateur { items: items.clone(), hotes, tx });
    let moi = c.unique_name().map(|n| n.to_string()).unwrap_or_default();
    let mut proprietaire_nous = reclamer(&c);
    if journal() { eprintln!("observateur : {}", if proprietaire_nous { "c'est nous" } else { "celui de Plasma" }) }
    {
        let (c, e, r) = (c.clone(), e.clone(), r.clone());
        let _ = thread::Builder::new().name("zone-inscrits".into()).stack_size(512 << 10).spawn(move || {
            for cle in rx { emettre(&c, "StatusNotifierItemRegistered", &cle); if journal() { eprintln!("observateur : inscrit {cle}") } ajouter(&c, &cle, &e, &r) }
        });
    }
    if !proprietaire_nous { enregistrer(&c, &hote, &e, &r) } else { emettre(&c, "StatusNotifierHostRegistered", "") }
    for m in flux {
        let Ok(m) = m else { continue };
        let h = m.header();
        if h.message_type() != Genre::Signal { continue }
        let (interface, membre) = (h.interface().map(|i| i.as_str().to_owned()).unwrap_or_default(), h.member().map(|i| i.as_str().to_owned()).unwrap_or_default());
        let (chemin, expediteur) = (h.path().map(|p| p.as_str().to_owned()).unwrap_or_default(), h.sender().map(|s| s.as_str().to_owned()).unwrap_or_default());
        drop(h);
        if journal() { eprintln!("dbus : {interface}.{membre} de {expediteur} {chemin}") }
        match (interface.as_str(), membre.as_str()) {
            ("org.kde.StatusNotifierItem", _) => {
                let cle = e.lock().ok().and_then(|e| e.items.iter().find(|x| x.proprietaire == expediteur && x.chemin == chemin).map(|x| x.cle.clone()));
                if let Some(cle) = cle { ajouter(&c, &cle, &e, &r) }
            }
            (OBSERVATEUR, "StatusNotifierItemRegistered") if !proprietaire_nous => if let Ok((s,)) = m.body().deserialize::<(String,)>() { ajouter(&c, &s, &e, &r) },
            (OBSERVATEUR, "StatusNotifierItemUnregistered") if !proprietaire_nous => if let Ok((s,)) = m.body().deserialize::<(String,)>() { retirer(&e, &r, |x| x.cle == s) },
            (BUS, "NameOwnerChanged") => if let Ok((nom, ancien, nouveau)) = m.body().deserialize::<(String, String, String)>() {
                if nom == OBSERVATEUR {
                    if nouveau == moi { continue }
                    if nouveau.is_empty() { proprietaire_nous = reclamer(&c); if journal() { eprintln!("observateur : parti, {}", if proprietaire_nous { "repris par nous" } else { "pris par un autre" }) } if proprietaire_nous { emettre(&c, "StatusNotifierHostRegistered", "") } else { enregistrer(&c, &hote, &e, &r) } }
                    else { proprietaire_nous = false; enregistrer(&c, &hote, &e, &r) }
                } else if nouveau.is_empty() {
                    retirer(&e, &r, |x| x.proprietaire == ancien || x.bus == nom);
                    if proprietaire_nous {
                        let partis: Vec<String> = items.lock().map(|mut l| { let (p, g): (Vec<String>, Vec<String>) = l.drain(..).partition(|s| s.starts_with(&format!("{nom}/"))); *l = g; p }).unwrap_or_default();
                        for s in partis { emettre(&c, "StatusNotifierItemUnregistered", &s) }
                    }
                }
            },
            _ => {}
        }
    }
}
/// UPower et NetworkManager parlent sur le bus du système, pas sur celui de la session.
fn surveiller_systeme(c: Connection, e: Partage, r: Arc<UnixStream>) {
    for regle in [
        "type='signal',sender='org.freedesktop.UPower',interface='org.freedesktop.DBus.Properties'",
        "type='signal',sender='org.freedesktop.NetworkManager',path='/org/freedesktop/NetworkManager'",
    ] { let _ = c.call_method(Some(BUS), "/org/freedesktop/DBus", Some(BUS), "AddMatch", &(regle,)); }
    let flux = MessageIterator::from(c.clone());
    let (b, n) = (batterie(&c), reseau(&c));
    changer(&e, &r, |e| { e.batterie = b; e.reseau = n });
    for m in flux {
        let Ok(m) = m else { continue };
        let h = m.header();
        if h.message_type() != Genre::Signal { continue }
        let chemin = h.path().map(|p| p.as_str().to_owned()).unwrap_or_default();
        drop(h);
        if chemin.starts_with("/org/freedesktop/UPower") { let b = batterie(&c); if e.lock().is_ok_and(|e| e.batterie != b) { changer(&e, &r, |e| e.batterie = b) } }
        else if chemin.starts_with("/org/freedesktop/NetworkManager") { let n = reseau(&c); if e.lock().is_ok_and(|e| e.reseau != n) { changer(&e, &r, |e| e.reseau = n) } }
    }
}

// ─── Menus (com.canonical.dbusmenu) ───
fn id_de(v: &Value) -> Option<i32> {
    match v { Value::Value(b) => id_de(b), Value::Structure(s) => if let Some(Value::I32(i)) = s.fields().first() { Some(*i) } else { None }, _ => None }
}
fn texte_propre(s: &str) -> String { // « _Quitter » : le soulignement marque la lettre du clavier
    let mut r = String::new();
    let mut c = s.chars().peekable();
    while let Some(x) = c.next() { if x == '_' { if let Some('_') = c.peek() { c.next(); r.push('_') } } else { r.push(x) } }
    r
}
fn charger_menu(c: &Connection, bus: &str, chemin: &str, parent: i32) -> Vec<Entree> {
    let Some(p) = proxy_menu(c, bus, chemin) else { return vec![] };
    let _ = p.about_to_show(parent);
    let Ok((_, (_, _, enfants))) = p.get_layout(parent, 1, &[]) else { return vec![] };
    let ids: Vec<i32> = enfants.iter().filter_map(|v| id_de(v)).collect();
    let Ok(mut props) = p.get_group_properties(&ids, &[]) else { return vec![] };
    ids.iter().filter_map(|id| {
        let i = props.iter().position(|(x, _)| x == id)?;
        let mut m = props.swap_remove(i).1;
        let mut lire_bool = |k: &str, defaut: bool| m.remove(k).and_then(|v| bool::try_from(v).ok()).unwrap_or(defaut);
        let (visible, actif) = (lire_bool("visible", true), lire_bool("enabled", true));
        if !visible { return None }
        let genre = m.remove("type").and_then(|v| String::try_from(v).ok()).unwrap_or_default();
        let coche = m.remove("toggle-type").and_then(|v| String::try_from(v).ok()).filter(|t| !t.is_empty()).map(|_| m.remove("toggle-state").and_then(|v| i32::try_from(v).ok()) == Some(1));
        let sous_menu = m.remove("children-display").and_then(|v| String::try_from(v).ok()).as_deref() == Some("submenu");
        let texte = texte_propre(&m.remove("label").and_then(|v| String::try_from(v).ok()).unwrap_or_default());
        Some(Entree { id: *id, texte, separateur: genre == "separator", actif, coche, sous_menu })
    }).collect()
}

impl Zone {
    pub fn demarrer() -> Zone {
        let (a, b) = UnixStream::pair().expect("paire de sockets");
        let sans = std::env::var("TIPPOS_SANS").unwrap_or_default(); // essais seulement : « dbus,systeme,son » coupe ces fils pour mesurer ce qui réveille le programme
        let _ = (a.set_nonblocking(true), b.set_nonblocking(true));
        let (etat, reveil) = (Partage::default(), Arc::new(a));
        let conn = if sans.contains("dbus") { None } else { Connection::session().ok() };
        match &conn {
            Some(c) => { let (c, e, r) = (c.clone(), etat.clone(), reveil.clone()); let _ = thread::Builder::new().name("zone-dbus".into()).stack_size(512 << 10).spawn(move || surveiller(c, e, r)); }
            None => eprintln!("pas de bus de session : zone d'icônes vide"),
        }
        if let Ok(c) = Connection::system() && !sans.contains("systeme") { let (e, r) = (etat.clone(), reveil.clone()); let _ = thread::Builder::new().name("zone-systeme".into()).stack_size(512 << 10).spawn(move || surveiller_systeme(c, e, r)); }
        let (e, r) = (etat.clone(), reveil.clone());
        if !sans.contains("son") { let _ = thread::Builder::new().name("zone-son".into()).stack_size(256 << 10).spawn(move || surveiller_son(e, r)); }
        Zone { etat, lecture: b, conn, reveil }
    }
    /// Lance `f` dans un fil court : un appel D-Bus ne doit jamais bloquer le dessin.
    fn agir(&self, f: impl FnOnce(&Connection) + Send + 'static) {
        if let Some(c) = self.conn.clone() { let _ = thread::Builder::new().stack_size(512 << 10).spawn(move || f(&c)); }
    }
    pub fn activer(&self, i: &Item, x: i32, y: i32, secondaire: bool) {
        let (b, p) = (i.bus.clone(), i.chemin.clone());
        self.agir(move |c| if let Some(p) = proxy(c, &b, &p) { let _ = if secondaire { p.secondary_activate(x, y) } else { p.activate(x, y) }; });
    }
    pub fn contexte(&self, i: &Item, x: i32, y: i32) {
        let (b, p) = (i.bus.clone(), i.chemin.clone());
        self.agir(move |c| if let Some(p) = proxy(c, &b, &p) { let _ = p.context_menu(x, y); });
    }
    pub fn defiler(&self, i: &Item, delta: i32) {
        let (b, p) = (i.bus.clone(), i.chemin.clone());
        self.agir(move |c| if let Some(p) = proxy(c, &b, &p) { let _ = p.scroll(delta, "vertical"); });
    }
    /// Charge le menu d'une icône ; le résultat arrive dans `Etat::menu_pret` avec un réveil.
    pub fn charger_menu(&self, i: &Item, parent: i32) {
        let Some(m) = i.menu.clone() else { return };
        let (b, cle, e, r) = (i.bus.clone(), i.cle.clone(), self.etat.clone(), self.reveil.clone());
        self.agir(move |c| { let l = charger_menu(c, &b, &m, parent); changer(&e, &r, |e| e.menu_pret = Some((cle, parent, l))) });
    }
    pub fn declencher(&self, i: &Item, id: i32) {
        let (b, m) = (i.bus.clone(), i.menu.clone().unwrap_or_default());
        self.agir(move |c| if let Some(p) = proxy_menu(c, &b, &m) { let _ = p.event(id, "clicked", &Value::from(0i32), 0); });
    }
    pub fn volume(&self, delta: i32) {
        let d = format!("{delta:+}%");
        let _ = thread::Builder::new().stack_size(256 << 10).spawn(move || {
            if Pulse::connecter().and_then(|mut p| p.changer_volume(delta)).is_none() {
                let _ = Command::new("pactl").args(["set-sink-volume", "@DEFAULT_SINK@", d.as_str()]).stdin(Stdio::null()).stderr(Stdio::null()).status();
            }
        });
    }
    pub fn muet(&self) {
        let _ = thread::Builder::new().stack_size(256 << 10).spawn(move || {
            if Pulse::connecter().and_then(|mut p| p.basculer_muet()).is_none() {
                let _ = Command::new("pactl").args(["set-sink-mute", "@DEFAULT_SINK@", "toggle"]).stdin(Stdio::null()).stderr(Stdio::null()).status();
            }
        });
    }
}

/// Nom d'icône de thème pour le réseau.
pub fn icone_reseau(r: Reseau) -> String {
    match r {
        Reseau::Filaire => "network-wired-activated".into(),
        Reseau::SansFil(p) => format!("network-wireless-{}", ((p as u32 + 10) / 20 * 20).min(100)),
        Reseau::Hors => "network-disconnect".into(),
        Reseau::Inconnu => "network-wired-disconnected".into(),
    }
}
pub fn icone_son((pct, muet): (u32, bool)) -> &'static str {
    if muet || pct == 0 { "audio-volume-muted" } else if pct <= 33 { "audio-volume-low" } else if pct <= 66 { "audio-volume-medium" } else { "audio-volume-high" }
}
pub fn icone_batterie((pct, charge): (u32, bool)) -> String {
    if pct >= 95 { return if charge { "battery-full-charging".into() } else { "battery-full".into() } }
    format!("battery-{:03}{}", (pct + 5) / 10 * 10, if charge { "-charging" } else { "" })
}

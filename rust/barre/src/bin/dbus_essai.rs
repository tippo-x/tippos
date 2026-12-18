//! Outil d'essai : une connexion D-Bus de session et une du système, un fil qui attend les messages, puis rien. Sert à compter les réveils de la pile zbus au repos.
use std::{thread, time::Duration};
#[path = "../exec.rs"]
mod exec;
use exec::{bloquer, suivant};
use zbus::{Connection, MessageStream};

fn main() {
    let c = bloquer(Connection::session()).expect("bus de session");
    let mut flux = MessageStream::from(c.clone());
    let _ = bloquer(c.call_method(Some("org.freedesktop.DBus"), "/org/freedesktop/DBus", Some("org.freedesktop.DBus"), "AddMatch", &("type='signal',member='NameOwnerChanged'",)));
    let _ = bloquer(c.request_name("org.tippos.essai"));
    let _ = thread::Builder::new().name("zone-dbus".into()).spawn(move || while let Some(m) = bloquer(suivant(&mut flux)) { let _ = m; });
    let systeme = bloquer(Connection::system()).ok();
    println!("session et système ouverts : {}", systeme.is_some());
    thread::sleep(Duration::from_secs(std::env::args().nth(1).and_then(|s| s.parse().ok()).unwrap_or(60)));
}

//! Outil d'essai : le son natif contre un vrai serveur (PipeWire ou PulseAudio).
//!   son_essai ecoute        : écrit le volume, puis chaque changement
//!   son_essai volume +10    : change le volume de la sortie par défaut
//!   son_essai muet          : bascule la sourdine
#![allow(dead_code)]
#[path = "../son.rs"]
mod son;

fn main() {
    let a: Vec<String> = std::env::args().collect();
    let Some(mut p) = son::Pulse::connecter() else { eprintln!("connexion impossible"); std::process::exit(2) };
    match a.get(1).map(String::as_str) {
        Some("volume") => { let d = a.get(2).and_then(|d| d.parse().ok()).unwrap_or(5); println!("volume {d:+} : {:?}", p.changer_volume(d)); }
        Some("sorties") => println!("sorties : {:?}", p.sorties()),
        Some("sortie") => println!("sortie par défaut : {:?}", p.definir_sortie(a.get(2).map_or("", String::as_str))),
        Some("regler") => println!("volume réglé : {:?}", p.regler_volume(a.get(2).and_then(|d| d.parse().ok()).unwrap_or(50))),
        Some("muet") => println!("muet : {:?}", p.basculer_muet()),
        _ => { println!("lecture : {:?}", p.lire_volume()); p.ecouter(|v| println!("changement : {v:?}")); println!("connexion perdue"); }
    }
}

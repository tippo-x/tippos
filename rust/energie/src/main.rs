//! tippos-energie : les trois profils d'énergie de TippOS, à la place de tuned et tuned-ppd (Python, 53 Mo).
//! Même interface D-Bus système (net.hadess.PowerProfiles et org.freedesktop.UPower.PowerProfiles), mêmes règles polkit, mêmes réglages.
//!   tippos-energie                                        le service
//!   tippos-energie plan <profil> [batterie] [racine]      ce que le profil réglerait sur cette machine, sans rien écrire
//!   tippos-energie essai <profil> [batterie] <racine>     règle un faux /sys, attend une ligne sur l'entrée, puis remet l'état d'avant
mod bus;
mod reglages;
mod veille;
use reglages::{Machine, Profil};

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let Some(mode) = args.first() else { return Ok(zbus::block_on(bus::servir())?) };
    let p = args.get(1).and_then(|t| Profil::lire(t)).ok_or("profil : power-saver, balanced ou performance")?;
    let batterie = args.get(2).is_some_and(|t| t == "batterie");
    let racine = args.get(2 + usize::from(batterie)).map_or("/", String::as_str);
    let mut m = Machine::new(racine, None);
    match mode.as_str() {
        "plan" => for (c, x) in m.plan(p, batterie) { println!("/{c} : {} → {x}", m.lire(&c).unwrap_or_default()); },
        "essai" => { m.appliquer(p, batterie); println!("réglé"); std::io::stdin().read_line(&mut String::new())?; m.rendre(); }
        _ => return Err("tippos-energie [plan|essai] <profil> [batterie] [racine]".into()),
    }
    Ok(())
}

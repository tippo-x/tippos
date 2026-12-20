//! Ce qui change sans nous : touches du portable, surchauffe, matériel branché. Deux fils endormis, réveillés par le noyau seulement.
use crate::{bus::Service, reglages::{GENOUX, PLATEFORME, SANS_TURBO}};
use rustix::{fs::inotify::{self, CreateFlags, ReadFlags, WatchFlags}, net::{self, AddressFamily, RecvFlags, SocketFlags, SocketType, netlink}};
use std::{fs::File, io, mem::MaybeUninit, os::fd::OwnedFd, sync::{Arc, atomic::{AtomicI32, Ordering::Relaxed}}, time::{Duration, Instant}};

/// Fichiers suivis par inotify. Le noyau n'annonce rien sur un fichier de /sys que personne ne tient ouvert : on le garde ouvert.
struct Suivi { fd: Arc<OwnedFd>, plateforme: Arc<AtomicI32>, ouverts: Vec<(&'static str, File)> }
impl Suivi {
    fn completer(&mut self) {
        for c in [PLATEFORME, SANS_TURBO, GENOUX] {
            if self.ouverts.iter().any(|(x, _)| *x == c) { continue; }
            let chemin = format!("/{c}"); let Ok(f) = File::open(&chemin) else { continue };
            let quoi = if c == PLATEFORME { WatchFlags::OPEN | WatchFlags::MODIFY | WatchFlags::CLOSE_WRITE | WatchFlags::CLOSE_NOWRITE } else { WatchFlags::MODIFY };
            match inotify::add_watch(&self.fd, &chemin, quoi) { Ok(n) => { if c == PLATEFORME { self.plateforme.store(n, Relaxed); } self.ouverts.push((c, f)); }, Err(e) => eprintln!("<4>{chemin} non suivi ({e})") }
        }
    }
}

pub fn lancer(s: &Service) {
    match inotify::init(CreateFlags::CLOEXEC) {
        Err(e) => eprintln!("<4>touches du portable non suivies ({e})"),
        Ok(fd) => {
            let fd = Arc::new(fd); let plateforme = Arc::new(AtomicI32::new(-1)); let mut suivi = Suivi { fd: fd.clone(), plateforme: plateforme.clone(), ouverts: vec![] }; suivi.completer();
            let (a, b) = (s.clone(), s.clone());
            std::thread::spawn(move || { if let Err(e) = fichiers(&a, &fd, &plateforme) { eprintln!("<4>suivi des fichiers arrêté ({e})"); } });
            std::thread::spawn(move || { if let Err(e) = materiel(&b, suivi) { eprintln!("<4>suivi du matériel arrêté ({e})"); } });
        }
    }
}

/// Une touche du portable modifie `platform_profile` sans que personne n'ouvre le fichier ; une écriture d'un programme l'ouvre d'abord (même règle que tuned-ppd).
fn fichiers(s: &Service, fd: &OwnedFd, plateforme: &AtomicI32) -> io::Result<()> {
    let mut tampon = [MaybeUninit::uninit(); 1024]; let mut lecteur = inotify::Reader::new(fd, &mut tampon); let (mut ouvert, mut ferme) = (0u32, None::<Instant>);
    loop {
        let e = lecteur.next()?; let quoi = e.events();
        if e.wd() != plateforme.load(Relaxed) { s.refroidissement(); continue; }
        if quoi.contains(ReadFlags::OPEN) { ouvert += 1; }
        if quoi.intersects(ReadFlags::CLOSE_WRITE | ReadFlags::CLOSE_NOWRITE) { ouvert = ouvert.saturating_sub(1); }
        if quoi.contains(ReadFlags::CLOSE_WRITE) { ferme = Some(Instant::now()); }
        if quoi.contains(ReadFlags::MODIFY) && ouvert == 0 && ferme.is_none_or(|t| t.elapsed() > Duration::from_millis(100)) { s.micrologiciel(); }
    }
}

/// Messages du noyau à chaque branchement ; tuned ne suivait que les disques, mais il démarrait assez tard pour trouver le reste déjà là.
fn materiel(s: &Service, mut suivi: Suivi) -> io::Result<()> {
    let k = net::socket_with(AddressFamily::NETLINK, SocketType::DGRAM, SocketFlags::CLOEXEC, Some(netlink::KOBJECT_UEVENT))?;
    net::bind(&k, &netlink::SocketAddrNetlink::new(0, 1))?; let mut t = [0u8; 8192];
    // Ce qui est arrivé entre les premiers réglages et l'écoute
    s.materiel_arrive();
    loop {
        let n = match net::recv(&k, &mut t, RecvFlags::empty()) { Ok((n, _)) => n, Err(rustix::io::Errno::NOBUFS) => 0, Err(e) => return Err(e.into()) };
        if n > 0 && !utile(&t[..n]) { continue; }
        std::thread::sleep(Duration::from_secs(2));          // une clé ou un écran en annonce dix d'un coup : on attend la fin
        while matches!(net::recv(&k, &mut t, RecvFlags::DONTWAIT), Ok((n, _)) if n > 0) {}
        suivi.completer(); s.materiel_arrive();
    }
}
fn utile(m: &[u8]) -> bool {
    let mut c = m.split(|b| *b == 0); let d = c.next().unwrap_or_default(); if !d.starts_with(b"add@") { return false; }
    c.any(|l| matches!(l, b"SUBSYSTEM=block" | b"SUBSYSTEM=scsi_host" | b"SUBSYSTEM=sound" | b"SUBSYSTEM=drm" | b"SUBSYSTEM=platform-profile" | b"SUBSYSTEM=net" | b"SUBSYSTEM=cpu"))
}
#[cfg(test)]
mod essais {
    #[test] fn annonces_du_noyau() {
        assert!(super::utile(b"add@/devices/x/block/sdb\0ACTION=add\0SUBSYSTEM=block\0")); assert!(!super::utile(b"remove@/x\0SUBSYSTEM=block\0"));
        assert!(!super::utile(b"change@/devices/x/BAT0\0SUBSYSTEM=power_supply\0")); assert!(!super::utile(b"add@/x\0SUBSYSTEM=usb\0")); assert!(!super::utile(b""));
    }
}

//! Les profils sur de faux PC : Intel portable, AMD de bureau (récent et ancien), machine virtuelle, portable AMD sur batterie.
use super::*;
use std::sync::atomic::{AtomicU32, Ordering};

struct Faux(PathBuf);
impl Drop for Faux { fn drop(&mut self) { let _ = fs::remove_dir_all(&self.0); } }
impl Faux {
    fn new(fichiers: &[(&str, &str)]) -> Self {
        static N: AtomicU32 = AtomicU32::new(0);
        let f = Faux(std::env::temp_dir().join(format!("tippos-energie-{}-{}", std::process::id(), N.fetch_add(1, Ordering::Relaxed))));
        for (c, x) in [("proc/sys/vm/dirty_ratio", "20"), ("proc/sys/vm/dirty_bytes", "0"), ("proc/sys/vm/dirty_background_ratio", "0"), ("proc/sys/vm/dirty_background_bytes", "67108864"),
            ("proc/sys/vm/swappiness", "60"), ("proc/sys/vm/dirty_writeback_centisecs", "500"), ("proc/sys/kernel/nmi_watchdog", "1"), ("proc/sys/net/core/somaxconn", "4096")] { f.ecrire(c, x); }
        for (c, x) in fichiers { f.ecrire(c, x); } f
    }
    fn ecrire(&self, c: &str, x: &str) { let p = self.0.join(c); fs::create_dir_all(p.parent().unwrap()).unwrap(); fs::write(p, format!("{x}\n")).unwrap(); }
    fn lien(&self, c: &str, vers: &str) { let p = self.0.join(c); fs::create_dir_all(p.parent().unwrap()).unwrap(); std::os::unix::fs::symlink(vers, p).unwrap(); }
    fn lire(&self, c: &str) -> String { fs::read_to_string(self.0.join(c)).unwrap().trim().into() }
    fn machine(&self) -> Machine { Machine::new(&self.0, Some(self.0.join("avant"))) }
    /// Tous les fichiers de la machine, pour comparer avant et après.
    fn photo(&self) -> BTreeMap<PathBuf, String> {
        fn voir(d: &Path, v: &mut BTreeMap<PathBuf, String>) { for e in fs::read_dir(d).unwrap().flatten() { let t = e.file_type().unwrap(); if t.is_dir() { voir(&e.path(), v) } else if t.is_file() { v.insert(e.path(), fs::read_to_string(e.path()).unwrap().trim().into()); } } }
        let mut v = BTreeMap::new(); voir(&self.0, &mut v); v
    }
    fn verifier(&self, attendu: &[(&str, &str)]) { for (c, x) in attendu { assert_eq!(self.lire(c), *x, "{c}"); } }
}
const P0: &str = "sys/devices/system/cpu/cpufreq/policy0";
macro_rules! cpu { ($f:literal) => { concat!("sys/devices/system/cpu/", $f) } }

fn intel() -> Faux {
    Faux::new(&[(cpu!("cpufreq/policy0/scaling_available_governors"), "performance powersave"), (cpu!("cpufreq/policy0/scaling_governor"), "powersave"),
        (cpu!("cpufreq/policy0/energy_performance_available_preferences"), "default performance balance_performance balance_power power"), (cpu!("cpufreq/policy0/energy_performance_preference"), "balance_performance"),
        (cpu!("cpu0/power/energy_perf_bias"), "6"), (cpu!("cpu1/power/energy_perf_bias"), "6"), (cpu!("cpu1/online"), "0"), (cpu!("cpuidle/rien"), "0"),
        (cpu!("intel_pstate/no_turbo"), "0"), (cpu!("intel_pstate/min_perf_pct"), "9"), (PLATEFORME, "balanced"), ("sys/firmware/acpi/platform_profile_choices", "low-power balanced performance"),
        ("sys/class/scsi_host/host0/link_power_management_policy", "max_performance"), ("sys/class/scsi_host/host0/ahci_port_cmd", "0"),
        ("sys/class/scsi_host/host1/link_power_management_policy", "max_performance"), ("sys/class/scsi_host/host1/ahci_port_cmd", "40000")])
}

#[test] fn intel_portable() {
    let f = intel(); let depart = f.photo(); let mut m = f.machine();
    m.appliquer(Performance, false);
    f.verifier(&[(&format!("{P0}/scaling_governor"), "performance"), (&format!("{P0}/energy_performance_preference"), "performance"), (cpu!("cpu0/power/energy_perf_bias"), "performance"), (cpu!("cpu1/power/energy_perf_bias"), "6"),
        (SANS_TURBO, "0"), (cpu!("intel_pstate/min_perf_pct"), "100"), (PLATEFORME, "performance"), ("proc/sys/vm/swappiness", "10"), ("proc/sys/vm/dirty_ratio", "40"), ("proc/sys/vm/dirty_background_ratio", "10"), ("proc/sys/net/core/somaxconn", "4096")]);
    m.appliquer(Economie, false);
    f.verifier(&[(&format!("{P0}/scaling_governor"), "powersave"), (&format!("{P0}/energy_performance_preference"), "power"), (cpu!("cpu0/power/energy_perf_bias"), "power"), (SANS_TURBO, "1"), (cpu!("intel_pstate/min_perf_pct"), "9"), (PLATEFORME, "low-power"),
        ("sys/class/scsi_host/host0/link_power_management_policy", "med_power_with_dipm"), ("sys/class/scsi_host/host1/link_power_management_policy", "max_performance"),
        ("proc/sys/vm/swappiness", "60"), ("proc/sys/vm/dirty_ratio", "20"), ("proc/sys/vm/dirty_background_bytes", "67108864"), ("proc/sys/vm/dirty_writeback_centisecs", "1500"), ("proc/sys/kernel/nmi_watchdog", "0")]);
    assert_eq!(m.degrade(Economie), ""); assert_eq!(m.degrade(Performance), "high-operating-temperature");
    m.appliquer(Equilibre, false); f.verifier(&[(SANS_TURBO, "0"), (PLATEFORME, "balanced"), ("proc/sys/vm/dirty_writeback_centisecs", "500"), ("proc/sys/kernel/nmi_watchdog", "1")]);
    m.rendre(); let mut fin = f.photo();          // seul le compteur « ratio » diffère : un vrai noyau le remet à zéro quand on écrit l'autre
    let r = f.0.join("proc/sys/vm/dirty_background_ratio"); assert_eq!(fin.insert(r.clone(), "0".into()).as_deref(), Some("10")); assert_eq!(depart, fin);
}
#[test] fn amd_recent_et_ancien() {
    let neuf = Faux::new(&[(cpu!("cpufreq/policy0/scaling_available_governors"), "performance powersave"), (cpu!("cpufreq/policy0/scaling_governor"), "powersave"), (cpu!("cpufreq/policy0/boost"), "1"),
        (cpu!("cpufreq/policy0/energy_performance_available_preferences"), "default performance balance_performance balance_power power"), (cpu!("cpufreq/policy0/energy_performance_preference"), "performance")]);
    let mut m = neuf.machine(); m.appliquer(Economie, true); neuf.verifier(&[(&format!("{P0}/boost"), "0"), (&format!("{P0}/energy_performance_preference"), "power")]);
    m.appliquer(Performance, false); neuf.verifier(&[(&format!("{P0}/boost"), "1"), (&format!("{P0}/scaling_governor"), "performance")]); m.rendre(); neuf.verifier(&[(&format!("{P0}/scaling_governor"), "powersave"), (&format!("{P0}/energy_performance_preference"), "performance")]);
    // acpi-cpufreq, sans préférence d'énergie ni platform_profile : power-profiles-daemon n'y propose même pas « Performance »
    let vieux = Faux::new(&[(cpu!("cpufreq/policy0/scaling_available_governors"), "conservative ondemand userspace powersave performance schedutil"), (cpu!("cpufreq/policy0/scaling_governor"), "schedutil"), (cpu!("cpufreq/policy0/boost"), "1")]);
    let mut m = vieux.machine(); m.appliquer(Performance, false); vieux.verifier(&[(&format!("{P0}/scaling_governor"), "performance"), (&format!("{P0}/boost"), "1")]);
    m.appliquer(Economie, false); vieux.verifier(&[(&format!("{P0}/scaling_governor"), "schedutil"), (&format!("{P0}/boost"), "0")]);
}
#[test] fn sans_cpufreq() {
    let f = Faux::new(&[]); let depart = f.photo(); let mut m = f.machine();
    for p in Profil::TOUS { assert!(m.plan(p, true).iter().all(|(c, _)| c.starts_with("proc/sys/"))); m.appliquer(p, true); }
    f.verifier(&[("proc/sys/vm/swappiness", "10")]); m.appliquer(Equilibre, false); assert!(m.avant.is_empty()); assert_eq!(m.plan(Equilibre, false), []);
    m.rendre(); f.ecrire("proc/sys/vm/dirty_background_ratio", "0"); assert_eq!(depart, f.photo());
}
#[test] fn portable_amd_sur_batterie() {
    let f = Faux::new(&[(PLATEFORME, "balanced"), ("sys/firmware/acpi/platform_profile_choices", "quiet balanced performance"), ("sys/class/drm/card1/device/power_dpm_force_performance_level", "auto"), ("sys/class/drm/card1-eDP-1/amdgpu/panel_power_savings", "0"),
        ("sys/module/snd_hda_intel/parameters/power_save", "1"), ("sys/module/snd_hda_intel/parameters/power_save_controller", "Y")]);
    f.lien("sys/class/sound/card0/device/driver", "../../../bus/pci/drivers/snd_hda_intel");
    let (puce, ecran, son) = ("sys/class/drm/card1/device/power_dpm_force_performance_level", "sys/class/drm/card1-eDP-1/amdgpu/panel_power_savings", "sys/module/snd_hda_intel/parameters/power_save");
    let mut m = f.machine(); m.appliquer(Economie, true); f.verifier(&[(PLATEFORME, "quiet"), (puce, "low"), (ecran, "3"), (son, "10")]);
    m.appliquer(Economie, false); f.verifier(&[(puce, "auto"), (ecran, "0"), (son, "10")]);
    m.appliquer(Performance, true); f.verifier(&[(PLATEFORME, "performance"), (puce, "auto"), (son, "1")]);
}
#[test] fn plantage_puis_disque_branche() {
    let f = Faux::new(&[("sys/block/sda/queue/read_ahead_kb", "128"), ("sys/block/sda/removable", "0"), ("sys/block/sdb/queue/read_ahead_kb", "8192"), ("sys/block/sdb/removable", "0")]); f.lien("sys/block/sda/device/subsystem", "../../../bus/scsi");
    f.machine().appliquer(Performance, false); f.verifier(&[("sys/block/sda/queue/read_ahead_kb", "4096"), ("sys/block/sdb/queue/read_ahead_kb", "8192")]);
    let mut m = f.machine();                      // relancé après un plantage : il se souvient des vraies valeurs d'avant
    m.appliquer(Performance, false); assert_eq!(m.completer(Performance, false), 0);
    f.ecrire("sys/block/sdc/queue/read_ahead_kb", "128"); f.ecrire("sys/block/sdc/removable", "0"); f.ecrire("sys/block/sdd/queue/read_ahead_kb", "128"); f.ecrire("sys/block/sdd/removable", "1"); f.ecrire("proc/sys/vm/swappiness", "33");
    assert_eq!(m.completer(Performance, false), 1); f.verifier(&[("sys/block/sdc/queue/read_ahead_kb", "4096"), ("sys/block/sdd/queue/read_ahead_kb", "128"), ("proc/sys/vm/swappiness", "33")]);
    m.rendre(); f.verifier(&[("sys/block/sda/queue/read_ahead_kb", "128"), ("sys/block/sdc/queue/read_ahead_kb", "128"), ("proc/sys/vm/swappiness", "60")]); assert!(!f.0.join("avant").exists());
}
#[test] fn choix_de_l_utilisateur() {
    let f = Faux::new(&[("etc/sysctl.d/90-moi.conf", "# à moi\nvm.swappiness = 150\n-vm.dirty_bytes=1048576"), ("usr/lib/sysctl.d/90-moi.conf", "kernel.nmi_watchdog=1")]);
    let mut m = f.machine(); m.appliquer(Performance, false); f.verifier(&[("proc/sys/vm/swappiness", "60"), ("proc/sys/vm/dirty_ratio", "20"), ("proc/sys/vm/dirty_background_ratio", "10")]);
    m.appliquer(Economie, false); f.verifier(&[("proc/sys/kernel/nmi_watchdog", "0")]);          // fichier du système caché par celui de l'utilisateur, de même nom
    for p in Profil::TOUS { assert_eq!(Profil::lire(p.nom()), Some(p)); } assert_eq!(Profil::du_micrologiciel("custom"), None);
}

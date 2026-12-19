//! Les réglages des trois profils d'énergie, et rien d'autre : mêmes valeurs que les profils tuned de Bazzite
//! (powersave-bazzite, powersave-battery-bazzite, balanced-bazzite, throughput-performance-bazzite, tuned 2.29).
//! Tout passe par une racine (« / », ou un faux dossier dans les essais). Chaque valeur d'avant est gardée, puis remise à l'arrêt.
use std::{collections::BTreeMap, fs, io, path::{Path, PathBuf}};

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Profil { Economie, Equilibre, Performance }
use Profil::*;

impl Profil {
    pub const TOUS: [Profil; 3] = [Economie, Equilibre, Performance];
    pub fn nom(self) -> &'static str { match self { Economie => "power-saver", Equilibre => "balanced", Performance => "performance" } }
    pub fn lire(t: &str) -> Option<Profil> { Profil::TOUS.into_iter().find(|p| p.nom() == t.trim()) }
    /// Touche du clavier d'un portable : le micrologiciel change `platform_profile` tout seul, on suit.
    pub fn du_micrologiciel(t: &str) -> Option<Profil> {
        match t.trim() { "low-power" | "quiet" => Some(Economie), "balanced" => Some(Equilibre), "performance" => Some(Performance), _ => None }
    }
}

pub const CPU: &str = "sys/devices/system/cpu";
pub const PLATEFORME: &str = "sys/firmware/acpi/platform_profile";
pub const SANS_TURBO: &str = "sys/devices/system/cpu/intel_pstate/no_turbo";
pub const GENOUX: &str = "sys/bus/platform/devices/thinkpad_acpi/dytc_lapmode";
const SYSCTL: [&str; 5] = ["etc/sysctl.d", "run/sysctl.d", "usr/local/lib/sysctl.d", "usr/lib/sysctl.d", "lib/sysctl.d"];

/// Un réglage voulu : le fichier à écrire et sa valeur.
type Voulu = (String, String);
/// Une valeur d'avant : le réglage concerné, le fichier où la remettre (parfois un autre, voir `dirty_ratio`), la valeur.
#[derive(Clone, PartialEq, Debug)]
struct Avant { cle: String, chemin: String, valeur: String }

pub struct Machine { racine: PathBuf, avant: Vec<Avant>, memoire: Option<PathBuf> }

impl Machine {
    /// `memoire` : fichier où les valeurs d'avant survivent à un plantage du service (dans /run : jamais d'un démarrage à l'autre).
    pub fn new(racine: impl Into<PathBuf>, memoire: Option<PathBuf>) -> Self {
        let avant = memoire.as_ref().and_then(|f| fs::read_to_string(f).ok()).unwrap_or_default().lines().filter_map(|l| {
            let mut c = l.splitn(3, '\t'); Some(Avant { cle: c.next()?.into(), chemin: c.next()?.into(), valeur: c.next()?.into() })
        }).collect();
        Machine { racine: racine.into(), avant, memoire }
    }
    pub fn chemin(&self, c: &str) -> PathBuf { self.racine.join(c) }
    pub fn existe(&self, c: &str) -> bool { self.chemin(c).exists() }
    pub fn lire(&self, c: &str) -> Option<String> { fs::read_to_string(self.chemin(c)).ok().map(|t| t.trim().to_string()) }
    /// Noms d'un dossier, dans l'ordre ; vide s'il n'existe pas.
    fn noms(&self, d: &str) -> Vec<String> {
        let mut v: Vec<String> = fs::read_dir(self.chemin(d)).into_iter().flatten().flatten().filter_map(|e| e.file_name().into_string().ok()).collect();
        v.sort(); v
    }
    fn lien(&self, c: &str) -> Option<String> { fs::read_link(self.chemin(c)).ok()?.file_name()?.to_str().map(String::from) }
    /// Valeur avant notre passage : celle gardée si on a déjà touché au réglage, sinon celle du moment.
    fn origine(&self, c: &str) -> Option<String> { self.avant.iter().find(|a| a.cle == c && a.chemin == c).map(|a| a.valeur.clone()).or_else(|| self.lire(c)) }

    /// Le premier choix que la machine propose ; `None` : elle n'en propose aucun, on ne touche à rien.
    fn choix(&self, liste: &str, voulus: &[&str]) -> Option<String> {
        let l = self.lire(liste)?; voulus.iter().find(|v| l.split_whitespace().any(|x| x == **v)).map(|v| v.to_string())
    }

    fn processeur(&self, p: Profil, v: &mut Vec<Voulu>) {
        let (gouverneurs, epp, epb): (&[&str], _, _) = match p {
            Economie => (&["schedutil", "conservative", "powersave"], "power", "power"),
            Equilibre => (&["schedutil", "ondemand", "powersave"], "balance_performance", "normal"),
            Performance => (&["performance"], "performance", "performance"),
        };
        let turbo = p != Economie;
        for r in self.noms(&format!("{CPU}/cpufreq")).iter().filter(|n| n.starts_with("policy")).map(|n| format!("{CPU}/cpufreq/{n}")) {
            // Le gouverneur d'abord : avec « performance », le noyau refuse toute autre préférence que la performance
            if let Some(g) = self.choix(&format!("{r}/scaling_available_governors"), gouverneurs) { v.push((format!("{r}/scaling_governor"), g)); }
            if let Some(e) = self.choix(&format!("{r}/energy_performance_available_preferences"), &[epp]) { v.push((format!("{r}/energy_performance_preference"), e)); }
            if self.existe(&format!("{r}/boost")) { v.push((format!("{r}/boost"), u8::from(turbo).to_string())); }
        }
        for c in self.noms(CPU).iter().filter(|n| n.strip_prefix("cpu").is_some_and(|x| !x.is_empty() && x.bytes().all(|b| b.is_ascii_digit()))) {
            let f = format!("{CPU}/{c}/power/energy_perf_bias");
            if self.existe(&f) && self.lire(&format!("{CPU}/{c}/online")).is_none_or(|o| o != "0") { v.push((f, epb.into())); }
        }
        if self.existe(SANS_TURBO) { v.push((SANS_TURBO.into(), u8::from(!turbo).to_string())); }
        if p == Performance && self.existe(&format!("{CPU}/intel_pstate/min_perf_pct")) { v.push((format!("{CPU}/intel_pstate/min_perf_pct"), "100".into())); }
    }

    fn materiel(&self, p: Profil, batterie: bool, v: &mut Vec<Voulu>) {
        let plateforme: &[&str] = match p { Economie => &["low-power", "quiet"], Equilibre => &["balanced"], Performance => &["performance"] };
        if let Some(c) = self.choix(&format!("{PLATEFORME}_choices"), plateforme) { v.push((PLATEFORME.into(), c)); }
        let eco_batterie = p == Economie && batterie;
        for c in self.noms("sys/class/drm").iter().filter(|n| n.starts_with("card")) {
            let (ecran, puce) = (format!("sys/class/drm/{c}/amdgpu/panel_power_savings"), format!("sys/class/drm/{c}/device/power_dpm_force_performance_level"));
            if c.contains('-') && self.existe(&ecran) { v.push((ecran, if eco_batterie { "3" } else { "0" }.into())); }
            if eco_batterie && self.existe(&puce) { v.push((puce, "low".into())); }
        }
        if p != Performance {
            if self.noms("sys/class/sound").iter().any(|c| c.starts_with("card") && self.lien(&format!("sys/class/sound/{c}/device/driver")).as_deref() == Some("snd_hda_intel")) {
                for (f, x) in [("power_save", "10"), ("power_save_controller", "1")] {
                    let f = format!("sys/module/snd_hda_intel/parameters/{f}"); if self.existe(&f) { v.push((f, x.into())); }
                }
            }
            for h in self.noms("sys/class/scsi_host") {
                let (f, port) = (format!("sys/class/scsi_host/{h}/link_power_management_policy"), self.lire(&format!("sys/class/scsi_host/{h}/ahci_port_cmd")));
                // Prise SATA externe : l'économie empêcherait de voir un disque branché à chaud
                let externe = port.and_then(|t| u32::from_str_radix(t.trim_start_matches("0x"), 16).ok()).is_some_and(|x| x & (1 << 18 | 1 << 21) != 0);
                if !externe && self.existe(&f) { v.push((f, "med_power_with_dipm".into())); }
            }
        } else {
            for d in self.noms("sys/block") {
                let f = format!("sys/block/{d}/queue/read_ahead_kb");
                let bus = self.lien(&format!("sys/block/{d}/device/subsystem"));
                let fixe = self.lire(&format!("sys/block/{d}/removable")).as_deref() == Some("0") && bus.is_none_or(|b| ["scsi", "virtio", "xen", "nvme", "mmc"].contains(&b.as_str()));
                if let (true, Some(a)) = (fixe, self.origine(&f)) { v.push((f, au_moins(&a, 4096))); }
            }
        }
    }

    fn noyau(&self, p: Profil, v: &mut Vec<Voulu>) {
        let l: &[(&str, &str, &str)] = match p {
            Economie => &[("vm/dirty_writeback_centisecs", "1500", ""), ("kernel/nmi_watchdog", "0", "")],
            Equilibre => &[],
            Performance => &[("vm/dirty_ratio", "40", "vm/dirty_bytes"), ("vm/dirty_background_ratio", "10", "vm/dirty_background_bytes"), ("vm/swappiness", "10", ""), ("net/core/somaxconn", "+2048", "")],
        };
        if l.is_empty() { return; }
        let choisis = self.sysctl_du_systeme();
        for (c, x, autre) in l {
            // Un réglage écrit dans sysctl.d (par l'utilisateur ou par Bazzite) passe toujours avant le profil
            if choisis.contains_key(*c) || choisis.contains_key(*autre) { continue; }
            let f = format!("proc/sys/{c}"); let Some(a) = self.origine(&f) else { continue };
            v.push((f, x.strip_prefix('+').map_or(x.to_string(), |m| au_moins(&a, m.parse().unwrap_or(0)))));
        }
    }
    fn sysctl_du_systeme(&self) -> BTreeMap<String, String> {
        let mut fichiers: BTreeMap<String, PathBuf> = BTreeMap::new();
        for d in SYSCTL { for n in self.noms(d).into_iter().filter(|n| n.ends_with(".conf")) { let c = self.chemin(d).join(&n); fichiers.entry(n).or_insert(c); } }
        let textes = fichiers.into_values().chain([self.chemin("etc/sysctl.conf")]).filter_map(|f| fs::read_to_string(f).ok());
        textes.flat_map(|t| t.lines().filter_map(|l| { let (c, x) = l.trim().trim_start_matches('-').split_once('=')?; (!c.starts_with(['#', ';'])).then(|| (c.trim().replace('.', "/"), x.trim().to_string())) }).collect::<Vec<_>>()).collect()
    }

    /// Tout ce que le profil règle sur CETTE machine, dans l'ordre d'écriture.
    pub fn plan(&self, p: Profil, batterie: bool) -> Vec<Voulu> {
        let mut v = Vec::new(); self.processeur(p, &mut v); self.materiel(p, batterie, &mut v); self.noyau(p, &mut v); v
    }

    fn ecrire(&self, c: &str, x: &str) {
        if self.lire(c).as_deref() == Some(x) { return; }
        match fs::OpenOptions::new().write(true).truncate(true).open(self.chemin(c)).and_then(|mut f| io::Write::write_all(&mut f, x.as_bytes())) {
            Err(e) if e.kind() != io::ErrorKind::NotFound => eprintln!("<4>{c} : « {x} » refusé ({e})"), _ => {}
        }
    }
    fn garder(&mut self, c: &str) {
        if self.avant.iter().any(|a| a.cle == c) { return; }
        let Some(mut valeur) = self.lire(c) else { return }; let mut chemin = c.to_string();
        // Le noyau remet à zéro celui des deux qui ne sert pas : c'est l'autre qu'il faudra remettre
        if valeur == "0" && c.contains("vm/dirty_") && c.ends_with("_ratio") { chemin = c.replace("_ratio", "_bytes"); let Some(x) = self.lire(&chemin) else { return }; valeur = x; }
        self.avant.push(Avant { cle: c.into(), chemin, valeur });
    }
    fn remettre(&mut self, sauf: &[Voulu]) {
        let (gardes, finis): (Vec<Avant>, Vec<Avant>) = std::mem::take(&mut self.avant).into_iter().partition(|a| sauf.iter().any(|(c, _)| *c == a.cle));
        self.avant = gardes; for a in finis { self.ecrire(&a.chemin, &a.valeur); }
    }
    fn memoriser(&self) {
        let Some(f) = &self.memoire else { return };
        let t: String = self.avant.iter().map(|a| format!("{}\t{}\t{}\n", a.cle, a.chemin, a.valeur)).collect();
        if let Err(e) = remplacer(f, &t) { eprintln!("<4>valeurs d'avant non gardées ({e})"); }
    }

    /// Passe au profil : remet ce que le précédent avait changé et que celui-ci ne règle pas, puis écrit le reste.
    pub fn appliquer(&mut self, p: Profil, batterie: bool) {
        let plan = self.plan(p, batterie); self.remettre(&plan);
        for (c, _) in &plan { self.garder(c); }
        self.memoriser();                    // avant d'écrire : un plantage au milieu ne perd rien
        for (c, x) in &plan { self.ecrire(c, x); }
    }
    /// Un matériel vient d'arriver (disque, son, écran) : le régler aussi, sans toucher au reste.
    pub fn completer(&mut self, p: Profil, batterie: bool) -> usize {
        let presents: Vec<Avant> = self.avant.iter().filter(|a| self.existe(&a.cle)).cloned().collect(); self.avant = presents;
        let neufs: Vec<Voulu> = self.plan(p, batterie).into_iter().filter(|(c, _)| !self.avant.iter().any(|a| a.cle == *c)).collect();
        for (c, _) in &neufs { self.garder(c); }
        if !neufs.is_empty() { self.memoriser(); }
        for (c, x) in &neufs { self.ecrire(c, x); } neufs.len()
    }
    /// L'état d'avant, au complet.
    pub fn rendre(&mut self) { self.remettre(&[]); if let Some(f) = &self.memoire { let _ = fs::remove_file(f); } }

    /// Pourquoi le PC va moins vite que demandé, dans les mots de l'interface ; vide si tout va bien.
    pub fn degrade(&self, p: Profil) -> &'static str {
        if self.lire(GENOUX).as_deref() == Some("1") { "lap-detected" }
        // En économie, c'est nous qui coupons le turbo : ce n'est pas une surchauffe
        else if p != Economie && self.lire(SANS_TURBO).as_deref() == Some("1") { "high-operating-temperature" }
        else { "" }
    }
}

fn au_moins(actuel: &str, m: u64) -> String { actuel.parse::<u64>().map_or(m, |a| a.max(m)).to_string() }
/// Écrit un fichier en entier ou pas du tout.
pub fn remplacer(f: &Path, t: &str) -> io::Result<()> { let n = f.with_extension("neuf"); fs::write(&n, t)?; fs::rename(n, f) }

#[cfg(test)]
#[path = "essais.rs"]
mod essais;

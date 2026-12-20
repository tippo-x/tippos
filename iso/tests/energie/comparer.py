#!/usr/bin/env python3
"""Le vrai tuned et notre service règlent les mêmes faux PC : les deux /sys doivent finir pareils, puis revenir au point de départ.
  comparer.py <programme tippos-energie>      en root dans un conteneur privilégié de l'image TippOS (les réglages /proc/sys, eux, sont ceux du vrai noyau)
Montre aussi les profils que power-profiles-daemon propose sur ces mêmes PC (si /ppd existe)."""
import os, shutil, subprocess, sys, time
ENERGIE = sys.argv[1]; FAUX = "/tmp/faux"; EPB = {"0": "performance", "4": "balance-performance", "6": "normal", "8": "balance-power", "15": "power", "powersave": "power"}
PROFILS = {"power-saver": "powersave-bazzite", "power-saver batterie": "powersave-battery-bazzite", "balanced": "balanced-bazzite", "balanced batterie": "balanced-battery-bazzite", "performance": "throughput-performance-bazzite"}
NOYAU = ["vm/dirty_ratio", "vm/dirty_bytes", "vm/dirty_background_ratio", "vm/dirty_background_bytes", "vm/swappiness", "vm/dirty_writeback_centisecs", "kernel/nmi_watchdog", "net/core/somaxconn"]

class Sys:
    def __init__(s, racine): s.r = racine; shutil.rmtree(racine, ignore_errors=True); [os.makedirs(f"{racine}/{d}") for d in ("bus", "class", "devices/virtual", "module", "firmware/acpi", "block", "fs/cgroup", "kernel")]
    def f(s, c, x): p = f"{s.r}/{c}"; os.makedirs(os.path.dirname(p), exist_ok=True); open(p, "w").write(x + "\n")
    def l(s, c, vers): p = f"{s.r}/{c}"; os.makedirs(os.path.dirname(p), exist_ok=True); os.path.lexists(p) or os.symlink(os.path.relpath(f"{s.r}/{vers}", os.path.realpath(os.path.dirname(p))), p)
    def appareil(s, c, genre, sous, uevent="", pilote=None, **a):
        """Un appareil comme le noyau les range : uevent, lien « subsystem », et un lien depuis son bus ou sa classe."""
        n = os.path.basename(c); s.f(f"{c}/uevent", uevent); os.makedirs(f"{s.r}/{genre}/{sous}", exist_ok=True); s.l(f"{c}/subsystem", f"{genre}/{sous}"); s.l(f"{genre}/{sous}/{'devices/' if genre == 'bus' else ''}{n}", c)
        if pilote: os.makedirs(f"{s.r}/bus/{sous}/drivers/{pilote}", exist_ok=True); s.l(f"{c}/driver", f"bus/{sous}/drivers/{pilote}")
        for k, v in a.items(): s.f(f"{c}/{k.replace('__', '/')}", v)
        if "/" in c and genre == "class": s.l(f"{c}/device", os.path.dirname(os.path.dirname(c)))
    def cpu(s, n, epb=None, **politique):
        s.f("devices/system/cpu/online", f"0-{n - 1}"); s.f("devices/system/cpu/possible", f"0-{n - 1}"); s.f("devices/system/cpu/present", f"0-{n - 1}")
        for i in range(n):
            c = f"devices/system/cpu/cpu{i}"; s.appareil(c, "bus", "cpu", f"DRIVER=processor"); i and s.f(f"{c}/online", "1"); epb and s.f(f"{c}/power/energy_perf_bias", epb)
            for k, v in politique.items(): s.f(f"devices/system/cpu/cpufreq/policy{i}/{k}", v)
            if politique: s.l(f"{c}/cpufreq", f"devices/system/cpu/cpufreq/policy{i}")
    def disques(s):
        pci = "devices/pci0000:00"; s.f(f"{pci}/uevent", "")
        a = f"{pci}/0000:00:17.0"; s.appareil(a, "bus", "pci", "DRIVER=ahci", "ahci")
        for h, port in (("host0", "0"), ("host1", "40000")):
            s.appareil(f"{a}/{h}", "bus", "scsi", "DEVTYPE=scsi_host"); s.appareil(f"{a}/{h}/scsi_host/{h}", "class", "scsi_host", "", link_power_management_policy="max_performance", ahci_port_cmd=port)
        d = f"{a}/host0/target0:0:0"; s.appareil(d, "bus", "scsi", "DEVTYPE=scsi_target"); s.appareil(f"{d}/0:0:0:0", "bus", "scsi", "DEVTYPE=scsi_device\nDRIVER=sd", "sd")
        n = f"{pci}/0000:00:1d.0"; s.appareil(n, "bus", "pci", "DRIVER=nvme", "nvme"); s.appareil(f"{n}/nvme/nvme0", "class", "nvme", "MAJOR=240\nMINOR=0\nDEVNAME=nvme0")
        for c, nom, m, ra, r in ((f"{d}/0:0:0:0/block/sda", "sda", "8\nMINOR=0", "128", "0"), (f"{d}/0:0:0:0/block/sdb", "sdb", "8\nMINOR=16", "128", "1"), (f"{n}/nvme/nvme0/nvme0n1", "nvme0n1", "259\nMINOR=0", "8192", "0"), ("devices/virtual/block/zram0", "zram0", "252\nMINOR=0", "128", "0")):
            s.appareil(c, "class", "block", f"MAJOR={m}\nDEVNAME={nom}\nDEVTYPE=disk", removable=r, queue__read_ahead_kb=ra, queue__scheduler="[none] kyber"); s.l(f"block/{nom}", c)
            if nom == "zram0": os.remove(f"{s.r}/{c}/device")
            elif nom == "nvme0n1": os.remove(f"{s.r}/{c}/device"); s.l(f"{c}/device", f"{n}/nvme/nvme0")
    def son(s):
        a = "devices/pci0000:00/0000:00:1f.3"; s.appareil(a, "bus", "pci", "DRIVER=snd_hda_intel", "snd_hda_intel"); s.appareil(f"{a}/sound/card0", "class", "sound", "", id="PCH"); s.f("module/snd_hda_intel/parameters/power_save", "1"); s.f("module/snd_hda_intel/parameters/power_save_controller", "Y")
    def carte(s, panneau):
        a = "devices/pci0000:00/0000:00:08.1"; s.appareil(a, "bus", "pci", "DRIVER=amdgpu", "amdgpu", power_dpm_force_performance_level="auto", power_dpm_state="performance"); s.appareil(f"{a}/drm/card1", "class", "drm", "MAJOR=226\nMINOR=1\nDEVNAME=dri/card1\nDEVTYPE=drm_minor")
        e = f"{a}/drm/card1/card1-eDP-1"; s.appareil(e, "class", "drm", "DEVTYPE=drm_connector", status="connected"); os.remove(f"{s.r}/{e}/device"); s.l(f"{e}/device", f"{a}/drm/card1"); s.appareil(f"{a}/drm/card1/card1-HDMI-A-1", "class", "drm", "DEVTYPE=drm_connector"); panneau and s.f(f"{e}/amdgpu/panel_power_savings", "0")
    def plateforme(s, choix): s.f("firmware/acpi/platform_profile", "balanced"); s.f("firmware/acpi/platform_profile_choices", choix)

EPP = dict(energy_performance_available_preferences="default performance balance_performance balance_power power", energy_performance_preference="balance_performance")
def intel_portable(s): s.cpu(4, "6", scaling_governor="powersave", scaling_available_governors="performance powersave", scaling_driver="intel_pstate", cpuinfo_min_freq="400000", scaling_min_freq="400000", **EPP); [s.f(f"devices/system/cpu/intel_pstate/{k}", v) for k, v in (("no_turbo", "0"), ("min_perf_pct", "8"), ("max_perf_pct", "100"), ("status", "active"))]; s.disques(); s.son(); s.plateforme("low-power balanced performance"); return "GenuineIntel", "epb hwp hwp_epp"
def intel_bureau(s): s.cpu(2, "6", scaling_governor="powersave", scaling_available_governors="performance powersave", scaling_driver="intel_pstate", **EPP); [s.f(f"devices/system/cpu/intel_pstate/{k}", v) for k, v in (("no_turbo", "0"), ("min_perf_pct", "20"), ("max_perf_pct", "100"), ("status", "active"))]; s.disques(); return "GenuineIntel", "epb hwp hwp_epp"
def amd_portable(s): s.cpu(4, scaling_governor="powersave", scaling_available_governors="performance powersave", scaling_driver="amd-pstate-epp", boost="1", cpuinfo_min_freq="400000", amd_pstate_lowest_nonlinear_freq="1100000", scaling_min_freq="1100000", **EPP); s.f("devices/system/cpu/amd_pstate/status", "active"); s.disques(); s.son(); s.carte(True); s.plateforme("quiet balanced performance"); return "AuthenticAMD", "cppc"
def amd_ancien(s): s.cpu(4, scaling_governor="schedutil", scaling_available_governors="conservative ondemand userspace powersave performance schedutil", scaling_driver="acpi-cpufreq", boost="1"); s.disques(); s.carte(False); return "AuthenticAMD", "cpb"
def sans_cpufreq(s): s.cpu(2); s.disques(); return "AuthenticAMD", "hypervisor"

def noyau(valeurs=None):
    if valeurs:          # le « ratio » et les « octets » s'annulent : écrire celui qui sert
        for c, x in valeurs.items():
            if "dirty_" in c and x == "0": continue
            try: open(f"/proc/sys/{c}", "w").write(x)
            except OSError: pass
    return {c: open(f"/proc/sys/{c}").read().strip() for c in NOYAU}
def photo():
    v = {"/proc/sys/" + c: x for c, x in noyau().items()}
    for d, _, fs in os.walk(FAUX):
        for f in fs:
            p = f"{d}/{f}"
            if os.path.islink(p): continue
            x = open(p).read().strip(); v[p[len(FAUX):]] = EPB.get(x, x) if f == "energy_perf_bias" else {"Y": "1"}.get(x, x) if f == "power_save_controller" else x
    return v
def ecarts(a, b): return {c: (a.get(c), b.get(c)) for c in sorted(a | b) if a.get(c) != b.get(c)}
def isole(commande, **k):
    """La commande voit le faux /sys et un faux processeur ; le reste de la machine est le vrai."""
    return subprocess.Popen(["unshare", "-m", "sh", "-c", f'mount --rbind {FAUX} /sys && mount --bind /tmp/cpuinfo /proc/cpuinfo && exec "$@"', "-", *commande], env=os.environ | {"SYSTEMD_DEVICE_VERIFY_SYSFS": "0"}, text=True, **k)
def prendre(pc, base):
    noyau(base); s = Sys(FAUX); marque, options = pc(s); open("/tmp/cpuinfo", "w").write("".join(f"processor\t: {i}\nvendor_id\t: {marque}\nflags\t\t: fpu tsc {options}\n\n" for i in range(4))); return photo()
def tuned(profil):
    p = isole(["/usr/sbin/tuned", "--no-dbus", "-p", profil], stdout=open("/tmp/tuned.log", "w"), stderr=subprocess.STDOUT)
    stable = None
    for _ in range(40):
        time.sleep(.5); n = photo()
        if n == stable and "static tuning from profile" in open("/tmp/tuned.log").read() + (open("/var/log/tuned/tuned.log").read() if os.path.exists("/var/log/tuned/tuned.log") else ""): break
        stable = n
    time.sleep(1); r = photo(); subprocess.run(["pkill", "-TERM", "-f", "tuned --no-dbus"]); p.wait(30); return r, photo()
def nous(profil):
    p = isole([ENERGIE, "essai", *profil.split(), "/"], stdin=subprocess.PIPE, stdout=subprocess.PIPE); assert p.stdout.readline() == "réglé\n"; r = photo(); p.communicate("\n"); return r, photo()

base = noyau(); rate = 0; subprocess.run(["sysctl", "-q", "-w", "vm.dirty_background_bytes=67108864"]); base = noyau()
for pc in (intel_portable, intel_bureau, amd_portable, amd_ancien, sans_cpufreq):
    for profil, vrai in PROFILS.items():
        open("/var/log/tuned/tuned.log", "w").close() if os.path.isdir("/var/log/tuned") else None
        depart = prendre(pc, base); t, t_fin = tuned(vrai); prendre(pc, base); n, n_fin = nous(profil); change = ecarts(depart, t)
        d, retour_t, retour_n = ecarts(t, n), ecarts(depart, t_fin), ecarts(depart, n_fin); rate += bool(d) or bool(retour_n)
        print(f"── {pc.__name__}, {profil} : tuned change {len(change)} réglages ; {'IDENTIQUE' if not d else 'DIFFÉRENT (tuned, nous) : ' + str(d)} ; retour complet : {'oui' if not retour_n else retour_n} (tuned : {'oui' if not retour_t else retour_t})", flush=True)
        if profil in ("power-saver batterie", "balanced", "performance"): print("   " + " ; ".join(f"{c.replace('/sys/devices/system/cpu', 'cpu')} {a}→{b}" for c, (a, b) in change.items() if not any(f"{x}" in c for x in ("cpu1", "cpu2", "cpu3", "policy1", "policy2", "policy3"))))
    if os.path.exists("/ppd"):
        prendre(pc, base)
        p = subprocess.Popen(["/ppd/usr/libexec/power-profiles-daemon", "-v"], env=os.environ | {"UMOCKDEV_DIR": "/tmp/mock"}, stdout=open("/tmp/ppd.log", "w"), stderr=subprocess.STDOUT) if (os.path.lexists("/tmp/mock/sys") or (os.makedirs("/tmp/mock", exist_ok=True), os.symlink(FAUX, "/tmp/mock/sys"))) else None
        time.sleep(2); r = subprocess.run("busctl --json=short get-property net.hadess.PowerProfiles /net/hadess/PowerProfiles net.hadess.PowerProfiles Profiles", shell=True, capture_output=True, text=True); import json
        try: print("   power-profiles-daemon propose :", [(x["Profile"]["data"], x.get("CpuDriver", {}).get("data"), x.get("PlatformDriver", {}).get("data")) for x in json.loads(r.stdout)["data"]], flush=True)
        except Exception: print("   power-profiles-daemon :", r.stderr, open("/tmp/ppd.log").read()[-600:])
        a = photo(); subprocess.run(["busctl", "set-property", "net.hadess.PowerProfiles", "/net/hadess/PowerProfiles", "net.hadess.PowerProfiles", "ActiveProfile", "s", "power-saver"]); time.sleep(.5); b = photo(); print("   PPD, économie :", {c: v for c, v in ecarts(prendre(pc, base), b).items() if "cpu1" not in c and "cpu2" not in c and "cpu3" not in c and "policy1" not in c and "policy2" not in c and "policy3" not in c}); p.terminate(); p.wait()
noyau(base); print(open("/tmp/tuned.log").read()[-1500:]) if rate else None; sys.exit(bool(rate))

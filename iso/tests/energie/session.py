#!/usr/bin/env python3
"""Le service d'énergie dans une vraie session : tuned d'abord (avant), puis le nôtre (après), sur la même machine, puis le retour en arrière.
  session.py <disque.raw> <dossier de sortie> [demarrages]
« demarrages » : seulement les temps de démarrage et d'arrêt, trois fois chacun, en alternant les deux. Le disque contient l'image TippOS plus le programme, pas activé
Écrit mesures.md ; finit en échec si un contrôle rate."""
import os, re, statistics, subprocess, sys, time
ICI = os.path.dirname(os.path.abspath(__file__)); REGARD = f"{ICI}/../regard"; sys.path.insert(0, f"{ICI}/../../../essais"); os.environ["PATH"] = f"{REGARD}/machine:{os.environ['PATH']}"
from vm import VM, Echec, attendre
disque, sortie = sys.argv[1:3]; DEMARRAGES = sys.argv[3:] == ["demarrages"]; vm = VM("/tmp/energie", sortie); C = "essai"; lignes, rates = [], []
N = "net.hadess.PowerProfiles /net/hadess/PowerProfiles net.hadess.PowerProfiles"; U = "org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles"
def dire(t): lignes.append(t); print(t, flush=True)
def verifier(quoi, bon, vu=""): dire(f"- {'oui' if bon else '**NON**'} : {quoi}{f' ({vu})' if vu != '' else ''}"); bon or rates.append(quoi)
def session(c, d=30): return vm.sh(f"u=$(id -u {C}); runuser -u {C} -- env XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus {c}", d) or ""
def choisir(p): return session(f"systemd-run --user -q --collect --wait --pipe busctl set-property {N} ActiveProfile s {p} 2>&1")          # lancé par la session : pour polkit, c'est l'utilisateur devant l'écran
def profil(n=N): return (vm.sh(f"busctl get-property {n} ActiveProfile", 10) or "").removeprefix("s ").strip('"')
def devenir(p, d=12):
    try: attendre(lambda: profil() == p, d, p, .3); return True
    except Echec: return False
ETAT = r"""for f in /proc/sys/vm/dirty_* /proc/sys/vm/swappiness /proc/sys/kernel/nmi_watchdog /proc/sys/net/core/somaxconn /sys/block/*/queue/read_ahead_kb /sys/class/scsi_host/*/link_power_management_policy /sys/module/snd_hda_intel/parameters/power_save* /sys/devices/system/cpu/cpufreq/*/{scaling_governor,energy_performance_preference,boost} /sys/devices/system/cpu/cpu*/power/energy_perf_bias /sys/devices/system/cpu/intel_pstate/{no_turbo,min_perf_pct} /sys/firmware/acpi/platform_profile /sys/class/drm/card*/device/power_dpm_force_performance_level; do [ -e $f ] && echo "$f=$(cat $f 2>/dev/null)"; done; true"""
def etat(): return dict(l.split("=", 1) for l in vm.sh(ETAT, 20).splitlines() if "=" in l and "dirtytime" not in l)
def ecarts(a, b): return {c: (a.get(c), b.get(c)) for c in sorted(a | b) if a.get(c) != b.get(c)}
def pret(activer_avant=None):
    attendre(lambda: vm.sh("echo oui", 5) == "oui", 240, "démarrage"); attendre(lambda: "wayland" in (vm.sh(f"for i in $(loginctl list-sessions --no-legend | awk '$3==\"{C}\"{{print $1}}'); do loginctl show-session $i -p Type --value; done", 10) or ""), 240, "session")
    attendre(lambda: int(re.sub(r"\D", "", session("timeout 5 qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(panels().length)'", 10)) or 0) >= 2, 240, "barre et Dock", 2); attendre(lambda: not vm.sh("pgrep -x ksplashqml", 10), 120, "écran d'attente", 1)
MESURE = r"""P="$(systemctl show -p MainPID --value %s | sort -u | tr '\n' ' ')"; for p in $P; do [ "$p" = 0 ] && continue; echo "$(tr '\0' ' ' < /proc/$p/cmdline | cut -c1-60) | $(awk '/^Pss:/{print $2}' /proc/$p/smaps_rollup) | $(awk '/^Rss:/{print $2}' /proc/$p/smaps_rollup) | $(ls /proc/$p/task | wc -l)"; done
r() { for p in $P; do cat /proc/$p/task/*/status 2>/dev/null; done | awk '/ctxt/{n+=$2} END{print n+0}'; }; c() { for p in $P; do cut -d' ' -f14,15 /proc/$p/stat; done | awk '{n+=$1+$2} END{print n+0}'; }; a=$(r); d=$(c); sleep 60; echo "reveils $(( $(r) - a )) tics $(( $(c) - d ))" """
def mesurer(nom, unites):
    t = vm.sh(MESURE % unites, 90); pss = 0
    for l in t.splitlines():
        if "|" in l: c, p, r, f = [x.strip() for x in l.split("|")]; pss += int(p); dire(f"| {nom} : `{c}` | {int(p) / 1024:.1f} Mo | {int(r) / 1024:.1f} Mo | {f} |")
    g = re.search(r"reveils (\d+) tics (\d+)", t); dire(f"| **{nom}, total** | **{pss / 1024:.1f} Mo** | réveils en 60 s : {g[1]} | processeur : {int(g[2]) * 10} ms |"); return pss
def demarrage(nom, unites): dire(f"- {nom} : {(vm.sh('systemd-analyze time | head -1', 20) or '').strip()} ; " + " ; ".join(vm.sh(f"systemctl show {u} -p Id -p ExecMainStartTimestampMonotonic -p ActiveEnterTimestampMonotonic --value | tr '\\n' ' '", 10) or "" for u in unites)); dire("- mémoire libre (Mo) : " + (vm.sh("free -m | awk '/Mem/{print \"utilisée \" $3 \", disponible \" $7}'") or ""))
def trois(nom):
    r = {}
    for p in ("power-saver", "performance", "balanced"): choisir(p); verifier(f"{nom} : {p} choisi depuis la session", devenir(p)); time.sleep(3); r[p] = etat()
    return r
def redemarrer(): b = vm.sh("cat /proc/sys/kernel/random/boot_id"); vm.envoyer("sync; systemctl reboot"); attendre(lambda: (x := vm.sh("cat /proc/sys/kernel/random/boot_id", 5)) and x != b, 240, "redémarrage"); pret()

def eteindre():
    """Arrêt complet, comme par le menu ; rend sa durée."""
    t = time.monotonic(); vm.sh("sync"); propre = vm.arreter(); d = time.monotonic() - t; verifier("le PC s'éteint tout seul", propre, f"{d:.1f} s"); return d
def allumer(): vm.demarrer([(disque, "Disque")], ram="10G"); pret()
def arret_precedent(quoi):
    """Ce que le journal du démarrage d'avant dit de l'arrêt de notre service."""
    j = vm.sh("journalctl -b -1 -u tippos-energie --no-pager -o short-monotonic | tail -4", 20) or ""; g = re.findall(r"(?m)^\[ *([\d.]+)\]", j)
    verifier(f"{quoi} : service arrêté proprement", "Deactivated successfully" in j and "Stopped tippos-energie" in j and not re.search("timed out|SIGKILL|Failed", j), f"{(float(g[-1]) - float(g[-3])) * 1000:.0f} ms" if len(g) > 2 else j)
def demarrages():
    unite = {"tuned": "tuned-ppd", "tippos-energie": "tippos-energie"}; m = {q: {"total": [], "graphical.target": [], "bureau": [], "profils prêts": [], "arrêt": []} for q in unite}; actuel = None
    for q in ("tuned", "tippos-energie", "tippos-energie", "tuned", "tuned", "tippos-energie"):
        vm.sh(f"systemctl --no-reload {'enable' if q == 'tippos-energie' else 'disable'} tippos-energie", 30); d = eteindre(); actuel and m[actuel]["arrêt"].append(d); allumer(); actuel = q
        attendre(lambda: vm.sh(f"systemctl is-active {unite[q]}", 5) == "active", 240, unite[q]); attendre(lambda: "Startup finished" in (vm.sh("systemd-analyze time 2>&1", 10) or ""), 240, "fin du démarrage"); time.sleep(5)
        verifier(f"{q} seul en service", (vm.sh("pgrep -fc '[/]usr/sbin/tuned'") != "0") == (q == "tuned") and (vm.sh("pgrep -fc '[/]usr/libexec/tippos/energie'") != "0") != (q == "tuned"))
        t = vm.sh("systemd-analyze time | head -1"); dire(f"- {q} : {t}"); g = re.search(r"= (?:(\d+)min )?([\d.]+)s", t); m[q]["total"].append(int(g[1] or 0) * 60 + float(g[2]))
        for k, c in (("graphical.target", "systemctl show graphical.target"), ("profils prêts", f"systemctl show {unite[q]}")): m[q][k].append(int(vm.sh(f"{c} -p ActiveEnterTimestampMonotonic --value")) / 1e6)
        m[q]["bureau"].append(int(re.sub(r"\D", "", session("systemctl --user show tippos-bureau-pret -p ActiveEnterTimestampMonotonic --value")) or 0) / 1e6)
        if q == "tippos-energie" and len(m[q]["total"]) == 2: arret_precedent("démarrage précédent")
    d = eteindre(); m[actuel]["arrêt"].append(d)
    dire("\n| Secondes | tuned (3 fois) | médiane | tippos-energie (3 fois) | médiane |\n|---|---|---|---|---|")
    for k in m["tuned"]: dire(f"| {k} | " + " | ".join(f"{' ; '.join(f'{x:.1f}' for x in m[q][k])} | {statistics.median(m[q][k]):.1f}" for q in m) + " |")

def tout():
    if subprocess.run(["iasl", "-p", "/tmp/energie/batterie", f"{REGARD}/batterie.dsl"], capture_output=True).returncode == 0: os.environ["REGARD_ACPI"] = "/tmp/energie/batterie.aml"
    vm.demarrer([(disque, "Disque")], ram="10G"); attendre(lambda: vm.sh("systemctl is-active plasmalogin", 5) == "active", 300, "écran de connexion")
    vm.sh(f"""systemctl stop uupd.timer 2>/dev/null; systemctl mask tippos-applis.service uupd.timer; mkdir -p /etc/plasmalogin.conf.d /etc/tippos; useradd -m -G wheel {C}; echo fr:oss > /etc/tippos/clavier; localectl set-locale LANG=fr_FR.UTF-8
printf '[Autologin]\\nUser={C}\\nSession=plasma.desktop\\n' > /etc/plasmalogin.conf.d/60-essai.conf; restorecon -R /etc/plasmalogin.conf.d /etc/tippos; mkdir -p /home/{C}/.config; chown -R {C}: /home/{C}""", 60)
    redemarrer()
    if DEMARRAGES: return demarrages()
    dire("## Avant : tuned et tuned-ppd\n"); verifier("notre service n'est pas activé dans l'image", vm.sh("systemctl is-enabled tippos-energie") == "disabled")
    attendre(lambda: vm.sh("systemctl is-active tuned-ppd", 5) == "active", 240, "tuned-ppd"); time.sleep(45); dire("\n| Programme | PSS | RSS | fils |\n|---|---|---|---|"); avant = mesurer("avant", "tuned tuned-ppd"); dire(""); demarrage("avant", ["tuned", "tuned-ppd"])
    t = trois("tuned"); vm.sh("systemctl stop tuned-ppd tuned", 60); time.sleep(2); repos = etat(); dire("- tuned règle sur cette machine : " + " ; ".join(f"{p} : {{{', '.join(f'{k.split('/')[-1]}={b}' for k, (a, b) in ecarts(repos, e).items())}}}" for p, e in t.items()))

    dire("\n## Après : tippos-energie\n"); dire("```\n" + (vm.sh("systemctl enable tippos-energie 2>&1; systemctl daemon-reload; readlink -f /etc/systemd/system/tuned-ppd.service /etc/systemd/system/tuned.service") or "") + "\n```"); vm.sh("systemctl restart tippos-energie", 40)
    if vm.sh("systemctl is-active tippos-energie") != "active":          # l'enfermement refusé par SELinux : essayer sans, et le dire
        dire("```\n" + vm.sh("journalctl -b --no-pager -o cat | grep -iE 'avc.*energie|energie.*(failed|denied)' | head -8") + "\n```"); verifier("enfermement accepté par SELinux", False)
        vm.sh("mkdir -p /etc/systemd/system/tippos-energie.service.d; printf '[Service]\nProtectKernelTunables=no\nReadWritePaths=\n' > /etc/systemd/system/tippos-energie.service.d/essai.conf; systemctl daemon-reload")
    redemarrer(); time.sleep(75)
    verifier("service actif, tuned absent", vm.sh("systemctl is-active tippos-energie; pgrep -fc '[t]uned'") == "active\n0", vm.sh("systemctl is-active tippos-energie; pgrep -af '[t]uned'")); verifier("profil choisi sous tuned repris", profil() == "balanced", profil())
    dire("\n| Programme | PSS | RSS | fils |\n|---|---|---|---|"); apres = mesurer("après", "tippos-energie"); dire(""); demarrage("après", ["tippos-energie"]); verifier("au moins dix fois moins de mémoire", apres * 10 <= avant, f"{avant / 1024:.1f} → {apres / 1024:.1f} Mo")
    n = trois("tippos-energie")
    for p in t: d = ecarts(t[p], n[p]); verifier(f"{p} : mêmes réglages que tuned sur le vrai noyau", not d, d or f"{len(ecarts(repos, n[p]))} réglages")
    verifier("les deux interfaces répondent", profil(U) == profil(N) == "balanced"); verifier("propriétés", "performance" in (g := vm.sh(f"busctl get-property {N} Profiles ActiveProfileHolds PerformanceDegraded Version Actions")), g.replace("\n", " ; "))
    verifier("PowerDevil voit les profils", "performance" in (g := session("busctl --user call org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/PowerProfile org.kde.Solid.PowerManagement.Actions.PowerProfile profileChoices")), g)

    dire("\n### À la souris\n")
    def clic(x, y): vm.clic(x, y); time.sleep(.2)
    time.sleep(2); clic(1607, 17); time.sleep(2); vm.capture("panneau-batterie")
    for x, p in ((1547, "power-saver"), (1756, "performance"), (1652, "balanced")): clic(x, 289); verifier(f"panneau batterie → {p}", devenir(p)); time.sleep(1.5); vm.capture(f"panneau-{p}")
    vm.touche("esc"); time.sleep(1); clic(1740, 17); time.sleep(2.5); clic(1582, 218); verifier("centre de contrôle, Performances → oui", devenir("performance")); time.sleep(2); vm.capture("controle-performances"); clic(1582, 218); verifier("centre de contrôle, Performances → non", devenir("balanced")); vm.touche("esc")

    dire("\n### Droits, demandes des applis, pannes\n")
    r = vm.sh(f"runuser -u nobody -- busctl set-property {N} ActiveProfile s performance 2>&1"); verifier("refusé hors de la session", profil() == "balanced" and ("uthoriz" in r or "denied" in r), r)
    r = choisir("turbo"); verifier("profil inconnu refusé", "Invalid profile" in r, r)
    tenir = "import dbus, time, sys; b = dbus.SystemBus(); i = dbus.Interface(b.get_object('%s', '%s'), '%s'); c = [i.HoldProfile(p, 'essai', 'org.tippos.essai') for p in sys.argv[2:]]; print(c, flush=True); time.sleep(float(sys.argv[1])); [i.ReleaseProfile(x) for x in c]"
    vm.sh("cat > /tmp/tenir.py <<'X'\n" + tenir % ("net.hadess.PowerProfiles", "/net/hadess/PowerProfiles", "net.hadess.PowerProfiles") + "\nX\nchmod 644 /tmp/tenir.py"); moniteur = "systemd-run -q --unit=oreille sh -c 'busctl monitor --match=\"type=signal,path=/net/hadess/PowerProfiles\" > /tmp/signaux 2>&1'"; vm.sh(moniteur)
    session("systemd-run --user -q --collect --unit=tenir python3 /tmp/tenir.py 6 performance"); verifier("HoldProfile performance", devenir("performance", 5)); verifier("ActiveProfileHolds", "org.tippos.essai" in (g := vm.sh(f"busctl get-property {N} ActiveProfileHolds")), g); verifier("ReleaseProfile : retour à l'équilibré", devenir("balanced"))
    session("systemd-run --user -q --collect --unit=tenir2 python3 /tmp/tenir.py 60 performance power-saver"); verifier("deux demandes : l'économie l'emporte", devenir("power-saver", 5)); session("systemctl --user kill -s KILL tenir2"); verifier("appli tuée : demande oubliée", devenir("balanced")); time.sleep(1)
    g = vm.sh("systemctl stop oreille; grep -oE 'Member=[A-Za-z]+' /tmp/signaux | sort | uniq -c | tr '\\n' ' '"); verifier("signaux envoyés", "ProfileReleased" in g and "PropertiesChanged" in g, g)
    choisir("performance"); devenir("performance"); p = vm.sh("systemctl show tippos-energie -p MainPID --value"); vm.sh("systemctl kill -s KILL tippos-energie"); time.sleep(3); verifier("relancé après un plantage, même profil", profil() == "performance" and vm.sh("systemctl show tippos-energie -p MainPID --value") != p)
    vm.sh("modprobe scsi_debug dev_size_mb=8 removable=0"); time.sleep(5); d = vm.sh("for b in /sys/block/sd*; do grep -q scsi_debug $b/device/model 2>/dev/null && cat $b/queue/read_ahead_kb; done"); dire(f"- disque branché en performance : lecture anticipée {d or 'non essayée (scsi_debug absent)'}"); vm.sh("modprobe -r scsi_debug")
    redemarrer(); time.sleep(20); verifier("profil gardé après un redémarrage", profil() == "performance", profil()); vm.sh("systemctl stop tippos-energie"); d = ecarts(repos, etat()); verifier("arrêt : état d'avant remis", not d, d or ""); vm.sh("systemctl start tippos-energie"); choisir("balanced")
    dire("```\n" + (vm.sh("systemd-analyze security --no-pager tippos-energie tuned-ppd 2>/dev/null | grep -E 'exposure'; journalctl -b -u tippos-energie --no-pager -o cat | tail -25; journalctl -b --no-pager -o cat | grep -iE 'avc.*(energie|tippos)' | head -5; systemctl --failed --no-legend") or "") + "\n```")

    dire("\n### Redémarrage et arrêt du PC, en Économie\n"); choisir("power-saver"); verifier("économie choisie", devenir("power-saver")); redemarrer(); arret_precedent("redémarrage"); time.sleep(10); verifier("économie gardée après le redémarrage", profil() == "power-saver", profil())
    eteindre(); allumer(); time.sleep(10); arret_precedent("extinction"); verifier("économie gardée après l'extinction", profil() == "power-saver", profil()); d = ecarts(t["power-saver"], etat()); verifier("réglages de l'économie en place", not d, d or "")
    choisir("balanced"); devenir("balanced")

    dire("\n## Retour en arrière\n"); dire("```\n" + (vm.sh("systemctl disable --now tippos-energie 2>&1; systemctl reset-failed tippos-energie; systemctl daemon-reload; systemctl start tuned tuned-ppd 2>&1", 60) or "") + "\n```"); print(vm.sh("systemctl status tuned-ppd --no-pager | head"), flush=True); dire("- sans redémarrer : " + ("oui" if '"tuned"' in (vm.sh(f"busctl get-property {N} Profiles", 20) or "") else "non, il faut redémarrer"))
    redemarrer(); attendre(lambda: vm.sh("systemctl is-active tuned-ppd", 5) == "active", 200, "tuned-ppd après redémarrage"); verifier("après un redémarrage aussi", '"tuned"' in (vm.sh(f"busctl get-property {N} Profiles", 20) or ""))

try: tout()
except Echec as e: rates.append(str(e)); dire(f"- **interrompu** : {e}"); vm.eteinte() or vm.capture("interrompu"); print(vm.sh("systemctl status tippos-energie tuned tuned-ppd --no-pager | head -60; journalctl -b -u tippos-energie --no-pager | tail -30") if not vm.eteinte() else "")
finally:
    if not vm.eteinte(): vm.p.kill()
dire(f"\n{'Tout est bon.' if not rates else 'À corriger : ' + ' ; '.join(rates)}"); open(f"{sortie}/mesures.md", "w").write("\n".join(lignes) + "\n"); sys.exit(bool(rates))

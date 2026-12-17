#!/usr/bin/env python3
"""Pèse TippOS au repos : la vraie session d'un compte neuf, dans une machine virtuelle (même disque que iso/tests/regard).
  mesure.py --disque tippos.raw --sortie mesures --mode releve|kwin|plasma [--tours 3] [--fin heure limite]
releve : trois démarrages, connexion au clavier comme une personne, puis tout est relevé 2 minutes après le bureau.
kwin, plasma : coût de chaque ajout, en l'enlevant (session neuve à chaque fois)."""
import argparse, base64, json, os, re, secrets, statistics, sys, time, traceback
ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, f"{ICI}/../../../essais")
from vm import VM, Echec, attendre
p = argparse.ArgumentParser(); p.add_argument("--disque", required=True); p.add_argument("--sortie", required=True); p.add_argument("--mode", default="releve"); p.add_argument("--tours", type=int, default=3); p.add_argument("--fin", type=float, default=time.time() + 3000); o = p.parse_args()
COMPTE, vm, R = "essai", VM("/tmp/poids", o.sortie), {}
PASSE = "".join(secrets.choice("bcdefghijklnoprstuvxy") for _ in range(10))          # touches à la même place en AZERTY et en QWERTY ; machine jetable
AUTO = "/etc/plasmalogin.conf.d/60-poids.conf"
PREPARER = f"""systemctl disable --now uupd.timer 2>/dev/null; mkdir -p /etc/plasmalogin.conf.d /etc/tippos /var/tmp/poids; chmod 755 /var/tmp/poids
useradd -m -G wheel -c 'Compte essai' {COMPTE}; echo '{COMPTE}:{PASSE}' | chpasswd; install -d -o {COMPTE} -g {COMPTE} /home/{COMPTE}/.local /home/{COMPTE}/.local/state /home/{COMPTE}/.local/state/tippos; install -o {COMPTE} -g {COMPTE} /dev/null /home/{COMPTE}/.local/state/tippos/bienvenue
echo fr:oss > /etc/tippos/clavier; ln -sf ../usr/share/zoneinfo/Europe/Paris /etc/localtime; localectl set-locale LANG=fr_FR.UTF-8
printf '[Autologin]\\nUser={COMPTE}\\nSession=plasma.desktop\\n' > {AUTO}; restorecon -R /etc/plasmalogin.conf.d /etc/tippos /etc/localtime /home/{COMPTE}; id {COMPTE}"""
def poser(chemin, texte): vm.sh(f"echo {base64.b64encode(texte.encode()).decode()} | base64 -d > {chemin}; chmod 755 {chemin}")
def dans_session(c, delai=30): return vm.sh(f"u=$(id -u {COMPTE}); runuser -u {COMPTE} -- env HOME=/home/{COMPTE} XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus WAYLAND_DISPLAY=wayland-0 {c}", delai)
def releve(*a, delai=420):
    r = vm.sh("python3 /var/tmp/poids/releve.py " + " ".join(map(str, a)), delai) or ""
    try: return json.loads(r[r.index("{"):])
    except ValueError: raise Echec(f"relevé illisible : {r[-400:]}")
def script(js): return dans_session(f"timeout 8 qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '{js}'", 12) or ""
def bureau_pret(delai=240):
    attendre(lambda: vm.sh(f"ls /run/user/$(id -u {COMPTE})/tippos-bureau-pret", 8) and not vm.sh("pgrep -x ksplashqml", 8), delai, "bureau", 1)
    attendre(lambda: int(re.sub(r"\D", "", script("print(panels().length)")) or 0) >= 2, 90, "barre et Dock", 1)
def demarre(avant=None): attendre(lambda: (b := vm.sh("cat /proc/sys/kernel/random/boot_id", 5)) and b != avant and vm.sh("systemctl is-active plasmalogin", 5) == "active", 300, "démarrage", 1)
def redemarrer(): a = vm.sh("cat /proc/sys/kernel/random/boot_id"); vm.sh("sync"); vm.envoyer("systemctl reboot"); demarre(a)
def ouverte(): return any(COMPTE in l for l in (vm.sh("loginctl list-sessions --no-legend", 8) or "").splitlines())
def garder(n, d): json.dump(d, open(f"{o.sortie}/{n}.json", "w"), ensure_ascii=False, indent=1)
def connexion(n):
    """Comme une personne : attend l'écran de connexion, tape le mot de passe."""
    attendre(lambda: vm.sh("pgrep -f plasma-login-greeter", 5), 90, "écran de connexion", 1); time.sleep(8); vm.capture(f"connexion-{n}")
    for _ in range(3):
        vm.clic(960, 700); time.sleep(1)
        for c in PASSE: vm.touche(c)
        t = vm.sh("cut -d' ' -f1 /proc/uptime"); vm.touche("ret")
        try: attendre(ouverte, 12, "ouverture", .5); return float(t)
        except Echec: vm.capture(f"connexion-{n}-ratee"); vm.touche("esc"); vm.touche("ctrl", "a")
    raise Echec("la connexion au clavier n'a pas marché")

def tout():
    vm.demarrer([(o.disque, "Disque")], ram="8G"); attendre(lambda: vm.sh("echo oui", 5) == "oui", 300, "démarrage du système"); demarre(); print(vm.sh(PREPARER, 60), flush=True)
    vm.discret = False; poser("/var/tmp/poids/releve.py", open(f"{ICI}/releve.py", encoding="utf-8").read()); vm.sh("systemctl restart plasmalogin", 60); bureau_pret(); print("bureau prêt", flush=True)
    try: attendre(lambda: vm.sh("cat /var/lib/tippos/applis", 5) in ("1", "2", "3"), 600, "applis de base", 3)
    except Echec as e: print(e, flush=True)
    time.sleep(20); modes[o.mode]()
def releve_mode():
    vm.sh(f"rm -f {AUTO}; systemctl --no-pager list-units 'app-flatpak*'")
    for n in range(1, o.tours + 1):
        redemarrer(); t = connexion(n); bureau_pret(); d = releve("etat", 120); d["entree"] = t; garder(f"releve-{n}", d); vm.capture(f"bureau-{n}"); R[f"releve-{n}"] = d
        print(f"── relevé {n} : {d['systeme']['utilise'] // 1024} Mo utilisés, processeur {d['cpu_pct']} %, {d['contextes_s']} réveils/s", flush=True)
    s = releve("scripts", delai=600); garder("scripts", s); R["scripts"] = s
def comparer(variantes, poser_variante, programme):
    m = {v: [] for v in variantes}
    for tour in range(o.tours):
        for v, x in variantes.items():
            if time.time() > o.fin: return m
            try: poser_variante(x); r = releve("court", 40, "plasmashell", "kwin_wayland", delai=90); m[v].append({k: (w["Pss"] if isinstance(w, dict) else w) for k, w in r.items()} | {"cpu": r.get(programme, {}).get("cpu_total")}); print(f"── {tour + 1} {v} : {m[v][-1]}", flush=True)
            except Echec as e: print(f"── {tour + 1} {v} : MANQUÉ, {e}", flush=True)
            garder(o.mode, m)
    return m
def kwin():
    V = {"tel quel": {}, "sans verre": {"glass": "false"}, "flou de KDE à la place": {"glass": "false", "blur": "true"}, "sans vue d'ensemble": {"tippos_vue": "false"}, "sans animations de fenêtres": {"tippos_fenetres": "false"}, "sans rangement": {"tippos_ranger": "false"},
         "sans lampe": {"magiclamp": "false"}, "Alt+Tab de KDE": {"LayoutName": "thumbnail_grid"}, "sans aucun ajout": {"glass": "false", "tippos_vue": "false", "tippos_fenetres": "false", "tippos_ranger": "false", "magiclamp": "false", "LayoutName": "thumbnail_grid"}}
    def poser_v(x):
        vm.sh("systemctl stop plasmalogin; sleep 2; loginctl terminate-user essai; sleep 3", 60); vm.sh(f"rm -f /home/{COMPTE}/.config/kwinrc; printf '%s\\n' '[Plugins]' {' '.join(f'{k}Enabled={v}' for k, v in x.items() if k != 'LayoutName')} '[TabBox]' {'LayoutName=' + x['LayoutName'] if 'LayoutName' in x else ''} > /home/{COMPTE}/.config/kwinrc; chown {COMPTE}: /home/{COMPTE}/.config/kwinrc; rm -f /run/user/*/tippos-bureau-pret; systemctl start plasmalogin", 60); bureau_pret()
    R["kwin"] = comparer(V, poser_v, "kwin_wayland")
def plasma():
    f = f"/home/{COMPTE}/.config/plasma-org.kde.plasma.desktop-appletsrc"; vm.sh(f"cp -p {f} /var/tmp/poids/applets")
    enlever = lambda w: f'panels().forEach(function(p){{p.widgets("{w}").forEach(function(x){{x.remove()}})}})'
    V = {"tel quel": "", "sans menu T": enlever("org.tippos.menu"), "sans menu des applis": enlever("org.tippos.launcher"), "sans centre de contrôle": enlever("org.tippos.controle"), "sans horloge": enlever("org.tippos.horloge"), "sans zone d'icônes": enlever("org.kde.plasma.systemtray"),
         "sans icônes du Dock": enlever("org.kde.plasma.icontasks"), "fond uni": 'desktops().forEach(function(d){d.wallpaperPlugin="org.kde.color"})', "horloge de KDE": enlever("org.tippos.horloge") + ';panels()[0].addWidget("org.kde.plasma.digitalclock")'}
    def poser_v(x):
        dans_session("systemctl --user stop plasma-plasmashell"); vm.sh(f"cp -p /var/tmp/poids/applets {f}"); dans_session("systemctl --user start plasma-plasmashell"); attendre(lambda: int(re.sub(r"\D", "", script("print(panels().length)")) or 0) >= 2, 90, "barre et Dock", 1); time.sleep(4)
        if x: script(x); time.sleep(6)
        dans_session("systemctl --user restart plasma-plasmashell"); attendre(lambda: int(re.sub(r"\D", "", script("print(panels().length)")) or 0) >= 2, 90, "barre et Dock", 1)
    R["plasma"] = comparer(V, poser_v, "plasmashell")
modes = {"releve": releve_mode, "kwin": kwin, "plasma": plasma}

def bilan():
    L = []; med = statistics.median
    if rs := [R[k] for k in R if k.startswith("releve-")]:
        L += ["| Quoi | " + " | ".join(f"n° {i + 1}" for i in range(len(rs))) + " |", "|---" * (len(rs) + 1) + "|"]
        def ligne(n, f):
            try: L.append(f"| {n} | " + " | ".join(str(f(d)) for d in rs) + " |")
            except (KeyError, IndexError, ValueError, TypeError) as e: L.append(f"| {n} | {e!r} |")
        u = lambda d, n: next(x for x in d["unites_session"] if x["Id"] == n); s = lambda v: int(v) / 1e6
        ligne("Mémoire utilisée (Mo)", lambda d: d["systeme"]["utilise"] // 1024); ligne("Somme des programmes, PSS (Mo)", lambda d: d["pss_total"] // 1024); ligne("Programmes", lambda d: len(d["processus"]))
        ligne("Processeur (%)", lambda d: d["cpu_pct"]); ligne("Réveils par seconde", lambda d: d["contextes_s"]); ligne("Disque lu depuis l'allumage (Mo)", lambda d: d["systeme"]["lus_Mo"])
        ligne("Entrée → KWin lancé (s)", lambda d: round(s(u(d, "plasma-kwin_wayland.service")["ExecMainStartTimestampMonotonic"]) - d["entree"], 2)); ligne("→ KWin prêt", lambda d: round(s(u(d, "plasma-kwin_wayland.service")["ActiveEnterTimestampMonotonic"]) - d["entree"], 2))
        ligne("→ plasmashell lancé", lambda d: round(s(u(d, "plasma-plasmashell.service")["ExecMainStartTimestampMonotonic"]) - d["entree"], 2)); ligne("→ plasmashell actif", lambda d: round(s(u(d, "plasma-plasmashell.service")["ActiveEnterTimestampMonotonic"]) - d["entree"], 2))
        ligne("→ écran d'attente parti", lambda d: round(s(u(d, "plasma-ksplash.service")["ExecMainExitTimestampMonotonic"]) - d["entree"], 2))
        g = {}
        for d in rs:
            t = {}
            for q in d["processus"]: t.setdefault(q["nom"], [0, 0, 0, 0]); t[q["nom"]] = [a + b for a, b in zip(t[q["nom"]], (1, q["Pss"], q["cpu"], q["reveils"]))]
            for n, v in t.items(): g.setdefault(n, []).append(v)
        L += ["", "| Programme | Nombre | Mémoire (Mo) | Processeur (%) | Réveils/s |", "|---|---|---|---|---|"] + [f"| {n} | {v[0][0]} | {med(x[1] for x in v) / 1024:.1f} | {med(x[2] for x in v):.2f} | {med(x[3] for x in v):.1f} |" for n, v in sorted(g.items(), key=lambda x: -med(y[1] for y in x[1]))[:75]]
    if "scripts" in R: L += ["", "| Script | À froid (ms) | À chaud (ms) | Calcul (ms) | Mémoire (Mo) |", "|---|---|---|---|---|"] + [f"| {n} | {v['froid_ms']} | {v['chaud_ms']} | {v['calcul_ms']} | {(v['memoire_Ko'] or 0) // 1024} |" for n, v in R["scripts"].items()]
    for k in ("kwin", "plasma"):
        if k in R:
            q = "kwin_wayland" if k == "kwin" else "plasmashell"; v = {n: [x[q] / 1024 for x in l if q in x] for n, l in R[k].items()}; ref = med(v["tel quel"])
            L += ["", f"| Variante | {q} (Mo) | Écart | Calcul à l'ouverture (s) | Mesures |", "|---|---|---|---|---|"] + [f"| {n} | {med(l):.1f} | {med(l) - ref:+.1f} | {med([x['cpu'] for x in R[k][n]]):.1f} | {' '.join(f'{x:.0f}' for x in l)} |" for n, l in v.items() if l]
    t = "\n".join(L) + "\n"; open(f"{o.sortie}/bilan-{o.mode}.md", "w").write(t); print(t)
    if (f := os.environ.get("GITHUB_STEP_SUMMARY")): open(f, "a").write(t)
code = 0
try:
    tout()
except Echec as e: print(f"::error::{e}"); code = 1; vm.eteinte() or vm.capture("echec")
except Exception: traceback.print_exc(); code = 1
finally:
    try: bilan()
    except Exception: traceback.print_exc(); code = 1
    if not vm.eteinte(): vm.p.kill()
sys.exit(code)

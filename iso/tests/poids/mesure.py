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
        try: attendre(ouverte, 45, "ouverture", .5); return float(t)
        except Echec:
            open(f"{o.sortie}/echec-{n}.txt", "a").write((vm.sh("cut -d' ' -f1 /proc/uptime; systemctl list-jobs --no-pager; loginctl --no-pager; systemctl --failed --no-pager --no-legend; ls -la /run/nologin /run/systemd/userdb; journalctl -b --no-pager -o short-monotonic | grep -v audit | tail -n 500", 60) or "muet") + "\n═══\n"); vm.capture(f"connexion-{n}-ratee"); vm.touche("esc"); vm.touche("ctrl", "a")
    raise Echec("la connexion au clavier n'a pas marché")

def tout():
    vm.demarrer([(o.disque, "Disque")], ram="8G"); attendre(lambda: vm.sh("echo oui", 5) == "oui", 300, "démarrage du système"); demarre(); print(vm.sh(PREPARER, 60), flush=True)
    vm.discret = False; poser("/var/tmp/poids/releve.py", open(f"{ICI}/releve.py", encoding="utf-8").read()); vm.sh("systemctl restart plasmalogin", 60); bureau_pret(); print("bureau prêt", flush=True)
    try: attendre(lambda: vm.sh("cat /var/lib/tippos/applis", 5) in ("1", "2", "3"), 600, "applis de base", 3)
    except Echec as e: print(e, flush=True)
    time.sleep(20); modes[o.mode]()
LARGEUR, HAUTEUR = 1920, 1080
OUVERTURES = ("menu", "controle", "calendrier", "boutique", "fichiers", "reglages", "terminal", "jeux", "alt_tab", "vue")
LIBELLES = {"menu": "le menu (Win)", "controle": "le centre de contrôle", "calendrier": "le calendrier", "boutique": "la Boutique", "fichiers": "Fichiers", "reglages": "Réglages", "terminal": "le terminal", "jeux": "Jeux (appli TippOS)", "alt_tab": "Alt+Tab", "vue": "la vue d'ensemble (Win+W)"}
PROGRAMMES = {"boutique": "bazaar window", "fichiers": "dolphin --new-window /usr", "reglages": "systemsettings", "terminal": "konsole", "jeux": "tippos-jeux"}
if os.environ.get("OUV_ENV"): PROGRAMMES = {k: (f"env {os.environ['OUV_ENV']} {v}" if k in ("jeux", "reglages", "terminal") else v) for k, v in PROGRAMMES.items()}
def ouvertures():
    """Temps entre l'action et l'écran stable pour chaque ouverture : « vu » = l'écran a changé d'au moins 1 %, « stable » = dernier changement avant 2 s de calme (l'écran est
    pris toutes les ~0,2 s ; une petite roue qui tourne, moins de 0,08 % de l'écran, ne compte pas). À froid : première ouverture après la connexion ; à chaud : la deuxième."""
    import numpy as np
    def image(): l, h, b = vm.pixels(); return np.frombuffer(b, np.uint8).reshape(h, l, 3)[::4, ::4].astype(np.int16) if (l, h) == (LARGEUR, HAUTEUR) else None
    def evt(*e): vm.qmp("input-send-event", events=list(e))
    def touche(*k): vm.qmp("send-key", keys=[{"type": "qcode", "data": x} for x in k], **{"hold-time": 60})
    def alt(bas): evt({"type": "key", "data": {"down": bas, "key": {"type": "qcode", "data": "alt"}}})
    def lancer_appli(n): vm.envoyer(f"runuser -u {COMPTE} -- env HOME=/home/{COMPTE} XDG_RUNTIME_DIR=/run/user/$(id -u {COMPTE}) DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u {COMPTE})/bus WAYLAND_DISPLAY=wayland-0 systemd-run --user --collect --quiet --unit=ouv-{n} {PROGRAMMES[n]}")
    def clic():
        evt({"type": "abs", "data": {"axis": "x", "value": (LARGEUR - 45) * 32767 // (LARGEUR - 1)}}, {"type": "abs", "data": {"axis": "y", "value": 17 * 32767 // (HAUTEUR - 1)}}); time.sleep(.25)
        for bas in (True, False): evt({"type": "btn", "data": {"down": bas, "button": "left"}}); time.sleep(.1)
    def alt_tab(): alt(True); time.sleep(.08); touche("tab")
    ACTIONS = {"menu": lambda: touche("meta_l"), "controle": lambda: touche("meta_l", "q"), "calendrier": clic, "alt_tab": alt_tab, "vue": lambda: touche("meta_l", "z")}
    def arreter(n): dans_session(f"systemctl --user stop ouv-{n}", 20)
    def fermer(n):
        if n in ("fichiers", "terminal"): return                      # restent ouverts : Alt+Tab et la vue d'ensemble ont besoin de deux fenêtres
        if n in PROGRAMMES: arreter(n)
        elif n == "alt_tab": touche("esc"); alt(False)
        else: touche("esc")
    def une(n, maxi):
        b = None
        for _ in range(8):                                     # attendre un bureau calme avant de démarrer le chronomètre
            a = image(); time.sleep(1.2); b = image()
            if a is not None and b is not None and float((np.abs(a - b).max(2) > 12).mean()) < .0008: break
        if n == "boutique" and phase == "froid":                  # le catalogue est préparé en arrière-plan quelques minutes après la connexion : on le laisse finir
            try: attendre(lambda: vm.sh(f"ls /home/{COMPTE}/.cache/io.github.kolunmi.Bazaar/entry-cache", 8), 150, "catalogue de la Boutique préparé", 5)
            except Echec as e: print(f"── {e} : la Boutique part de zéro", flush=True)
        base = b if b is not None else a; t0 = time.monotonic(); lancer_appli(n) if n in PROGRAMMES else ACTIONS[n]()
        vu = dernier = None; prec = base; rempli = False
        while (t := time.monotonic() - t0) < maxi:
            i = image()
            if i is None: continue
            t = time.monotonic() - t0
            if vu is None and float((np.abs(i - base).max(2) > 12).mean()) > .01: vu = round(t, 2); dernier = t
            elif vu is not None and float((np.abs(i - prec).max(2) > 12).mean()) > .0008: dernier = t
            prec = i
            if n == "boutique" and not rempli and len(np.unique(i[48:220, 100:380].reshape(-1, 3), axis=0)) > 800: rempli = True; dernier = t
            if vu is not None and t - dernier > 2 and (rempli or n != "boutique"): break
        return {"vu": vu, "stable": round(dernier, 2) if dernier is not None else None}
    r = {n: {} for n in OUVERTURES}
    for phase in ("froid", "chaud"):
        for n in OUVERTURES:
            if time.time() > o.fin: return r
            if phase == "chaud" and n in ("fichiers", "terminal"): arreter(n); time.sleep(2)
            try: r[n][phase] = une(n, 130 if n == "boutique" and phase == "froid" else 60)
            except Echec as e: r[n][phase] = {"vu": None, "stable": None}; print(f"── ouverture {n} : {e}", flush=True)
            time.sleep(2); fermer(n); time.sleep(3 if n in PROGRAMMES else 1.5)
            print(f"── {phase} {n} : {r[n][phase]}", flush=True)
        for n in ("fichiers", "terminal"): arreter(n)
        time.sleep(3)
    return r
def boutique_mode():
    """Où va le temps de la Boutique : quand la fenêtre apparaît, quand le catalogue s'affiche (lancements successifs, avec et sans catalogue déjà préparé), journal de Bazaar."""
    import numpy as np
    vm.sh(f"rm -f {AUTO}"); redemarrer(); connexion(1); bureau_pret(); time.sleep(25); H = f"/home/{COMPTE}"
    print("aide :", dans_session("bazaar --help-all 2>&1 | head -40; ls /etc/xdg/autostart | grep -i baz; grep -l -i bazaar /usr/share/dbus-1/services/* /usr/share/applications/*.desktop 2>/dev/null; flatpak remotes --system -d | cut -c1-120", 30), flush=True)
    def couleurs(): l, h, b = vm.pixels(); return len(np.unique(np.frombuffer(b, np.uint8).reshape(h, l, 3)[190:880:3, 400:1520:3].reshape(-1, 3), axis=0)) if (l, h) == (1920, 1080) else 0
    def lancement(k):
        t0 = time.monotonic(); dans_session(f"systemd-run --user --collect --quiet --unit=diag-{k} -p StandardOutput=journal -p StandardError=journal -E G_MESSAGES_DEBUG=all bazaar window", 20); suite = []; fen = plein = c0 = None
        while time.monotonic() - t0 < 200:
            c = couleurs(); t = round(time.monotonic() - t0, 1); suite.append((t, c)); c0 = c0 or c
            if fen is None and abs(c - c0) > 200: fen = t
            if fen and plein is None and c > 3500 and abs(c - c0) > 200: plein = t
            if plein and t > plein + 3: break
        print(f"── lancement {k} : fenêtre à {fen} s, catalogue à {plein} s ; couleurs : {suite[::8]}", flush=True)
        print((dans_session(f"journalctl --user -u diag-{k} --no-pager -o short-monotonic | cut -d']' -f2- | grep -aiv 'portal setting\\|watch_\\|_g_io_module\\|dconf\\|argv\\|gvfs\\|Vulkan\\|MESA\\|radv\\|using fuse\\|px_\\|config-\\|Active config' | cut -c30-210 | head -60", 60) or "")[:7000], flush=True)
        print("cache :", vm.sh(f"du -sh {H}/.cache/io.github.kolunmi.Bazaar/* /var/lib/flatpak/appstream 2>&1 | head", 20), flush=True); vm.capture(f"boutique-{k}"); dans_session(f"systemctl --user stop diag-{k}", 20); time.sleep(4)
    poser("/var/tmp/poids/prechauffe", open(f"{ICI}/../../../system_files/usr/libexec/tippos/boutique-prechauffe", encoding="utf-8").read()) if os.path.exists(f"{ICI}/../../../system_files/usr/libexec/tippos/boutique-prechauffe") else None
    print("service dbus :", vm.sh("cat /usr/share/dbus-1/services/io.github.kolunmi.Bazaar.service; pgrep -ax bazaar"), flush=True)
    t0 = time.monotonic(); print("préchauffe :", dans_session("env TIPPOS_PRECHAUFFE_ATTENTE=1 /var/tmp/poids/prechauffe", 30), flush=True)
    for _ in range(40):
        time.sleep(5); n = dans_session("bash -c 'stat -c %s ~/.cache/io.github.kolunmi.Bazaar/entry-cache 2>&1; systemctl --user is-active tippos-boutique-prechauffe 2>&1'", 15); print(f"   {time.monotonic() - t0:.0f} s :", (n or "").replace("\n", " | "), flush=True)
        if "inactive" in (n or "") and time.monotonic() - t0 > 25: break
        if time.monotonic() - t0 > 240: break
    print("préchauffe finie en", f"{time.monotonic() - t0:.0f} s ;", vm.sh(f"du -sh {H}/.cache/io.github.kolunmi.Bazaar/*; pgrep -ax bazaar; journalctl _SYSTEMD_USER_UNIT=tippos-boutique-prechauffe --no-pager | tail -5 | cut -c1-200"), flush=True)
    lancement(1); lancement(2)
def ouvertures_mode():
    vm.sh(f"rm -f {AUTO}")
    for n in range(1, o.tours + 1):
        redemarrer(); connexion(n); bureau_pret(); time.sleep(25); R[f"releve-{n}"] = {"ouvertures": ouvertures()}; garder(f"ouvertures-{n}", R[f"releve-{n}"])
def releve_mode():
    vm.sh(f"rm -f {AUTO}; systemctl --no-pager list-units 'app-flatpak*'")
    for n in range(1, o.tours + 1):
        redemarrer(); t = connexion(n); bureau_pret(); d = releve("etat", 120); d["entree"] = t; garder(f"releve-{n}", d); vm.capture(f"bureau-{n}"); d["ouvertures"] = ouvertures() if os.environ.get("OUVERTURES", "1") != "0" else {}; garder(f"releve-{n}", d); R[f"releve-{n}"] = d
        print(f"── relevé {n} : {d['systeme']['utilise'] // 1024} Mo utilisés, processeur {d['cpu_pct']} %, {d['contextes_s']} réveils/s", flush=True)
    s = releve("scripts", delai=600); garder("scripts", s); R["scripts"] = s
def comparer(variantes, poser_variante, programme):
    m = {v: [] for v in variantes}
    for tour in range(o.tours):
        for v, x in variantes.items():
            if time.time() > o.fin: return m
            try: poser_variante(x); r = releve("court", 40, "plasmashell", "kwin_wayland", "kded6", delai=90); assert programme in r; m[v].append({k: (w["Pss"] if isinstance(w, dict) else w) for k, w in r.items()} | {"cpu": r.get(programme, {}).get("cpu_total")}); print(f"── {tour + 1} {v} : {m[v][-1]}", flush=True)
            except (Echec, AssertionError) as e: print(f"── {tour + 1} {v} : MANQUÉ, {e!r}", flush=True); m[v].append(None)
            garder(o.mode, m)
    return m
def kwin():
    V = {"tel quel": {}, "sans verre": {"glass": "false"}, "flou de KDE à la place": {"glass": "false", "blur": "true"}, "sans vue d'ensemble": {"tippos_vue": "false"}, "sans animations de fenêtres": {"tippos_fenetres": "false"}, "sans rangement": {"tippos_ranger": "false"},
         "sans lampe": {"magiclamp": "false"}, "Alt+Tab de KDE": {"LayoutName": "thumbnail_grid"}, "sans aucun ajout": {"glass": "false", "tippos_vue": "false", "tippos_fenetres": "false", "tippos_ranger": "false", "magiclamp": "false", "LayoutName": "thumbnail_grid"}}
    def poser_v(x):
        vm.sh(f"rm -f /home/{COMPTE}/.config/kwinrc; printf '%s\\n' '[Plugins]' {' '.join(f'{k}Enabled={v}' for k, v in x.items() if k != 'LayoutName')} '[TabBox]' {'LayoutName=' + x['LayoutName'] if 'LayoutName' in x else ''} > /home/{COMPTE}/.config/kwinrc; chown {COMPTE}: /home/{COMPTE}/.config/kwinrc; ", 60); redemarrer(); bureau_pret()
    R["kwin"] = comparer(V, poser_v, "kwin_wayland")
def plasma():
    f = f"/home/{COMPTE}/.config/plasma-org.kde.plasma.desktop-appletsrc"; vm.sh(f"cp -p {f} /var/tmp/poids/applets")
    enlever = lambda w: f'panels().forEach(function(p){{p.widgets("{w}").forEach(function(x){{x.remove()}})}})'
    V = {"tel quel": "", "sans menu T": enlever("org.tippos.menu"), "sans menu des applis": enlever("org.tippos.launcher"), "sans centre de contrôle": enlever("org.tippos.controle"), "sans horloge": enlever("org.tippos.horloge"), "sans zone d'icônes": enlever("org.kde.plasma.systemtray"),
         "sans icônes du Dock": enlever("org.kde.plasma.icontasks"), "fond uni": 'desktops().forEach(function(d){d.wallpaperPlugin="org.kde.color"})'}
    if o.mode == "zone":
        z = re.search(r"(?m)^extraItems=(.*)", vm.sh(f"cat {f}") or ""); z = z[1].split(",") if z else []; print("zone d'icônes :", z, flush=True)
        essentiel = [x for x in z if x.split(".")[-1] in ("networkmanagement", "volume", "bluetooth", "battery", "notifications", "devicenotifier", "clipboard", "brightness")]
        V = {"tel quel": "", **{"sans " + x.split(".")[-1]: ("zone", [y for y in z if y != x]) for x in z if x not in essentiel[:5]}, "l'essentiel": ("zone", essentiel)}
    if o.mode == "malloc": V = {"tel quel": "", "2 réserves": ("env", "MALLOC_ARENA_MAX=2"), "1 réserve": ("env", "MALLOC_ARENA_MAX=1"), "seuil fixe": ("env", "MALLOC_MMAP_THRESHOLD_=131072"), "seuil fixe, rendu 128 Ko": ("env", "MALLOC_MMAP_THRESHOLD_=131072 MALLOC_TRIM_THRESHOLD_=131072"), "2 réserves, seuil fixe": ("env", "MALLOC_ARENA_MAX=2 MALLOC_MMAP_THRESHOLD_=131072 MALLOC_TRIM_THRESHOLD_=131072"), "QML sans cache JIT": ("env", "QV4_FORCE_INTERPRETER=1")}
    def poser_v(x):
        dans_session("systemctl --user stop plasma-plasmashell"); vm.sh(f"cp -p /var/tmp/poids/applets {f}"); dans_session("systemctl --user reset-failed plasma-plasmashell"); dans_session("systemctl --user start plasma-plasmashell"); attendre(lambda: int(re.sub(r"\D", "", script("print(panels().length)")) or 0) >= 2, 90, "barre et Dock", 1); time.sleep(4)
        vm.sh("rm -rf /etc/systemd/user/plasma-plasmashell.service.d")
        if isinstance(x, str) and x: script(x); time.sleep(6)
        elif x and x[0] == "zone": dans_session("systemctl --user stop plasma-plasmashell"); vm.sh(f"sed -i 's/^extraItems=.*/extraItems={','.join(x[1])}/' {f}")
        elif x: vm.sh(f"mkdir -p /etc/systemd/user/plasma-plasmashell.service.d; printf '[Service]\\nEnvironment={x[1]}\\n' > /etc/systemd/user/plasma-plasmashell.service.d/90-poids.conf")
        dans_session("systemctl --user daemon-reload")
        dans_session("systemctl --user stop plasma-plasmashell"); dans_session("systemctl --user reset-failed plasma-plasmashell"); dans_session("systemctl --user start plasma-plasmashell"); attendre(lambda: int(re.sub(r"\D", "", script("print(panels().length)")) or 0) >= 2, 90, "barre et Dock", 1)
    R["plasma"] = comparer(V, poser_v, "plasmashell")
def verre():
    """Mémoire de KWin : trois fenêtres en plein écran, puis rangées. Et les services qui n'arrivent que quand ils servent."""
    R["verre"] = []; touche = lambda n: dans_session(f"busctl --user call org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component invokeShortcut s '{n}'")
    poids = lambda: {k: round(v["Pss"] / 1024, 1) for k, v in releve("court", 6, "kwin_wayland", delai=40).items() if isinstance(v, dict)}
    for tour in range(o.tours):
        redemarrer(); bureau_pret(); time.sleep(40); m = [poids()]
        for i in range(3): dans_session(f"systemd-run --user --collect --quiet --unit=poids-{tour}-{i} dolphin --new-window /usr"); time.sleep(6); touche("Window Maximize"); time.sleep(3)
        m.append(poids()); vm.capture(f"ouvertes-{tour}")
        for i in range(3): touche("Window Minimize"); time.sleep(2)
        time.sleep(4); m.append(poids()); vm.capture(f"rangees-{tour}"); R["verre"].append(m); print("── vide, 3 fenêtres, 3 rangées :", m, flush=True); garder("verre", R["verre"])
    # Une page qui bouge sans arrêt dans une fenêtre de Chrome : ce que KWin dépense pour la montrer
    page = "data:text/html,<style>@keyframes t{to{transform:translateX(900px)}}div{width:300px;height:300px;background:tomato;animation:t%202s%20linear%20infinite%20alternate}</style><div></div>"
    redemarrer(); bureau_pret(); time.sleep(30); dans_session(f"systemd-run --user --collect --quiet --unit=poids-chrome flatpak run com.google.Chrome --no-first-run --no-default-browser-check --password-store=basic --ozone-platform=wayland --window-size=1200,800 '{page}'"); time.sleep(35)
    tics = lambda: int(vm.sh("awk '{print $14+$15}' /proc/$(pgrep -x kwin_wayland | tail -1)/stat") or 0); a = tics(); time.sleep(30); b = tics(); vm.capture("chrome"); R["chrome"] = (b - a) / 30; print(f"── Chrome animé : KWin {R['chrome']:.1f} % d'un cœur ;", poids(), flush=True)
    print("manette avant :", vm.sh("systemctl is-active ds-inhibit; modprobe hid_playstation; sleep 3; echo après :; systemctl is-active ds-inhibit; lsmod | grep playstation"), flush=True)
    print("services :", vm.sh("systemctl --failed --no-legend; systemctl is-active cardwired tuned tuned-ppd systemd-nsresourced systemd-nsresourced.socket firewalld auditd NetworkManager bluetooth cups.socket; cat /usr/share/tippos/apres-bureau; systemctl cat tippos-apres-bureau | tail -5"), flush=True)
    print("session :", dans_session("systemctl --user --failed --no-legend"), dans_session("systemctl --user is-active plasma-kaccess kde-baloo tippos-kdeconnect.timer"), flush=True)
    print("téléphone :", dans_session("bash -c 'pgrep -a kdeconnectd; kdeconnect-cli -l; pgrep -a kdeconnectd; ls ~/.config/kdeconnect'"), flush=True)
    print("énergie :", dans_session("busctl --system get-property org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles ActiveProfile"), "podman :", dans_session("podman info --format {{.Host.OCIRuntime.Name}}", 40), flush=True)
PAGE = "data:text/html,<title>essai-chrome</title><style>@keyframes t{to{transform:translateX(900px)}}div{width:300px;height:300px;background:tomato;animation:t%202s%20linear%20infinite%20alternate}</style><div></div>"
def kwin_pid(): return vm.sh(f"pgrep -u {COMPTE} -x kwin_wayland | tail -1", 8) or ""
def fenetre(titre): return (dans_session(f"busctl --user call org.kde.KWin /WindowsRunner org.kde.krunner1 Match s {titre}", 8) or "").startswith("a(sssida{sv}) ") and " 0" != (dans_session(f"busctl --user call org.kde.KWin /WindowsRunner org.kde.krunner1 Match s {titre}", 8) or "")[13:15]
def raccourci(n): dans_session(f"busctl --user call org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component invokeShortcut s '{n}'")
def plantes(): return vm.sh("coredumpctl --no-pager --no-legend list 2>/dev/null | awk '{print $(NF-1)}' | sort | uniq -c", 20) or "aucun"
def chrome():
    """Chrome s'ouvre, la session et KWin restent en vie ; et ce que KWin dépense pendant qu'une page bouge dans sa fenêtre."""
    avant = kwin_pid(); dans_session(f"systemd-run --user --collect --quiet --unit=poids-chrome flatpak run com.google.Chrome --no-first-run --no-default-browser-check --password-store=basic --ozone-platform=wayland --window-size=1200,800 '{PAGE}'")
    attendre(lambda: fenetre("essai-chrome"), 90, "Chrome ne s'ouvre pas", 1); time.sleep(20); tics = lambda: int(vm.sh(f"awk '{{print $14+$15}}' /proc/{avant}/stat") or 0); a = tics(); time.sleep(30); b = tics(); vm.capture("chrome")
    if not avant or kwin_pid() != avant or not ouverte(): raise Echec("KWin ou la session s'est arrêté avec Chrome")
    R["chrome"] = round((b - a) / 30, 1); print(f"── Chrome ouvert ; KWin {R['chrome']} % d'un cœur ; programmes plantés : {plantes()}", flush=True); garder("chrome", R["chrome"])
def vivant():
    """L'écran répond-il ? Le menu s'ouvre et se ferme."""
    import numpy as np
    def image(): l, h, b = vm.pixels(); return np.frombuffer(b, np.uint8).reshape(h, l, 3)[::4, ::4].astype(np.int16)
    a = image(); vm.touche("meta_l"); time.sleep(1.5); b = image(); vm.touche("esc"); time.sleep(1); return float((np.abs(a - b).max(2) > 12).mean()) > .02
def pr():
    releve_mode(); chrome(); print("services :", vm.sh("systemctl --failed --no-legend --plain | cut -d' ' -f1 | tr '\\n' ' '; for u in cardwired tuned ds-inhibit systemd-nsresourced firewalld auditd NetworkManager bluetooth greenboot-healthcheck bazzite-hardware-setup; do echo -n \"$u=$(systemctl is-active $u) \"; done; journalctl -b --no-pager | grep -ci 'ordering cycle'"), flush=True)
    print("manette :", vm.sh("modprobe hid_playstation; sleep 3; systemctl is-active ds-inhibit"), "; podman :", dans_session("podman run --rm --network=none quay.io/libpod/alpine:latest echo conteneur-ok", 90), flush=True)
    print("téléphone :", dans_session("bash -c 'pgrep -c kdeconnectd; timeout 10 kdeconnect-cli -l >/dev/null 2>&1; pgrep -c kdeconnectd; mkdir -p ~/.config/kdeconnect; touch ~/.config/kdeconnect/trusted_devices'"), flush=True)
    redemarrer(); connexion(9); bureau_pret(); time.sleep(35); print("téléphone associé :", dans_session("pgrep -c kdeconnectd"), flush=True)
def endurance():
    """Le verre fige-t-il KWin ? Connexions au clavier, captures des applis, puis soixante tours d'ouvertures, d'agrandissements, de réductions et de fermetures."""
    vm.sh(f"rm -f {AUTO}"); redemarrer(); connexion(1); bureau_pret(); time.sleep(30); pid = kwin_pid()
    for n, c in {"fichiers": "dolphin /usr", "reglages": "systemsettings", "terminal": "konsole", "versions": "tippos-versions --demo a-jour", "bloc-notes": "kwrite", "boutique": "bazaar window"}.items():
        dans_session(f"systemd-run --user --collect --quiet --unit=vue-{n} {c}"); time.sleep(22 if n == "boutique" else 11); vm.capture(n); dans_session(f"systemctl --user stop vue-{n}"); time.sleep(2)
    chrome(); R["tours"] = 0
    for i in range(60):
        n = ("dolphin /usr", "kwrite", "konsole")[i % 3]; dans_session(f"systemd-run --user --collect --quiet --unit=tour-{i} {n}"); time.sleep(2.5)
        for r in ("Window Maximize", "Window Maximize", "Window Minimize", "Walk Through Windows", "Window Maximize", "Window Minimize", "Walk Through Windows"): raccourci(r); time.sleep(.25)
        dans_session(f"systemctl --user stop tour-{i}")
        if i % 12 == 11: vm.sh("loginctl lock-sessions"); time.sleep(4); vm.souris(500 + i, 500); time.sleep(1); vm.sh("loginctl unlock-sessions"); time.sleep(3)
        if i % 6 == 5 and not vivant(): vm.capture(f"fige-{i}"); raise Echec(f"l'écran ne répond plus au tour {i + 1}")
        if kwin_pid() != pid or not ouverte(): raise Echec(f"KWin s'est arrêté au tour {i + 1} ; {plantes()}")
        R["tours"] = i + 1
    vm.capture("apres-les-tours"); print(f"── endurance : {R['tours']} tours, même KWin, écran vivant ; programmes plantés : {plantes()}", flush=True)
    for n in (2, 3): redemarrer(); connexion(n); bureau_pret(); print(f"── connexion {n} réussie", flush=True)
def attente():
    """L'écran d'attente part-il trop tôt ou trop tard ? Filme la fin : quand s'en va-t-il, et quelque chose bouge-t-il encore après ?"""
    import numpy as np
    vm.sh(f"rm -f {AUTO}"); R["attente"] = []
    def image(): l, a, b = vm.pixels(); return np.frombuffer(b, np.uint8).reshape(a, l, 3)[::4, ::4].astype(np.int16)
    for tour in range(o.tours):
        for calme in (8, 4, 2):
            if time.time() > o.fin: return
            vm.sh(f"mkdir -p /etc/systemd/user/plasma-ksplash.service.d; printf '[Service]\\nEnvironment=TIPPOS_CALME={calme}\\n' > /etc/systemd/user/plasma-ksplash.service.d/90-poids.conf"); redemarrer(); connexion(f"{calme}-{tour}"); t0 = time.monotonic(); film = []
            while time.monotonic() - t0 < 32: film.append((time.monotonic() - t0, image())); time.sleep(.06)
            fin = film[-1][1]; e = [(t, float((np.abs(i - fin).max(2) > 12).mean())) for t, i in film]; bouge = lambda m: max([t for t, v in e if v > m], default=0)
            # le bureau est « vu » dès que l'écran ressemble à la fin à 5 % près (fondu compris) ; ce qui change ensuite est un élément arrivé après coup
            vu = next((t for (t, v), (_, w) in zip(e, e[1:] + e[-1:]) if v < .05 and w < .05), None); j = vm.sh("journalctl -b --no-pager -o short-monotonic | grep -a 'bureau prêt' | tail -1")
            R["attente"].append({"calme": calme, "vu": vu, "dernier_changement": bouge(.0006), "apres_coup": max([v for t, v in e if vu and t > vu + .5], default=0), "journal": j}); print("──", R["attente"][-1], flush=True); garder("attente", R["attente"])
def diag2():
    """Où va le temps : fils de chaque programme (ticks de processeur), échantillon gdb, puis la Boutique fermée par un vrai clic sur la croix et relancée aussitôt."""
    import numpy as np
    vm.sh(f"rm -f {AUTO}"); redemarrer(); connexion(1); bureau_pret(); time.sleep(25); H = f"/home/{COMPTE}"
    poser("/var/tmp/poids/fils.sh", "p=$(systemctl --user show -p MainPID --value $1)\necho pid $p ticks $(awk '{print $14+$15}' /proc/$p/stat) libs $(grep -c .so /proc/$p/maps)\nfor t in /proc/$p/task/*; do echo $(awk '{print $14+$15}' $t/stat) $(cat $t/comm); done | sort -rn | head -5\n")
    def gdb(prog): return vm.sh(f"p=$(pgrep -u {COMPTE} -x {prog} | head -1); timeout 90 gdb -p $p -batch -ex 'thread apply all bt 9' 2>&1 | grep -a '^#\\|^Thread' | cut -c1-150 | head -90", 100)
    PL = [("jeux", "tippos-jeux", "tippos-jeux", {}), ("jeux_demo", "tippos-jeux --demo " + (open(f"{ICI}/../../../build_files/applis/jeux/etats.txt", encoding="utf-8").read().split()[0]), "tippos-jeux", {}), ("jeux_logiciel", "env QT_QUICK_BACKEND=software tippos-jeux", "tippos-jeux", {}), ("jeux_basic", "env QSG_RENDER_LOOP=basic tippos-jeux", "tippos-jeux", {}), ("reglages", "systemsettings", "systemsettings", {})]
    for n, cmd, prog, _ in PL:
        u = f"dg-{n}"; dans_session(f"systemd-run --user --collect --quiet --unit={u} -p StandardOutput=journal -p StandardError=journal {cmd}", 20); time.sleep(3)
        print(f"══ {n} à 3 s :", (dans_session(f"/var/tmp/poids/fils.sh {u}", 20) or "").replace("\n", " ; "), flush=True); time.sleep(7)
        print(f"══ {n} à 10 s :", (dans_session(f"/var/tmp/poids/fils.sh {u}", 20) or "").replace("\n", " ; "), flush=True)
        if n in ("jeux", "reglages"): print(f"── gdb {n} :\n" + (gdb(prog) or ""), flush=True)
        print(f"══ {n} à la fin :", (dans_session(f"/var/tmp/poids/fils.sh {u}", 20) or "").replace("\n", " ; "), flush=True)
        dans_session(f"systemctl --user stop {u}", 20); time.sleep(3)
    def couleurs(): l, h, b = vm.pixels(); return len(np.unique(np.frombuffer(b, np.uint8).reshape(h, l, 3)[190:880:3, 400:1520:3].reshape(-1, 3), axis=0)) if (l, h) == (1920, 1080) else 0
    def evt(*e): vm.qmp("input-send-event", events=list(e))
    def clic(x, y):
        evt({"type": "abs", "data": {"axis": "x", "value": x * 32767 // 1919}}, {"type": "abs", "data": {"axis": "y", "value": y * 32767 // 1079}}); time.sleep(.3)
        for bas in (True, False): evt({"type": "btn", "data": {"down": bas, "button": "left"}}); time.sleep(.1)
    poser("/var/tmp/poids/prechauffe", open(f"{ICI}/../../../system_files/usr/libexec/tippos/boutique-prechauffe", encoding="utf-8").read())
    dans_session("env TIPPOS_PRECHAUFFE_ATTENTE=1 /var/tmp/poids/prechauffe", 30); t0 = time.monotonic()
    while time.monotonic() - t0 < 200:
        time.sleep(5); n = dans_session("bash -c 'stat -c %s ~/.cache/io.github.kolunmi.Bazaar/entry-cache 2>&1; systemctl --user is-active tippos-boutique-prechauffe 2>&1'", 15)
        if "inactive" in (n or "") and time.monotonic() - t0 > 25: break
    print("préchauffe finie :", vm.sh("pgrep -ax bazaar; du -sh /home/essai/.cache/io.github.kolunmi.Bazaar/*"), flush=True)
    def etat(): return (dans_session("bash -c 'for p in $(pgrep -f bazaar); do echo $p $(cat /proc/$p/comm) wchan=$(cat /proc/$p/wchan) ticks=$(awk \"{print \\$14+\\$15}\" /proc/$p/stat) $(ls /proc/$p/fd | wc -l)fd; done; busctl --user list --no-pager | grep -i bazaar | cut -c1-90; ls -la --time-style=full-iso ~/.cache/io.github.kolunmi.Bazaar | cut -c20-120'", 20) or "").replace("\n", " | ")
    for k in (1, 2, 3):
        t0 = time.monotonic(); dans_session(f"systemd-run --user --collect --quiet --unit=dgb-{k} -p StandardOutput=journal -p StandardError=journal -E G_MESSAGES_DEBUG=all bazaar window", 20); time.sleep(7); vm.capture(f"boutique3-{k}-avant")
        print(f"── lancement {k} prêt ? couleurs {couleurs()} ;", etat()[:500], flush=True); clic(1526, 148); t1 = time.monotonic(); time.sleep(.5)
        print("   juste après la croix :", etat()[:700], flush=True); dans_session(f"systemd-run --user --collect --quiet --unit=dgr-{k} -p StandardOutput=journal -p StandardError=journal -E G_MESSAGES_DEBUG=all bazaar window", 20)
        fen = None; ph = 0; c0 = couleurs()
        while time.monotonic() - t1 < 80:
            c = couleurs(); t = round(time.monotonic() - t1, 1)
            if fen is None and c > 3000: fen = t
            if t > ph: print(f"   [{k}] {t} s après la croix, couleurs {c} :", etat()[:700], flush=True); vm.capture(f"boutique3-{k}-{int(t)}"); ph = t + (4 if t < 12 else 15)
            if fen and t > fen + 3: break
        print(f"── relance {k} : fenêtre après {fen} s", flush=True)
        print((dans_session(f"bash -c 'journalctl --user -u dgb-{k} -u dgr-{k} --no-pager -o short-monotonic | cut -d\\] -f2- | grep -aiv \"glycin\\|Sweep\\|Out of a total\\|skipped\\|kept alive\\|forgotten\\|Another sweep\\|portal\\|dconf\\|gvfs\\|MESA\\|Vulkan\\|watch_\" | cut -c1-200 | tail -45'", 40) or "")[:5000], flush=True)
        dans_session(f"systemctl --user stop dgb-{k} dgr-{k}", 20); time.sleep(2)
def diag5():
    """Terminal : où va le temps du shell de connexion. Boutique : fermée par la croix pendant son premier chargement, puis relancée."""
    vm.sh(f"rm -f {AUTO}"); redemarrer(); connexion(1); bureau_pret(); time.sleep(25); H = f"/home/{COMPTE}"
    poser("/var/tmp/poids/trace.sh", "export PS4='+ $EPOCHREALTIME '\nbash -lixc exit 2>&1 | awk '/^\\+ [0-9]/{t=$2; if (p) {d=t-p; if (d>0.02) printf \"%.3f apres: %s\\n\", d, l}; p=t; l=substr($0, 1, 150)}'\n")
    print("shell :", dans_session("bash -c 'getent passwd $(id -un) | cut -d: -f7; ls /etc/profile.d | tr \"\\n\" \" \"; echo; TIMEFORMAT=%R; for i in 1 2 3; do time bash -lic exit; done; echo sans login; time bash -ic exit'", 60), flush=True)
    print("écarts du shell de connexion :\n" + (dans_session("/var/tmp/poids/trace.sh", 60) or "").replace("\r", "")[:3500], flush=True)
    for n, cmd in (("konsole", "konsole"), ("konsole_basic", "env QSG_RENDER_LOOP=basic konsole")):
        dans_session(f"systemd-run --user --collect --quiet --unit=dg-{n} {cmd}", 20); time.sleep(8); print(f"══ {n} :", dans_session(f"bash -c 'p=$(systemctl --user show -p MainPID --value dg-{n}); awk \"{{print \\$14+\\$15}}\" /proc/$p/stat; pstree -p $p | head -5'", 20), flush=True); dans_session(f"systemctl --user stop dg-{n}", 20); time.sleep(2)
    def evt(*e): vm.qmp("input-send-event", events=list(e))
    def clic(x, y):
        evt({"type": "abs", "data": {"axis": "x", "value": x * 32767 // 1919}}, {"type": "abs", "data": {"axis": "y", "value": y * 32767 // 1079}}); time.sleep(.3)
        for bas in (True, False): evt({"type": "btn", "data": {"down": bas, "button": "left"}}); time.sleep(.1)
    def etat(): return (dans_session("bash -c 'for p in $(pgrep -f bazaar); do echo $p $(cat /proc/$p/comm) ticks=$(awk \"{print \\$14+\\$15}\" /proc/$p/stat); done; ls -la --time-style=full-iso ~/.cache/io.github.kolunmi.Bazaar | cut -c20-120'", 20) or "").replace("\n", " | ")
    def lancer(u): dans_session(f"systemd-run --user --collect --quiet --unit={u} -p StandardOutput=journal -p StandardError=journal -E G_MESSAGES_DEBUG=all bazaar window", 20)
    def suivre(nom, duree, pas):
        t0 = time.monotonic(); i = 0
        while time.monotonic() - t0 < duree:
            time.sleep(pas); i += 1; vm.capture(f"{nom}-{int(time.monotonic() - t0)}"); print(f"   {nom} {time.monotonic() - t0:.0f} s :", etat()[:600], flush=True)
    for scenario, attente in (("A_fermee_pendant_le_chargement", 6), ("B_fermee_apres_le_chargement", 70)):
        vm.sh(f"rm -rf {H}/.cache/io.github.kolunmi.Bazaar {H}/.local/share/io.github.kolunmi.Bazaar"); dans_session("systemctl --user stop 'dgb-*' 'dgr-*'", 20)
        lancer(f"dgb-{scenario[0]}"); time.sleep(attente); vm.capture(f"{scenario}-avant"); print(f"── {scenario} : avant la croix :", etat()[:500], flush=True)
        clic(1526, 148); time.sleep(1); print("   juste après la croix :", etat()[:500], flush=True); lancer(f"dgr-{scenario[0]}"); suivre(scenario, 75, 7)
        print((dans_session(f"bash -c 'journalctl --user -u dgb-{scenario[0]} -u dgr-{scenario[0]} --no-pager -o short-monotonic | cut -d\\] -f2- | grep -aiv \"glycin\\|Sweep\\|Out of a total\\|skipped\\|kept alive\\|forgotten\\|Another sweep\\|portal\\|dconf\\|gvfs\\|MESA\\|Vulkan\\|watch_\" | cut -c1-190 | tail -50'", 40) or "")[:5000], flush=True)
        dans_session("systemctl --user stop 'dgb-*' 'dgr-*'", 20); time.sleep(3)
modes = {"diag2": diag2, "diag5": diag5, "releve": releve_mode, "ouvertures": ouvertures_mode, "boutique": boutique_mode, "kwin": kwin, "plasma": plasma, "zone": plasma, "malloc": plasma, "attente": attente, "verre": verre, "pr": pr, "endurance": endurance}

def bilan():
    L = []; med = statistics.median
    if o.mode == "ouvertures": rs = [R[k] for k in R if k.startswith("releve-")]; L += ["| Quoi | " + " | ".join(f"n° {i + 1}" for i in range(len(rs))) + " |", "|---" * (len(rs) + 1) + "|"] + [f"| Ouvrir {LIBELLES[n]} à {ph} (s) | " + " | ".join(str((d["ouvertures"].get(n, {}).get(ph) or {}).get("stable")) for d in rs) + " |" for n in OUVERTURES for ph in ("froid", "chaud")]
    elif rs := [R[k] for k in R if k.startswith("releve-")]:
        L += ["| Quoi | " + " | ".join(f"n° {i + 1}" for i in range(len(rs))) + " |", "|---" * (len(rs) + 1) + "|"]
        def ligne(n, f):
            try: L.append(f"| {n} | " + " | ".join(str(f(d)) for d in rs) + " |")
            except (KeyError, IndexError, ValueError, TypeError) as e: L.append(f"| {n} | {e!r} |")
        u = lambda d, n: {x["Id"]: x for x in d["unites_session"]}[n]; s = lambda v: int(v) / 1e6
        ligne("Mémoire utilisée (Mo)", lambda d: d["systeme"]["utilise"] // 1024); ligne("Somme des programmes, PSS (Mo)", lambda d: d["pss_total"] // 1024); ligne("Programmes", lambda d: len(d["processus"]))
        ligne("Processeur (%)", lambda d: d["cpu_pct"]); ligne("Réveils par seconde", lambda d: d["contextes_s"]); ligne("Disque lu depuis l'allumage (Mo)", lambda d: d["systeme"]["lus_Mo"])
        ligne("Entrée → KWin lancé (s)", lambda d: round(s(u(d, "plasma-kwin_wayland.service")["ExecMainStartTimestampMonotonic"]) - d["entree"], 2)); ligne("→ KWin prêt", lambda d: round(s(u(d, "plasma-kwin_wayland.service")["ActiveEnterTimestampMonotonic"]) - d["entree"], 2))
        ligne("→ plasmashell lancé", lambda d: round(s(u(d, "plasma-plasmashell.service")["ExecMainStartTimestampMonotonic"]) - d["entree"], 2)); ligne("→ plasmashell actif", lambda d: round(s(u(d, "plasma-plasmashell.service")["ActiveEnterTimestampMonotonic"]) - d["entree"], 2))
        ligne("→ écran d'attente parti", lambda d: round(float(re.search(r"\[ *([\d.]+)\][^\n]*bureau prêt", d["dehors"]["journal"])[1]) - d["entree"], 2))
        for n in OUVERTURES:
            for ph in ("froid", "chaud"):
                if any(d.get("ouvertures") for d in rs): ligne(f"Ouvrir {LIBELLES[n]} à {ph} (s)", lambda d: d["ouvertures"][n][ph]["stable"] or "—")
        g = {}
        for d in rs:
            t = {}
            for q in d["processus"]: t.setdefault(q["nom"], [0, 0, 0, 0]); t[q["nom"]] = [a + b for a, b in zip(t[q["nom"]], (1, q["Pss"], q["cpu"], q["reveils"]))]
            for n, v in t.items(): g.setdefault(n, []).append(v)
        L += ["", "| Programme | Nombre | Mémoire (Mo) | Processeur (%) | Réveils/s |", "|---|---|---|---|---|"] + [f"| {n} | {v[0][0]} | {med(x[1] for x in v) / 1024:.1f} | {med(x[2] for x in v):.2f} | {med(x[3] for x in v):.1f} |" for n, v in sorted(g.items(), key=lambda x: -med(y[1] for y in x[1]))[:75]]
    if "scripts" in R: L += ["", "| Script | À froid (ms) | À chaud (ms) | Calcul (ms) | Mémoire (Mo) |", "|---|---|---|---|---|"] + [f"| {n} | {v['froid_ms']} | {v['chaud_ms']} | {v['calcul_ms']} | {(v['memoire_Ko'] or 0) // 1024} |" for n, v in R["scripts"].items()]
    for k in ("kwin", "plasma"):
        if k in R:
            q = "kwin_wayland" if k == "kwin" else "plasmashell"; T = R[k]["tel quel"]; v = {n: [x[q] / 1024 for x in l if x] for n, l in R[k].items()}; e = {n: med([(x[q] - y[q]) / 1024 for x, y in zip(l, T) if x and y] or [0]) for n, l in R[k].items()}
            L += ["", f"| Variante | {q} (Mo) | Écart | Calcul à l'ouverture (s) | Mesures |", "|---|---|---|---|---|"] + [f"| {n} | {med(l):.1f} | {e[n]:+.1f} | {med([x['cpu'] for x in R[k][n] if x]):.1f} | {' '.join(f'{x:.0f}' for x in l)} |" for n, l in v.items() if l]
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

#!/usr/bin/env python3
"""La barre en Rust dans la vraie session TippOS, à côté de celle de KDE : mêmes captures, puis mêmes mesures.
  session.py --disque tippos.raw --programme <dossier> --sortie resultats [--mesures]"""
import argparse, base64, functools, http.server, json, os, re, statistics, sys, threading, time, traceback
ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, f"{ICI}/../../../essais")
import numpy as np
from PIL import Image
from vm import VM, Echec, attendre, LARGEUR, HAUTEUR
p = argparse.ArgumentParser(); p.add_argument("--disque", required=True); p.add_argument("--programme", required=True); p.add_argument("--sortie", required=True); p.add_argument("--mesures", action="store_true"); p.add_argument("--etapes", default="vues,reveils,observateur"); o = p.parse_args()
COMPTE, REPOS, vm, R = "essai", (330, 620), VM("/tmp/barre", o.sortie), {}
CFG = f"/home/{COMPTE}/.config/plasma-org.kde.plasma.desktop-appletsrc"
RC = f"/home/{COMPTE}/.config/plasmashellrc"          # la taille des barres est ici : sans lui, Plasma revient à un Dock pleine largeur
def sauver(f): vm.sh(f"cp -p {CFG} {f}; cp -p {RC} {f}.rc")
def remettre(f): vm.sh(f"cp -p {f} {CFG}; cp -p {f}.rc {RC}")
PREPARER = f"""systemctl disable --now uupd.timer tippos-maj-notif.timer 2>/dev/null; mkdir -p /etc/plasmalogin.conf.d /etc/tippos /var/tmp/barre; chmod 755 /var/tmp/barre
useradd -m -G wheel -c 'Compte essai' {COMPTE}; install -d -o {COMPTE} -g {COMPTE} /home/{COMPTE}/.local /home/{COMPTE}/.local/state /home/{COMPTE}/.local/state/tippos /home/{COMPTE}/.local/share /home/{COMPTE}/.local/share/applications; install -o {COMPTE} -g {COMPTE} /dev/null /home/{COMPTE}/.local/state/tippos/bienvenue
echo fr:oss > /etc/tippos/clavier; ln -sf ../usr/share/zoneinfo/Europe/Paris /etc/localtime; localectl set-locale LANG=fr_FR.UTF-8
for f in tippos-barre tippos-barre-acces sni_essai; do curl -sf http://10.0.2.2:8123/$f -o /var/tmp/barre/$f; done; chmod 755 /var/tmp/barre/tippos-* /var/tmp/barre/sni_essai; chcon -t bin_t /var/tmp/barre/tippos-* /var/tmp/barre/sni_essai
printf '[Autologin]\\nUser={COMPTE}\\nSession=plasma.desktop\\n' > /etc/plasmalogin.conf.d/60-essai.conf; restorecon -R /etc/plasmalogin.conf.d /etc/tippos /etc/localtime /home/{COMPTE}; ls -lZ /var/tmp/barre"""
def poser(chemin, texte): vm.sh(f"echo {base64.b64encode(texte.encode()).decode()} | base64 -d > {chemin}; chmod 755 {chemin}")
def dans_session(c, delai=30): return vm.sh(f"u=$(id -u {COMPTE}); runuser -u {COMPTE} -- env HOME=/home/{COMPTE} XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus WAYLAND_DISPLAY=wayland-0 {c}", delai)
def script(js): return dans_session(f"timeout 8 qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '{js}'", 12) or ""
def panneaux(): return int(re.sub(r"\D", "", script("print(panels().length)")) or -1)
def ecran(): l, a, b = vm.pixels(); return np.frombuffer(b, np.uint8).reshape(a, l, 3)
def ecart(a, b): return float((np.abs(a.astype(np.int16) - b).max(2) > 10).mean())
def calme(delai=12):
    fin, n, a = time.monotonic() + delai, 0, ecran()
    while n < 4 and time.monotonic() < fin: time.sleep(.2); b = ecran(); n = n + 1 if ecart(a, b) < .0004 else 0; a = b
    return a
def garder(nom): Image.fromarray(calme()).save(f"{o.sortie}/{nom}.png"); print("   capture", nom, flush=True)

# ─── Quelle barre est à l'écran ───
VARIANTES = {"complet": ("", 2), "sans barre ni Dock": ("panels().forEach(function(p){p.remove()})", 0), "barre seule": ('panels().forEach(function(p){if(p.location!="top")p.remove()})', 1), "Dock seul": ('panels().forEach(function(p){if(p.location=="top")p.remove()})', 1),
             "mêmes fonctions que le prototype": ('panels().forEach(function(p){["org.kde.plasma.systemtray","org.tippos.controle","org.tippos.launcher"].forEach(function(n){p.widgets(n).forEach(function(w){w.remove()})})})', 2)}
def plasma(v):
    """Relance plasmashell avec cette disposition ; chaque disposition est préparée une fois, puis rechargée telle quelle."""
    js, n = VARIANTES[v]; f = f"/var/tmp/barre/{list(VARIANTES).index(v)}.cfg"
    dans_session("systemctl --user stop plasma-plasmashell", 60)
    if not vm.sh(f"ls {f} 2>/dev/null"):
        remettre("/var/tmp/barre/0.cfg"); dans_session("systemctl --user start plasma-plasmashell", 60); attendre(lambda: panneaux() == 2, 90, "plasmashell", 1); time.sleep(3); script(js); time.sleep(6); dans_session("systemctl --user stop plasma-plasmashell", 60); sauver(f)
    remettre(f)
    for essai in range(3):          # une relance refusée ou bloquée ne doit pas arrêter toute la visite
        dans_session("systemctl --user reset-failed plasma-plasmashell; :"); dans_session("systemctl --user start plasma-plasmashell", 60)
        try: attendre(lambda: panneaux() == n, 60, f"plasmashell, {v}", 1); time.sleep(4); return
        except Echec as e: print("  ", e, panneaux(), dans_session("systemctl --user status plasma-plasmashell --no-pager -n 15"), flush=True); dans_session("systemctl --user stop plasma-plasmashell", 90)
    raise Echec(f"plasmashell, {v}")
LANCER = "systemd-run --user --collect --quiet --unit=tippos-barre -E TIPPOS_JOURNAL=1 {}/var/tmp/barre/tippos-barre"
def rust(env="", fin=""): rust_stop(); r = dans_session(LANCER.format(env) + fin); time.sleep(2); return r
def rust_stop(): dans_session("systemctl --user stop tippos-barre 2>/dev/null")
def pese(attente, duree, *noms):
    r = vm.sh(f"python3 /var/tmp/barre/pese.py {attente} {duree} {' '.join(noms)}", attente + duree + 30) or ""
    try: return json.loads(r[r.index("{"):])
    except ValueError: raise Echec(f"pesée illisible : {r[-300:]}")
def zone_ecart(nom):
    """Compare la zone d'icônes (le quart droit de la barre) des deux captures : écart moyen sur 255, puis après le meilleur décalage d'ensemble."""
    k = float(nom.split("-")[1]) if nom.startswith("echelle-") else 1.0
    h, x0 = round(34 * k), round(1920 - 520 * k)
    a, b = [np.asarray(Image.open(f"{o.sortie}/{nom}-{q}.png").convert("RGB")).astype(np.int16)[:h, x0:] for q in ("kde", "rust")]
    # la partie de gauche de la zone (icônes) sans l'heure : de x0 à 20 + 140 px avant le bord gauche de l'heure
    def ec(dx, dy):
        u = a[4:h - 4, 8:-8]; v = np.roll(np.roll(b, dy, 0), dx, 1)[4:h - 4, 8:-8]; return float(np.abs(u - v).mean())
    meilleur = min(((ec(dx, dy), dx, dy) for dx in range(-3, 4) for dy in range(-3, 4)), key=lambda e: e[0])
    s = f"zone {nom} : écart moyen {ec(0, 0):.2f}/255 ; au meilleur décalage ({meilleur[1]:+d}, {meilleur[2]:+d}) px : {meilleur[0]:.2f}"
    print("  ", s, flush=True); open(f"{o.sortie}/ecarts.txt", "a").write(s + "\n")
    # Décalage de chaque icône : les colonnes occupées de la zone KDE, groupées, puis le meilleur décalage horizontal de chaque groupe
    fond = np.median(a[4:h - 4], axis=1, keepdims=True); act = (np.abs(a[4:h - 4] - fond).max(2) > 40).any(0); runs, debut, trou = [], None, 0
    for i, v in enumerate(act):
        if v:
            if debut is None: debut = i
            fin, trou = i, 0
        elif debut is not None:
            trou += 1
            if trou > 3: runs.append((debut, fin)); debut = None
    if debut is not None: runs.append((debut, fin))
    seg = []
    for (i, j) in runs:
        if j - i < 5: continue
        u = a[4:h - 4, max(0, i - 3):j + 4]; e = min((float(np.abs(u - np.roll(b, dx, 1)[4:h - 4, max(0, i - 3):j + 4]).mean()), dx) for dx in range(-4, 5)); seg.append(f"x={x0 + i} l={j - i + 1} dx={e[1]:+d} ({e[0]:.1f})")
    s2 = f"zone {nom} : icônes (position, largeur, décalage Rust-KDE) : " + " ; ".join(seg); print("  ", s2, flush=True); open(f"{o.sortie}/ecarts.txt", "a").write(s2 + "\n")
    g = np.concatenate([a, b, np.abs(a - b).clip(0, 255) * 4], 0).clip(0, 255).astype(np.uint8)
    Image.fromarray(g).resize((g.shape[1] * 3, g.shape[0] * 3), Image.NEAREST).save(f"{o.sortie}/zone-{nom}.png")
def kde_puis_rust(nom, faire=lambda: None, env=""):
    """La même scène avec chaque barre."""
    plasma("complet"); faire(); vm.souris(*REPOS); time.sleep(2); garder(f"{nom}-kde"); plasma("sans barre ni Dock"); r = rust(env); time.sleep(1); garder(f"{nom}-rust")
    try: zone_ecart(nom)
    except Exception: traceback.print_exc()
    return r
def clic_droit(x, y):
    vm.souris(x, y); time.sleep(.25)
    for bas in (True, False): vm.qmp("input-send-event", events=[{"type": "btn", "data": {"down": bas, "button": "right"}}]); time.sleep(.1)
def gestes_zone(suf=""):
    """Clics sur les fausses applis dans la barre Rust (positions de KDE : disque bleu 1618, haut-parleur 1584, réseau 1652, flèche 1716) : menu, sous-menu, infobulle, clic gauche, flèche des icônes masquées."""
    clic_droit(1618, 17); time.sleep(2.5); garder(f"menu{suf}-rust"); vm.souris(1530, 61); time.sleep(.5); garder(f"menu-survol{suf}-rust")
    vm.souris(1530, 160); time.sleep(2); garder(f"sous-menu{suf}-rust"); vm.souris(1530, 61); time.sleep(.5)
    vm.clic(1530, 61); time.sleep(1.5)
    vm.souris(1618, 17); time.sleep(1.5); garder(f"bulle{suf}-rust"); vm.souris(1652, 17); time.sleep(1.5); garder(f"bulle-reseau{suf}-rust"); vm.souris(*REPOS); time.sleep(.5)
    vm.clic(1584, 17); time.sleep(1); vm.clic(1716, 17); time.sleep(2); garder(f"fleche{suf}-rust"); vm.clic(960, 540); time.sleep(1)
    print(dans_session("journalctl --user -u sni-essai --no-pager -o cat -n 15"), flush=True)
    print(dans_session("journalctl --user -u tippos-barre --no-pager -o cat -n 15"), flush=True)

def vues():
    dans_session("systemd-run --user --collect --quiet --unit=sni-essai /var/tmp/barre/sni_essai"); time.sleep(4)
    print(kde_puis_rust("sombre"), dans_session("systemctl --user status tippos-barre --no-pager -n 20"), flush=True)
    try: gestes_zone()
    except Exception: traceback.print_exc()
    vm.souris(892, 1040); time.sleep(1.5); garder("loupe-rust"); vm.clic(858, 1040); time.sleep(8); vm.souris(*REPOS); garder("fichiers-rust"); lancer = lambda c, n: dans_session(f"systemd-run --user --collect --quiet --unit=essai-{n} {c}")
    lancer("tippos-jeux", "jeux"); lancer("systemsettings", "reglages"); time.sleep(12); garder("fenetres-rust"); vm.clic(824, 1040); time.sleep(2); vm.souris(*REPOS); garder("activee-rust")
    print(dans_session("journalctl --user -u tippos-barre --no-pager -o cat -n 30"), flush=True)
    rust_stop(); plasma("complet"); vm.souris(*REPOS); garder("fenetres-kde"); vm.sh("pkill -u essai dolphin; pkill -u essai -f tippos-jeux; pkill -u essai systemsettings; pkill -u essai -f chrome"); time.sleep(1); vm.souris(892, 1040); time.sleep(1.5); garder("loupe-kde"); vm.souris(*REPOS)
    ecr = re.search(r"Output: \d+ (\S+)", re.sub(r"\x1b\[[0-9;]*m", "", dans_session("systemd-run --user --pipe --wait --collect --quiet kscreen-doctor -o") or "")); ecr = ecr[1] if ecr else "Virtual-1"
    for e in ("1.25", "1.5"): print(dans_session(f"systemd-run --user --pipe --wait --collect --quiet kscreen-doctor output.{ecr}.scale.{e}"), flush=True); time.sleep(3); kde_puis_rust(f"echelle-{e}"); rust_stop()
    dans_session(f"systemd-run --user --pipe --wait --collect --quiet kscreen-doctor output.{ecr}.scale.1"); time.sleep(3)
    plasma("sans barre ni Dock"); rust("-E LANG=ja_JP.UTF-8 -E LC_ALL=ja_JP.UTF-8 "); time.sleep(1); garder("japonais-rust"); rust_stop()
    dans_session("systemd-run --user --wait --collect --quiet /usr/libexec/tippos/apparence clair", 60); time.sleep(4); kde_puis_rust("clair"); rust_stop()
    dans_session("systemd-run --user --wait --collect --quiet /usr/libexec/tippos/apparence sombre", 60); time.sleep(4)

ECHANT = """pid=$(pgrep -u essai -x tippos-barre | head -1)
for i in $(seq 16); do for t in /proc/$pid/task/*; do echo "$(cat $t/comm) $(cut -d' ' -f1-4 $t/syscall)"; done; sleep 0.25; done | sort | uniq -c | sort -rn | head -24"""
def reveils():
    """Qui réveille la barre Rust au repos : réveils par fil, avec chaque source coupée à tour de rôle, et ce que chaque fil attend."""
    plasma("sans barre ni Dock"); vm.souris(*REPOS); poser("/var/tmp/barre/echant.sh", ECHANT)
    for sans in ("", "systeme", "dbus", "dbus,systeme,son"):
        rust(f"-E TIPPOS_SANS={sans} "); time.sleep(15); r = pese(0, 30, "tippos-barre")["tippos-barre"]
        print(f"RÉVEILS sans « {sans} » : {r['reveils']} en 30 s, par fil {r['reveils_par_fil']}, {r['fils']} fils", flush=True)
        if not sans:
            print("ATTENTE des fils (nombre, fil, appel système) :\n" + (vm.sh("bash /var/tmp/barre/echant.sh", 40) or ""), flush=True)
            dans_session("pactl set-sink-volume @DEFAULT_SINK@ 30%"); time.sleep(2); dans_session("pactl set-sink-mute @DEFAULT_SINK@ 1"); time.sleep(2); dans_session("pactl set-sink-mute @DEFAULT_SINK@ 0"); time.sleep(2)
            print("SON (journal de la barre) :", dans_session("journalctl --user -u tippos-barre --no-pager -o cat --since=-12s | grep -E '^son'"), flush=True)
    rust_stop()
def observateur():
    """Notre propre StatusNotifierWatcher SANS plasmashell : on arrête plasmashell, la barre prend le nom, les fausses applis se réinscrivent chez elle, puis mêmes gestes (menu, sous-menu, infobulles, flèche) devant cet observateur."""
    plasma("sans barre ni Dock"); dans_session("systemctl --user stop plasma-plasmashell", 60); time.sleep(3)
    prop = lambda: dans_session("busctl --user list --no-pager | grep -E 'StatusNotifierWatcher|tippos|kded|plasmashell'")
    print("observateur, plasmashell arrêté :", prop(), flush=True)
    rust(); time.sleep(8)
    print("observateur, barre lancée :", prop(), flush=True)
    print(dans_session("busctl --user get-property org.kde.StatusNotifierWatcher /StatusNotifierWatcher org.kde.StatusNotifierWatcher RegisteredStatusNotifierItems"), flush=True)
    vm.souris(*REPOS); garder("observateur-rust")
    try: gestes_zone("-obs")
    except Exception: traceback.print_exc()
    print(dans_session("journalctl --user -u tippos-barre --no-pager -o cat -n 40 | grep -v images"), flush=True)
    rust_stop()

def sousmenu():
    """Menu d'une icône avec la souris SUR la ligne « Plus » (x = 1530, dans le menu qui va de 1433 à 1632) : le sous-menu doit s'ouvrir ; images dans sous-menu*-rust.png."""
    plasma("sans barre ni Dock"); dans_session("systemctl --user stop sni-essai 2>/dev/null; :"); dans_session("systemd-run --user --collect --quiet --unit=sni-essai /var/tmp/barre/sni_essai"); time.sleep(4)
    rust(); time.sleep(2)
    try: gestes_zone("-sm")
    except Exception: traceback.print_exc()
    clic_droit(1618, 17); time.sleep(2.5); vm.souris(1530, 160); time.sleep(2.5); garder("sous-menu-final-rust")
    vm.souris(1700, 160); time.sleep(1.5); garder("sous-menu-final-bis-rust"); vm.clic(960, 700); time.sleep(1)
    rust_stop()

def runs_kde(a, k):
    h, x0 = round(34 * k), round(1920 - 520 * k); z = a[:h, x0:].astype(np.int16)
    fond = np.median(z[4:h - 4], axis=1, keepdims=True); col = (np.abs(z[4:h - 4] - fond).max(2) > 40).any(0); out, d, t, f = [], None, 0, 0
    for i, v in enumerate(col):
        if v:
            if d is None: d = i
            f, t = i, 0
        elif d is not None:
            t += 1
            if t > 3: out.append((d, f)); d = None
    if d is not None: out.append((d, f))
    return [(i, j) for i, j in out if j - i >= 5], z, x0, h
def ecarts_icones(kde, rust, k):
    """Pour chaque forme de la zone KDE (les six premières sont les icônes, le reste l'heure) : écart sans décalage et meilleur décalage (dx, dy) de la barre Rust."""
    runs, a, x0, h = runs_kde(kde, k); b = rust[:h, x0:].astype(np.int16); res = []
    for (i, j) in runs:
        c0, c1 = max(0, i - 3), j + 4; u = a[4:h - 4, c0:c1]; zero = float(np.abs(u - b[4:h - 4, c0:c1]).mean())
        m = min((float(np.abs(u - np.roll(np.roll(b, dy, 0), dx, 1)[4:h - 4, c0:c1]).mean()), dx, dy) for dx in range(-3, 4) for dy in range(-3, 4)); res.append((zero, m[1], m[2], m[0]))
    return res
def echelles():
    """Icônes à 100, 125 et 150 % : KDE une fois, puis la barre Rust avec chaque règle d'arrondi (f, r, c) et chaque décalage horizontal ; l'écart de chaque icône et son meilleur décalage (dx, dy) sont imprimés."""
    ecr = re.search(r"Output: \d+ (\S+)", re.sub(r"\x1b\[[0-9;]*m", "", dans_session("systemd-run --user --pipe --wait --collect --quiet kscreen-doctor -o") or "")); ecr = ecr[1] if ecr else "Virtual-1"
    dans_session("systemctl --user stop sni-essai 2>/dev/null; :"); dans_session("systemd-run --user --collect --quiet --unit=sni-essai /var/tmp/barre/sni_essai"); time.sleep(4)
    sortie = open(f"{o.sortie}/echelles.txt", "a")
    for e in ("1", "1.25", "1.5"):
        k = float(e)
        if e != "1": print(dans_session(f"systemd-run --user --pipe --wait --collect --quiet kscreen-doctor output.{ecr}.scale.{e}"), flush=True); time.sleep(3)
        plasma("complet"); vm.souris(*REPOS); time.sleep(2); kde = calme(); Image.fromarray(kde).save(f"{o.sortie}/ech-{e}-kde.png"); plasma("sans barre ni Dock")
        for a, d in ([("r", "0")] if e == "1" else [(a, d) for a in "frc" for d in ("-0.5", "-0.25", "0", "0.25", "0.5")]):
            rust(f"-E TIPPOS_ZONE_ARRONDI={a} -E TIPPOS_ZONE_DEC={d} "); time.sleep(1.5); b = calme()
            if (a, d) == ("r", "0"): Image.fromarray(b).save(f"{o.sortie}/ech-{e}-rust.png")
            r = ecarts_icones(kde, b, k); ic, tx = r[:6], r[6:]
            s = f"échelle {e} arrondi {a} décalage {d:>5} : icônes {np.mean([x[0] for x in ic]):5.2f}/255 (après décalage {np.mean([x[3] for x in ic]):5.2f}), texte {np.mean([x[0] for x in tx]) if tx else 0:5.2f} ; (dx,dy) " + " ".join(f"{x[1]:+d},{x[2]:+d}" for x in r)
            print(s, flush=True); sortie.write(s + "\n"); sortie.flush()
        rust_stop()
    dans_session(f"systemd-run --user --pipe --wait --collect --quiet kscreen-doctor output.{ecr}.scale.1"); time.sleep(3)

def panneau():
    """Le panneau du son de la barre Rust : ouverture, curseur, sourdine, choix de la sortie (commandes vérifiées avec pactl), images en sombre et en clair, mémoire et réveils panneau ouvert."""
    plasma("sans barre ni Dock"); dans_session("systemctl --user stop sni-essai 2>/dev/null; :"); poser("/var/tmp/barre/pese.py", open(f"{ICI}/pese.py", encoding="utf-8").read())
    dans_session("pactl load-module module-null-sink sink_name=autre sink_properties=device.description=Autre"); dans_session("pactl set-sink-volume @DEFAULT_SINK@ 40%; pactl set-sink-mute @DEFAULT_SINK@ 0")
    pa = lambda c: (dans_session(f"pactl {c}") or "").strip().replace("\n", " ")
    rust(); time.sleep(3); vm.souris(*REPOS)
    ferme = pese(3, 20, "tippos-barre")["tippos-barre"]; print(f"PANNEAU fermé : {ferme['pss']:.1f} Mo, {ferme['reveils']} réveils en 20 s, {ferme['fils']} fils", flush=True)
    vm.clic(1685, 17); time.sleep(2.5); garder("panneau-son-rust")
    ouvert = pese(3, 20, "tippos-barre")["tippos-barre"]; print(f"PANNEAU ouvert, au repos : {ouvert['pss']:.1f} Mo, {ouvert['reveils']} réveils en 20 s, {ouvert['fils']} fils {ouvert['reveils_par_fil']}", flush=True)
    vm.clic(1752, 241); time.sleep(2); print("curseur à 70 % ->", pa("get-sink-volume @DEFAULT_SINK@"), flush=True); garder("panneau-son-curseur-rust")
    vm.clic(1700, 302); time.sleep(2); print("sourdine ->", pa("get-sink-mute @DEFAULT_SINK@"), flush=True); garder("panneau-son-muet-rust")
    vm.clic(1700, 302); time.sleep(1.5); print("sourdine retirée ->", pa("get-sink-mute @DEFAULT_SINK@"), flush=True)
    print("sortie avant :", pa("get-default-sink"), flush=True); vm.clic(1700, 382); time.sleep(2); print("autre sortie ->", pa("get-default-sink"), flush=True); garder("panneau-son-sortie-rust")
    print(dans_session("journalctl --user -u tippos-barre --no-pager -o cat -n 12 | grep -v images"), flush=True)
    vm.clic(960, 700); time.sleep(1); apres = pese(2, 10, "tippos-barre")["tippos-barre"]; print(f"PANNEAU refermé : {apres['pss']:.1f} Mo, {apres['reveils']} réveils en 10 s, {apres['fils']} fils", flush=True)
    dans_session("pactl set-default-sink @DEFAULT_SINK@; pactl set-sink-volume @DEFAULT_SINK@ 40%")
    dans_session("systemd-run --user --wait --collect --quiet /usr/libexec/tippos/apparence clair", 60); time.sleep(4)
    rust(); time.sleep(3); vm.clic(1685, 17); time.sleep(2.5); garder("panneau-son-clair-rust"); vm.clic(960, 700)
    rust_stop(); dans_session("systemd-run --user --wait --collect --quiet /usr/libexec/tippos/apparence sombre", 60); time.sleep(4)

def memoire():
    """Mémoire du système en plus, SANS constante d'un autre banc : même session, plasmashell non relancé entre les mesures, 5 tours de « rien, barre complète, barre sans zone D-Bus ni son, rien » ; PSS de tous les processus regroupés par nom."""
    plasma("sans barre ni Dock"); dans_session("systemctl --user stop sni-essai 2>/dev/null; :"); poser("/var/tmp/barre/pese.py", open(f"{ICI}/pese.py", encoding="utf-8").read()); vm.souris(*REPOS); time.sleep(10)
    cfgs = [("rien", None), ("barre", ""), ("barre sans zone", "-E TIPPOS_SANS=dbus,systeme,son "), ("rien (après)", None)]; res = {n: [] for n, _ in cfgs}
    for tour in range(5):
        for nom, env in cfgs:
            rust_stop(); time.sleep(4)
            if env is not None: rust(env)
            time.sleep(15); r = pese(0, 15, "tippos-barre", "plasmashell", "kwin_wayland"); res[nom].append(r)
            s = r["systeme"]; print(f"── tour {tour + 1}, {nom} : utilisé {r['utilise']:.1f} Mo, PSS total {s['pss_total']:.1f}, tmpfs {s['shmem']:.1f}, noyau (slab) {s['slab']:.1f}, piles noyau {s['pile_noyau']:.1f} ; " + " ; ".join(f"{k} {x['pss']:.1f} Mo ({x['fils']} fils)" for k, x in r.items() if isinstance(x, dict) and "pss" in x), flush=True)
    json.dump(res, open(f"{o.sortie}/memoire.json", "w"), ensure_ascii=False, indent=1)
    med = lambda n, f: statistics.median(f(r) for r in res[n])
    base = lambda f: (med("rien", f) + med("rien (après)", f)) / 2
    sortie = ["| | utilisé (free) | PSS de tous les processus | tmpfs | slab | piles noyau |", "|---|---|---|---|---|---|"]
    for n, _ in cfgs: sortie.append(f"| {n} | " + " | ".join(f"{med(n, f):.1f}" for f in (lambda r: r["utilise"], lambda r: r["systeme"]["pss_total"], lambda r: r["systeme"]["shmem"], lambda r: r["systeme"]["slab"], lambda r: r["systeme"]["pile_noyau"])) + " |")
    for n in ("barre", "barre sans zone"):
        noms = set(res[n][0]["systeme"]["par_nom"]) | set(res["rien"][0]["systeme"]["par_nom"])
        d = {k: med(n, lambda r: r["systeme"]["par_nom"].get(k, 0)) - base(lambda r: r["systeme"]["par_nom"].get(k, 0)) for k in noms}
        sortie.append(f"\n{n} moins « rien » (moyenne avant et après), PSS par nom de processus, en Mo : " + ", ".join(f"{k} {v:+.1f}" for k, v in sorted(d.items(), key=lambda x: -abs(x[1]))[:8]))
        sortie.append(f"{n} : utilisé {med(n, lambda r: r['utilise']) - base(lambda r: r['utilise']):+.1f} Mo, PSS total {med(n, lambda r: r['systeme']['pss_total']) - base(lambda r: r['systeme']['pss_total']):+.1f} Mo")
    sortie.append(f"bruit : « rien » avant contre après, utilisé {med('rien (après)', lambda r: r['utilise']) - med('rien', lambda r: r['utilise']):+.1f} Mo ; écart-type du « utilisé » de « rien » sur 5 tours {statistics.pstdev(r['utilise'] for r in res['rien']):.1f} Mo")
    sortie.append("fils du programme : " + json.dumps(res["barre"][0]["systeme"]["fils"].get("tippos-barre", []), ensure_ascii=False))
    t = "\n".join(sortie); print(t, flush=True); open(f"{o.sortie}/memoire.md", "w").write(t)
    if (g := os.environ.get("GITHUB_STEP_SUMMARY")): open(g, "a").write(t + "\n")
    rust_stop()

def zones(a): return np.concatenate([a[:34, :400].reshape(-1, 3), a[:34, 1760:].reshape(-1, 3), a[1010:1072, 746:1175].reshape(-1, 3)])
def apparition(arreter, demarrer):
    """Temps entre la demande de lancement et la barre et le Dock complets à l'écran, vu de l'extérieur."""
    fin = zones(calme()).astype(np.int16); arreter(); time.sleep(3); calme(5); t = time.monotonic(); vm.envoyer(demarrer)
    while time.monotonic() - t < 60:
        i = zones(ecran()); quand = time.monotonic() - t
        if float((np.abs(fin - i).max(1) > 14).mean()) < .012: return round(quand * 1000)
def loupe(nom, *noms):
    """Huit secondes d'allers-retours sur le Dock, comme une souris à 60 positions par seconde."""
    repos = ecran(); vm.souris(800, 1040); time.sleep(1); a = pese(0, 0, *noms); t = time.monotonic(); n = 0
    while (d := time.monotonic() - t) < 8: vm.souris(round(960 + 160 * np.sin(d * 3)), 1040); n += 1; time.sleep(max(0, n / 60 - (time.monotonic() - t)))
    b = pese(0, 0, *noms); d = time.monotonic() - t; i = ecran(); Image.fromarray(i).save(f"{o.sortie}/pendant-loupe-{nom}.png"); e = ecart(repos[1010:1072, 746:1175], i[1010:1072, 746:1175]); print(f"   loupe, {nom} : {e:.1%} du Dock a changé", flush=True); vm.souris(*REPOS); return {k: round(100 * (b[k]["calcul"] - a[k]["calcul"]) / d, 2) for k in a if k in b and k not in ("utilise", "systeme")}
def session(c): return f"u=$(id -u {COMPTE}); runuser -u {COMPTE} -- env HOME=/home/{COMPTE} XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus {c}"
def mesures():
    m = {v: [] for v in ["base", "mêmes fonctions que le prototype", "prototype"]}; noms = ("plasmashell", "kwin_wayland", "tippos-barre", "pactl")
    for tour in range(3):
        for v in m:
            try:
                rust_stop(); vm.souris(*REPOS)
                if v.startswith("prototype"): plasma("sans barre ni Dock"); rust(fin="-acces" if "Access" in v else "")
                elif v == "base": plasma("sans barre ni Dock")
                else: plasma(v)
                if not tour: garder(f"mesure-{list(m).index(v)}")
                r = pese(40, 60, *noms); assert not v.startswith("prototype") or "tippos-barre" in r, "le prototype ne tourne pas"
                m[v].append(r); print(f"── {tour + 1}, {v} : " + " ; ".join(f"{k} {x['pss']:.1f} Mo, {x['cpu'] / .6:.2f} %, {x['reveils']} réveils" if isinstance(x, dict) and "pss" in x else f"{k} {x}" for k, x in r.items()), flush=True)
            except (Echec, AssertionError) as e: print(f"── {tour + 1}, {v} : MANQUÉ, {e}", flush=True)
            json.dump(m, open(f"{o.sortie}/mesures.json", "w"), ensure_ascii=False, indent=1)
    med = lambda v, f: statistics.median(f(r) for r in m[v]) if m[v] else float("nan"); vide = med("base", lambda r: r["plasmashell"]["pss"]); videu = med("base", lambda r: r["utilise"])  # la base est mesurée dans CETTE session, entre les autres tours (avant : constantes d'un autre banc)
    l = ["| Disposition | plasmashell, PSS | part en plus | barre Rust, PSS | KWin, PSS | mémoire du système en plus | processeur au repos | réveils/min |", "|---|---|---|---|---|---|---|---|"]
    for v in list(m)[1:]:
        g = lambda q, c: med(v, lambda r: r.get(q, {}).get(c, 0)); q = "tippos-barre" if v.startswith("prototype") else "plasmashell"
        l.append(f"| {v} | {g('plasmashell', 'pss'):.1f} | {g('plasmashell', 'pss') - vide:+.1f} | {g('tippos-barre', 'pss') + g('pactl', 'pss'):.1f} | {g('kwin_wayland', 'pss'):.1f} | {med(v, lambda r: r['utilise']) - videu:+.1f} | {g(q, 'cpu') / .6:.2f} % | {g(q, 'reveils'):.0f} |")
    t = "\n".join(l); print(t, flush=True); open(f"{o.sortie}/mesures.md", "w").write(t)
    if (s := os.environ.get("GITHUB_STEP_SUMMARY")): open(s, "a").write(t)

def tout():
    h = functools.partial(http.server.SimpleHTTPRequestHandler, directory=o.programme); threading.Thread(target=http.server.HTTPServer(("127.0.0.1", 8123), h).serve_forever, daemon=True).start()
    vm.demarrer([(o.disque, "Disque")], ram="8G"); attendre(lambda: vm.sh("echo oui", 5) == "oui", 300, "démarrage"); attendre(lambda: vm.sh("systemctl is-active plasmalogin", 5) == "active", 300, "écran de connexion"); print(vm.sh(PREPARER, 60), flush=True)
    poser("/var/tmp/barre/pese.py", open(f"{ICI}/pese.py", encoding="utf-8").read()); d = f"/home/{COMPTE}/.local/share/applications/org.tippos.barre.desktop"; poser(d, open(f"{ICI}/org.tippos.barre.desktop", encoding="utf-8").read()); vm.sh(f"sed s/tippos-barre/tippos-barre-acces/ {d} > {d[:-8]}.acces.desktop; chown {COMPTE}: {d[:-8]}*; chmod 644 {d[:-8]}*; systemctl restart plasmalogin", 60)
    attendre(lambda: vm.sh(f"ls /run/user/$(id -u {COMPTE})/tippos-bureau-pret", 8) and not vm.sh("pgrep -x ksplashqml", 8), 300, "bureau", 1); attendre(lambda: panneaux() == 2, 90, "barre et Dock", 1); print("bureau prêt", flush=True)
    try: attendre(lambda: vm.sh("cat /var/lib/tippos/applis", 5) in ("1", "2", "3"), 480, "applis de base", 3)
    except Echec as e: print(e, flush=True)
    time.sleep(10); dans_session("kbuildsycoca6 2>/dev/null", 60); dans_session("systemctl --user stop plasma-plasmashell", 60); sauver("/var/tmp/barre/0.cfg"); print(vm.sh(f"cat {RC}"), flush=True)
    if "vues" in o.etapes.split(","):
        try: vues()
        except Exception: traceback.print_exc()
    for f in (reveils, observateur, sousmenu, panneau, echelles, memoire):
        if f.__name__ in o.etapes.split(","):
            try: f()
            except Exception: traceback.print_exc()
    if o.mesures: mesures()
try: tout(); code = 0
except Exception: traceback.print_exc(); code = 1; vm.eteinte() or vm.capture("echec")
finally:
    if not vm.eteinte(): print((vm.sh(f"journalctl -b --no-pager -o cat _UID=$(id -u {COMPTE}) | grep -aiE 'tippos-barre|kwin.*(blur|layer|shadow|interface)' | tail -40; coredumpctl --no-pager --no-legend list", 20) or "")[-4000:]); vm.p.kill()
sys.exit(code)

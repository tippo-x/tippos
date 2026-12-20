#!/usr/bin/env python3
"""TEMPORAIRE (retiré avant la PR) : temps d'écran noir au verrouillage, plusieurs variantes de LockScreen.qml dans la même machine.
  verrou_noir.py --disque tippos.raw --sortie verrou [--image nom] [--fin heure]      VERROU_TOURS=3, VERROU_FACTEUR=1
Chaque variante est posée à chaud (montage par-dessus le dossier lockscreen du thème) ; le verrou relit le dossier à chaque Win+L."""
import json, os, socket, subprocess, sys, threading, time, traceback
os.environ["REGARD_FILM"] = "/tmp/regard/film.sock"
import numpy as np
from PIL import Image
import regard as R
from regard import vm, o, LARGEUR, HAUTEUR, Echec, attendre, calme
dans_session = R.dans_session
TOURS = int(os.environ.get("VERROU_TOURS", "3")); FACTEUR = float(os.environ.get("VERROU_FACTEUR", "1"))
DOSSIER = "/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen"
CHEMIN = "system_files" + DOSSIER + "/LockScreen.qml"

class Camera(threading.Thread):
    def __init__(s):
        super().__init__(daemon=True); s.k = socket.socket(socket.AF_UNIX); s.k.connect(os.environ["REGARD_FILM"]); s.f = s.k.makefile("rw"); s.f.readline(); s.demander("qmp_capabilities")
        s.tourne = False; s.fin = False; s.verrou = threading.Lock(); s.images = []; s.vus = 0; s.start()
    def demander(s, c, **a):
        s.f.write(json.dumps({"execute": c, "arguments": a}) + "\n"); s.f.flush()
        while True:
            r = json.loads(s.f.readline())
            if "return" in r or "error" in r: return r
    def run(s):
        while not s.fin:
            if not s.tourne: time.sleep(.005); continue
            try:
                f = "/dev/shm/verrou.ppm"; t = time.monotonic(); r = s.demander("screendump", filename=f)
                if "error" in r: time.sleep(.02); continue
                with open(f, "rb") as h: h.readline(); l, a = map(int, h.readline().split()); h.readline(); b = h.read()
                if (l, a) != (LARGEUR, HAUTEUR): continue
                i = np.frombuffer(b, np.uint8).reshape(a, l, 3)
                with s.verrou:
                    s.vus += 1
                    if not s.images or (len(s.images) < 600 and not np.array_equal(s.images[-1][1], i)): s.images.append((t, i))
            except (OSError, ValueError): time.sleep(.02)
    def tourner(s):
        with s.verrou: s.images, s.vus = [], 0
        s.tourne = True
    def couper(s): s.tourne = False; time.sleep(.1); return s.images

def variantes():
    base = subprocess.run(["git", "show", f"origin/suite:{CHEMIN}"], capture_output=True, text=True, check=True).stdout
    branche = open(CHEMIN, encoding="utf-8").read()
    v = {"origine": (base, "kde", "")}
    if branche != base: v["branche"] = (branche, "kde", "")
    fondu = "    opacity: 0\n    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }\n    Component.onCompleted: opacity = 1\n"
    asynchrone = lambda t: t.replace("        anchors.fill: parent\n        focus: true\n        source: choix[rang]", "        anchors.fill: parent\n        focus: true\n        asynchronous: true\n        source: choix[rang]")
    if fondu in base and asynchrone(base) != base:
        pass
    else: print("variantes non posées", flush=True)
    sonde = base.replace("    Component.onCompleted: opacity = 1\n", """    Component.onCompleted: { opacity = 1; console.warn("VERROU-T complet " + Date.now()); }
    property double sondeDebut: { console.warn("VERROU-T racine " + Date.now()); return Date.now(); }
    property int sondeImages: 0
    property bool sondeFond: false
    Connections { target: root.Window.window; function onFrameSwapped() { root.sondeImages++; if (root.sondeImages <= 2 || root.sondeFond) { console.warn("VERROU-T image" + root.sondeImages + (root.sondeFond ? "-fond " : " ") + Date.now()); root.sondeFond = false; } } }
    Connections { target: typeof wallpaper === "undefined" ? null : wallpaper; function onLoadingChanged() { console.warn("VERROU-T fond-charge " + wallpaper.loading + " " + Date.now()); if (!wallpaper.loading) root.sondeFond = true; } }
""").replace("        onLoaded: if (rang === 2)", "        onLoaded: console.warn(\"VERROU-T ui \" + Date.now())\n        onItemChanged: if (rang === 2 && item)")
    if sonde.count("VERROU-T") == 5: v["sonde-diag"] = (asynchrone(sonde), "kde-sonde", DIAG)
    else: print("sonde non posée", flush=True)
    return v

LEGER = """import QtQuick
// Fond du verrou sans la pile d'images de org.kde.image (QtQuick.Controls) : la même photo, recadrée pareil
Item {
    id: root
    property var configuration
    property string pluginName
    property color accentColor: "transparent"
    readonly property bool loading: image.status === Image.Loading
    readonly property double sondeT: { console.warn("VERROU-T papier " + Date.now()); return 0; }
    Component.onCompleted: console.warn("VERROU-T papier-complet " + Date.now())
    Rectangle { anchors.fill: parent; color: "black" }
    Image {
        id: image
        anchors.fill: parent
        asynchronous: true
        cache: false
        autoTransform: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.width * Screen.devicePixelRatio, root.height * Screen.devicePixelRatio)
        source: "file:///usr/share/wallpapers/TippOS/contents/" + (Application.styleHints.colorScheme === Qt.ColorScheme.Light ? "images" : "images_dark") + "/3840x2160.jpg"
    }
}
"""
META = '{"KPlugin": {"Id": "org.tippos.fondverrou", "Name": "Fond du verrou"}, "KPackageStructure": "Plasma/Wallpaper", "X-Plasma-MainScript": "ui/main.qml"}'
IMAGE = "/usr/share/plasma/wallpapers/org.kde.image/contents/ui"
DIAG = "QT_MESSAGE_PATTERN='%{time boot} %{category} %{message}' QT_LOGGING_RULES='kscreenlocker_greet.debug=true;qt.scenegraph.general=true;qt.rhi.general=true;qt.qml.import=true;kf.package=true'"
def poser(nom, variante):
    texte, fond, env = variante; d = f"/var/tmp/verrou-{nom}"
    vm.sh(f"g={GREET}; umount $g 2>/dev/null; [ -e /var/tmp/kscreenlocker_greet-orig ] || cp -a $g /var/tmp/kscreenlocker_greet-orig")
    if env:              # le verrou démarre par un petit script qui pose ces variables (journal horodaté depuis le démarrage de la machine)
        R.poser("/var/tmp/greet-env", f"#!/bin/sh\nexport {env}\nexec /var/tmp/kscreenlocker_greet-orig \"$@\"\n"); vm.sh(f"mount --bind /var/tmp/greet-env {GREET}")
    # fond : « kde » = org.kde.image ; « kde-sonde » = le même, avec l'heure de sa création dans le journal ; « leger » = LEGER
    vm.sh(f"umount {IMAGE} 2>/dev/null; rm -f /home/essai/.config/kscreenlockerrc")
    if fond == "kde-sonde":
        vm.sh(f"""rm -rf /var/tmp/papier; cp -a {IMAGE} /var/tmp/papier; f=/var/tmp/papier/main.qml
sed -i 's|^    id: root$|&\\n    readonly property double sondeT: {{ console.warn("VERROU-T papier " + Date.now()); return 0; }}|; s|^    Component.onCompleted: {{$|&\\n        console.warn("VERROU-T papier-complet " + Date.now());|' $f; grep -c VERROU-T $f; mount --bind /var/tmp/papier {IMAGE}""")
    if fond == "leger":
        p = "/home/essai/.local/share/plasma/wallpapers/org.tippos.fondverrou"
        vm.sh(f"mkdir -p {p}/contents/ui"); R.poser(f"{p}/contents/ui/main.qml", LEGER); R.poser(f"{p}/metadata.json", META)
        vm.sh(f"printf '[Greeter]\\nWallpaperPlugin=org.tippos.fondverrou\\n' > /home/essai/.config/kscreenlockerrc; chown -R essai:essai /home/essai/.local /home/essai/.config/kscreenlockerrc; chmod 644 {p}/contents/ui/main.qml {p}/metadata.json")
    vm.sh(f"umount {DOSSIER} 2>/dev/null; rm -rf {d}; cp -a {DOSSIER} {d}")
    R.poser(f"{d}/LockScreen.qml", texte); vm.sh(f"chmod 644 {d}/LockScreen.qml; mount --bind {d} {DOSSIER}; restorecon -R {d} 2>/dev/null; true")

def analyser(im, t0):
    lum = [float(i[::4, ::4].mean()) for _, i in im]; ms = [(t - t0) * 1000 for t, _ in im]; z = im[-1][1][::4, ::4].astype(np.int16)
    k = next((k for k in range(len(im)) if ms[k] >= 0 and lum[k] < 6), None)
    if k is None: noir, debut, fin = 0.0, None, None
    else:
        e = next((e for e in range(k + 1, len(im)) if lum[e] >= 6), len(im) - 1); noir, debut, fin = ms[e] - ms[k], ms[k], ms[e]
    complet = next((ms[j] for j in range(len(im)) if ms[j] >= 0 and lum[j] >= 6 and float(np.abs(im[j][1][::4, ::4].astype(np.int16) - z).mean()) < 2.5), None)
    return dict(noir=round(noir), noir_debut=debut and round(debut), fond=fin and round(fin), complet=complet and round(complet), images=len(im), lum_fin=round(lum[-1], 1)), k

def sonde_journal(depuis):
    t = vm.sh(f"journalctl --no-pager -o cat --since @{depuis:.0f} | grep -a 'VERROU-T' | sed 's/.*VERROU-T //'", 20) or ""
    p = vm.sh("p=$(pgrep -n -f kscreenlocker_greet); [ -n \"$p\" ] && echo $(awk '{print $22}' /proc/$p/stat) $(getconf CLK_TCK) $(cut -d' ' -f1 /proc/uptime) $(date +%s.%N)", 10) or ""
    ev = {}
    for l in t.splitlines():
        m = l.split()
        if len(m) >= 2 and m[-1].isdigit(): ev.setdefault(" ".join(m[:-1]), int(m[-1]))
    if (x := p.split()) and len(x) == 4:
        st, hz, up, now = int(x[0]), int(x[1]), float(x[2]), float(x[3]); ev["processus"] = int((now - (up - st / hz)) * 1000)
    if "processus" in ev: d = ev["processus"]; return {k: v - d for k, v in sorted(ev.items(), key=lambda a: a[1])}
    return ev

def verrouiller(nom, tour):
    vm.souris(*R.REPOS); calme(10); depuis = float(vm.sh("date +%s.%N", 10) or time.time()) - 1
    cam.tourner(); attendre(lambda: cam.images, 5, "caméra", .02); t0 = time.monotonic(); vm.touche("meta_l", "l")
    while time.monotonic() - t0 < 15:
        time.sleep(.05)
        if time.monotonic() - t0 > 5 and time.monotonic() - cam.images[-1][0] > 1.5: break
    im = cam.couper(); r, k = analyser(im, t0); r.update(variante=nom, tour=tour, verrou=R.verrouillee())
    finale = im[-1][1][::4, ::4].astype(np.int16); finales.setdefault(nom, finale)
    if "origine" in finales: r["ecart_origine"] = round(float(np.abs(finale - finales["origine"]).mean()), 2)
    if nom.startswith("sonde"):
        r["sonde"] = sonde_journal(depuis)
        p = vm.sh("p=$(pgrep -n -f kscreenlocker_greet); echo $(awk '{print $22}' /proc/$p/stat) $(getconf CLK_TCK)", 10) or ""
        print("   démarrage du verrou (s depuis le démarrage de la machine) :", p, flush=True)
        print(vm.sh(f"journalctl --no-pager -o short-monotonic --since @{depuis:.0f} | grep -a kscreenlocker_greet | grep -av 'no notify signal' | head -n 200", 20), flush=True)
    d = f"{o.sortie}/{nom}-{tour}"; os.makedirs(d, exist_ok=True)
    for j in sorted({0, len(im) - 1, *([k, min(k + 1, len(im) - 1)] if k is not None else [])} | set(range(0, len(im), max(1, len(im) // 10)))):
        Image.fromarray(im[j][1][::2, ::2]).save(f"{d}/{(im[j][0] - t0) * 1000:06.0f}.jpg", quality=80)
    print("── " + json.dumps(r, ensure_ascii=False), flush=True); resultats.append(r)
    vm.sh("loginctl unlock-sessions", 10)
    try: attendre(lambda: not R.verrouillee(), 20, "déverrouillage", .5)
    except Echec as e: print("   ", e, flush=True)
    time.sleep(2); calme(15)

resultats, finales = [], {}
try:
    os.makedirs("/tmp/regard", exist_ok=True); vm.demarrer([(o.disque, "Disque")], ram="8G"); attendre(lambda: vm.sh("echo oui", 5) == "oui", 240, "démarrage du système")
    attendre(lambda: vm.sh("systemctl is-active plasmalogin", 5) == "active", 240, "écran de connexion"); vm.sh(R.PREPARER, 60)
    R.poser("/var/tmp/regard/fenetres.js", R.FENETRES_JS); R.poser("/var/tmp/regard/fenetres.sh", R.FENETRES_SH)
    vm.sh(f"""mkdir -p /etc/environment.d; echo KWIN_EFFECTS_FORCE_ANIMATIONS=1 > /etc/environment.d/90-film.conf; systemctl stop tippos-applis 2>/dev/null; systemctl mask tippos-applis 2>/dev/null
h=/home/essai/.config; mkdir -p $h; printf '[KDE]\\nAnimationDurationFactor={FACTEUR:g}\\n' > $h/kdeglobals; chown -R essai:essai $h; systemctl restart plasmalogin""", 90)
    R.bureau_pret("fr_FR"); time.sleep(8); vm.sh("pkill -f tippos-bienvenue"); calme(30); cam = Camera()
    print("   rendu :", vm.sh("rpm -q kscreenlocker plasma-workspace kwin qt6-qtdeclarative", 10), flush=True)
    GREET = vm.sh("rpm -ql kscreenlocker | grep '/kscreenlocker_greet$' | head -1", 10) or "/usr/libexec/kscreenlocker_greet"; print("   verrou :", GREET, flush=True)
    print("   dates des fichiers :", vm.sh(f"stat -c '%Y %n' {DOSSIER}/LockScreen.qml /usr/lib64/qt6/qml/org/tippos/seance/Commun.qml /usr/share/plasma/wallpapers/org.kde.image/contents/ui/main.qml", 10), flush=True)
    v = variantes(); print("   variantes :", list(v), flush=True)
    poser("origine", v["origine"]); verrouiller("origine", "froid")        # premier verrou : rien en cache
    for tour in range(1, TOURS + 1):
        for nom in v:
            if time.time() > o.fin - 120: raise Echec("plus assez de temps")
            poser(nom, v[nom]); verrouiller(nom, tour)
except Echec as e: print("interrompu :", e, flush=True)
except Exception: traceback.print_exc()
finally:
    lignes = []
    for nom in dict.fromkeys(r["variante"] for r in resultats):
        rs = [r for r in resultats if r["variante"] == nom and r["tour"] != "froid"]
        if rs: lignes.append(f"{nom:12} noir médian {np.median([r['noir'] for r in rs]):5.0f} ms  [{', '.join(str(r['noir']) for r in rs)}]   fond visible {np.median([r['fond'] or 0 for r in rs]):5.0f}   complet {np.median([r['complet'] or 0 for r in rs]):5.0f}")
    lignes += [json.dumps(r, ensure_ascii=False) for r in resultats]
    try: print("   cache du verrou :", vm.sh("ls -la /home/essai/.cache/kscreenlocker_greet/qmlcache 2>&1 | head; du -sh /home/essai/.cache/kscreenlocker_greet 2>&1", 10), flush=True)
    except Echec: pass
    try: j = vm.sh("journalctl -b --no-pager -o short-monotonic | grep -ai 'kscreenlocker\\|lockscreen\\|VERROU' | tail -n 80", 30) or ""
    except Echec: j = ""
    t = "\n".join([f"{o.image}, animations x{FACTEUR:g}", *lignes]); open(f"{o.sortie}/mesures.txt", "w").write(t + "\n\n═══ journal ═══\n" + j + "\n"); print("\n" + t + "\n" + j)
    if (r := os.environ.get("GITHUB_STEP_SUMMARY")): open(r, "a").write("```\n" + vm.propre(t) + "\n```\n")
    if not vm.eteinte(): vm.p.kill()

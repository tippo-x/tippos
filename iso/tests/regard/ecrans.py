#!/usr/bin/env python3
"""Visite photographiée à DEUX écrans de définitions et d'échelles différentes (2560x1440 à 150 % + 1920x1080 à 100 %).
  ecrans.py --disque tippos.raw --sortie captures [--image nom affiché] [--fin heure limite] [--xwayland "Groupe/Cle=valeur"]
Même machine que regard.py, mais le GPU virtuel a deux sorties (virtio-vga, max_outputs=2). Rien dans l'image n'est modifié.
Chaque scène est photographiée sur les DEUX écrans (A = 2560x1440 à 150 %, B = 1920x1080 à 100 %). --xwayland : réglage de kwinrc à essayer pour les applis X11 (deuxième passe)."""
import argparse, base64, json, os, re, subprocess, sys, time, traceback
ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(ICI, "../../../essais")); os.environ["PATH"] = f"{ICI}/machine:{os.environ['PATH']}"
import numpy as np
from PIL import Image
from vm import VM, Echec, attendre
from planche import planche

p = argparse.ArgumentParser(); p.add_argument("--disque", required=True); p.add_argument("--sortie", required=True); p.add_argument("--image", default="TippOS"); p.add_argument("--fin", type=float, default=time.time() + 1800); p.add_argument("--xwayland", default=""); p.add_argument("--xwayland-demarrage", default=""); o = p.parse_args()
COMPTE = "essai"
MODES = {"A": (2560, 1440, 1.5), "B": (1920, 1080, 1.0)}          # écran A = principal (à gauche), écran B à sa droite
vm = VM("/tmp/ecrans", o.sortie); vues, constats, debut = [], [], time.monotonic(); GEO = {}          # GEO[lettre] = (nom KWin, x, y, largeur logique, hauteur logique, échelle)

FENETRES_JS = """var f = workspace.windowList().filter(w => !w.deleted && !w.minimized).map(w => [String(w.internalId), String(w.resourceClass), String(w.caption), Math.round(w.x), Math.round(w.y), Math.round(w.width), Math.round(w.height), (function () { try { return String(w.output.name) } catch (x) { return "" } })()]);
var e = [], c = [0, 0];
try { e = workspace.screens.map(s => [String(s.name), s.geometry.x, s.geometry.y, s.geometry.width, s.geometry.height, s.devicePixelRatio]) } catch (x) {}
try { c = [Math.round(workspace.cursorPos.x), Math.round(workspace.cursorPos.y)] } catch (x) {}
console.error("REGARD-MARQUE " + JSON.stringify({f: f, c: c, e: e}))"""
FENETRES_SH = r"""m=$1; f=/tmp/regard-$m.js; sed "s/MARQUE/$m/" /var/tmp/regard/fenetres.js > $f
n=$(busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting loadScript ss $f regard-$m | cut -d' ' -f2); busctl --user call org.kde.KWin /Scripting/Script$n org.kde.kwin.Script run >/dev/null
busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting unloadScript s regard-$m >/dev/null; rm -f $f"""
PREPARER = f"""systemctl stop uupd.timer tippos-maj-notif.timer 2>/dev/null
mkdir -p /var/tmp/regard /etc/plasmalogin.conf.d /etc/tippos; chmod 755 /var/tmp/regard
hostnamectl hostname tippos; useradd -m -G wheel -c 'Compte essai' {COMPTE} && head -c 24 /dev/urandom | base64 | sed 's/^/{COMPTE}:/' | chpasswd
echo fr:oss > /etc/tippos/clavier; ln -sf ../usr/share/zoneinfo/Europe/Paris /etc/localtime; localectl set-locale LANG=fr_FR.UTF-8
printf '[Autologin]\\nUser={COMPTE}\\nSession=plasma.desktop\\n' > /etc/plasmalogin.conf.d/60-regard.conf; restorecon -R /etc/plasmalogin.conf.d /etc/tippos /etc/localtime; id {COMPTE}"""
if o.xwayland_demarrage:          # réglage de kwinrc posé AVANT l'ouverture de session : KWin démarre avec lui (pas de redémarrage à chaud d'Xwayland)
    g_, c_ = o.xwayland_demarrage.split("=")[0].split("/"); PREPARER += f"\nmkdir -p /home/{COMPTE}/.config; printf '[{g_}]\\n{c_}={o.xwayland_demarrage.split('=', 1)[1]}\\n' >> /home/{COMPTE}/.config/kwinrc; chown -R {COMPTE}: /home/{COMPTE}/.config; restorecon -R /home/{COMPTE}/.config"
# La deuxième sortie du GPU virtuel n'est « branchée » que si une fenêtre d'affichage la demande ; sans écran (-display none) on la force dans le noyau, avant l'ouverture de session.
FORCER = "for c in /sys/class/drm/card*-Virtual-[2-9]; do echo on > $c/status && echo \"forcé : $c\"; done; for c in /sys/class/drm/card*-Virtual-*; do echo \"$c $(cat $c/status) $(cat $c/enabled)\"; done"

def poser(chemin, texte): vm.sh(f"echo {base64.b64encode(texte.encode()).decode()} | base64 -d > {chemin}; chmod 755 {chemin}")
def dans_session(c, delai=30): return vm.sh(f"u=$(id -u {COMPTE}); runuser -u {COMPTE} -- env XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus WAYLAND_DISPLAY=$(ls /run/user/$u | grep -m1 -E '^wayland-[0-9]+$') {c}", delai)
def lancer(c): return dans_session(f"systemd-run --user --collect --quiet {c}")
def etat():
    """Fenêtres, curseur et écrans vus par KWin : {'f': [...], 'c': [x, y], 'e': [[nom, x, y, l, h, échelle]]}"""
    m = f"{time.monotonic_ns():x}"
    r = dans_session(f"bash /var/tmp/regard/fenetres.sh {m}", 15); t = vm.sh(f"for i in 1 2 3 4 5 6 7 8 9 10; do journalctl -b --no-pager -o cat -n 400 | grep -a -m1 'REGARD-{m} ' && break; sleep .2; done", 15) or ""
    if not (g := re.search(r"REGARD-\w+ (\{.*\})", t)): raise Echec(f"KWin ne donne pas la liste des fenêtres ({(r or '')[:120]})")
    return json.loads(g[1])
def fenetres(): return {w[0]: tuple(w[1:]) for w in etat()["f"]}          # id : (classe, titre, x, y, l, h, écran)
def etat_session():
    r = vm.sh(f"for i in $(loginctl list-sessions --no-legend | awk '$3 == \"{COMPTE}\" {{print $1}}'); do loginctl show-session $i -p Type -p Class -p State -p LockedHint --value | tr '\\n' ' '; echo; done", 10) or ""
    return next((l for l in map(str.split, r.splitlines()) if "wayland" in l and "user" in l), [])

# ─── Écrans ───
def tete(n):
    """Image de la sortie n (0 = A, 1 = B), à sa vraie définition."""
    f = f"{vm.d}/tete{n}.ppm"; vm.qmp("screendump", filename=f, device="gpu", head=n)
    with open(f, "rb") as h: h.readline(); l, a = map(int, h.readline().split()); h.readline(); return np.frombuffer(h.read(), np.uint8).reshape(a, l, 3)
def deux(): return {k: tete(i) for i, k in enumerate("AB")}
def ecart(a, b): return 1.0 if a.shape != b.shape else float((np.abs(a.astype(np.int16) - b).max(2) > 10).mean())
def calme(delai=20, tours=4, marge=.0004):
    """Attend la fin des animations sur les deux écrans."""
    fin, n, a = time.monotonic() + delai, 0, deux()
    while n < tours and time.monotonic() < fin:
        time.sleep(.3); b = deux(); n = n + 1 if all(ecart(a[k], b[k]) < marge for k in a) else 0; a = b
    return a
def bulle(base, duree=4):
    """Pour ce qui s'efface tout seul (pastille du volume) : photographie en rafale pendant qu'elle est affichée et garde l'image la plus remplie."""
    fin, mieux = time.monotonic() + duree, (0, None)
    while time.monotonic() < fin or mieux[1] is None:
        i = deux(); e = max(ecart(base[k], i[k]) for k in i)
        if e > mieux[0] or mieux[1] is None: mieux = (e, i)
    return mieux[1]
def regler_ecrans():
    """Pose les définitions, les échelles et la place des deux écrans avec kscreen-doctor, puis lit ce que KWin en a fait."""
    j = None
    def pret():
        nonlocal j; j = json.loads(dans_session("kscreen-doctor -j", 20) or "{}"); return len(j.get("outputs", [])) >= 2 and j
    try: attendre(pret, 60, "deuxième écran", 3)
    except Echec: constats.append("le GPU virtuel ne donne qu'un écran : " + (dans_session("kscreen-doctor -o | sed 's/\\x1b\\[[0-9;]*m//g'", 20) or "")[:300]); raise
    sortie = {x["name"]: x for x in j["outputs"]}; noms = sorted(sortie); (nA, nB) = noms[:2]; lA, hA, sA = MODES["A"]; lB, hB, sB = MODES["B"]
    def mode(n, l, h):          # le mode le plus proche de 60 Hz à cette définition (le GPU virtuel annonce 75 Hz pour la sienne)
        m = [m for m in sortie[n]["modes"] if m["size"]["width"] == l and m["size"]["height"] == h]
        if not m: raise Echec(f"{n} ne propose pas {l}x{h} : {[(m['size']['width'], m['size']['height']) for m in sortie[n]['modes']][:12]}")
        return min(m, key=lambda m: abs(m["refreshRate"] - 60))["id"]
    a = [f"output.{nA}.mode.{mode(nA, lA, hA)}", f"output.{nB}.mode.{mode(nB, lB, hB)}", f"output.{nA}.scale.{sA}", f"output.{nB}.scale.{sB}", f"output.{nA}.position.0,0", f"output.{nB}.position.{round(lA / sA)},0"]
    print("   kscreen-doctor :", dans_session("kscreen-doctor " + " ".join(a), 40), flush=True)
    def bon():
        e = {w[0]: w for w in etat()["e"]}
        return nA in e and nB in e and abs(e[nA][5] - sA) < .01 and abs(e[nB][5] - sB) < .01 and abs(e[nA][3] - lA / sA) <= 1 and e[nB][3] == lB and e[nB][1] >= e[nA][3] - 1
    attendre(bon, 40, "réglage des écrans", 2)
    e = {w[0]: w for w in etat()["e"]}
    for k, n in (("A", nA), ("B", nB)): GEO[k] = (n, *e[n][1:5], e[n][5])
    print("   écrans (nom, x, y, l, h, échelle) :", GEO, flush=True)
def global_(k, px, py):
    """Pixel (px, py) de l'image de l'écran k -> coordonnées logiques du bureau."""
    n, x, y, l, h, s = GEO[k]; return round(x + px / s), round(y + py / s)
def plasma_js(js, delai=30):
    """Exécute un script dans plasmashell (comme barres-ecrans) et rend ce que D-Bus répond."""
    poser("/var/tmp/regard/plasma.js", js); return dans_session("busctl --user --timeout=20 call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s \"$(cat /var/tmp/regard/plasma.js)\"", delai)
DUMP_JS = """var o = [];
panels().forEach(function (p) { var l = []; p.widgetIds.forEach(function (i) { var w = p.widgetById(i), e = {t: w.type, id: i, k: w.globalShortcut};
  if (w.type == "org.kde.plasma.systemtray") { w.currentConfigGroup = ["General"]; e.c = {}; w.configKeys.forEach(function (k) { e.c[k] = w.readConfig(k) }) } l.push(e) });
  o.push({e: p.screen, l: p.location, w: l}) });
var tr = {}; panels().forEach(function (p) { p.widgetIds.forEach(function (i) { var w = p.widgetById(i); if (w.type == "org.kde.plasma.systemtray") { w.currentConfigGroup = ["General"]; var c = {}; w.configKeys.forEach(function (k) { c[k] = w.readConfig(k) }); tr[p.screen] = JSON.stringify(c) } }) });
print(JSON.stringify({meme_zone_d_icones: tr[0] !== undefined && tr[0] === tr[1], ecrans_avec_zone: Object.keys(tr).length, panneaux: o})); "fin" """
def nettete(nom, w, k):
    """Netteté du texte d'une fenêtre : plus grand saut de luminosité d'une lettre à l'autre (un contour net saute d'un pixel à l'autre, un contour étiré par l'agrandissement s'étale)."""
    n, gx, gy, gl, gh, s = GEO[k]; im = tete(0 if k == "A" else 1).astype(np.float32).mean(2)
    x0, y0 = max(0, round((w[2] - gx) * s)), max(0, round((w[3] - gy) * s)); c = im[y0 + round(w[5] * s * .3): y0 + round(w[5] * s * .8), x0 + round(w[4] * s * .1): x0 + round(w[4] * s * .9)]
    if c.size == 0: return
    d = np.abs(np.diff(c, axis=1)); etendue = float(c.max() - c.min()) or 1.0; m = float(np.percentile(d, 99.7)) / etendue; flou = float((d > .2 * etendue).sum() / max(1, (d > .05 * etendue).sum()))
    Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(f"{o.sortie}/ecrans/nettete-{nom}-{k}.png")
    constats.append(f"netteté {nom} sur {k} (échelle {s}) : saut max {m:.3f}, part des vrais contours {flou:.3f}"); print(f"   {constats[-1]}", flush=True)
def souris(x, y):
    W, H = max(g[1] + g[3] for g in GEO.values()), max(g[2] + g[4] for g in GEO.values()); ax = lambda n, v, m: {"type": "abs", "data": {"axis": n, "value": int(v * 32767 / (m - 1))}}
    vm.qmp("input-send-event", events=[ax("x", x, W), ax("y", y, H)])
def sur(k, px=None, py=None):
    """Souris à un endroit de l'écran k (pixels de l'écran, sinon un coin vide du bureau)."""
    n, x, y, l, h, s = GEO[k]; souris(*global_(k, px if px is not None else 330 * s, py if py is not None else 620 * s))
def clic(k, px, py):
    sur(k, px, py); time.sleep(.3)
    for bas in (True, False): evenement({"type": "btn", "data": {"down": bas, "button": "left"}}); time.sleep(.1)
def evenement(*e): vm.qmp("input-send-event", events=list(e))
def appuyer(k, bas): evenement({"type": "key", "data": {"down": bas, "key": {"type": "qcode", "data": k}}}); time.sleep(.08)
def glisser(x0, y0, x1, y1):
    """Prend une fenêtre par sa barre de titre et la dépose ailleurs (coordonnées logiques du bureau)."""
    souris(x0, y0); time.sleep(.4); evenement({"type": "btn", "data": {"down": True, "button": "left"}}); time.sleep(.3)
    for i in range(1, 31): souris(round(x0 + (x1 - x0) * i / 30), round(y0 + (y1 - y0) * i / 30)); time.sleep(.04)
    time.sleep(.4); evenement({"type": "btn", "data": {"down": False, "button": "left"}}); time.sleep(.5)
def icones(k, image):
    """Milieu (en pixels de l'écran) des icônes de la barre, de droite à gauche : heure, centre de contrôle, flèche, son, réseau, batterie."""
    s = GEO[k][5]; z = image[int(8 * s):int(27 * s), image.shape[1] // 2:].astype(np.int16); fond = np.median(z, 0); x = np.flatnonzero((np.abs(z - fond).max(2) > 60).any(0)) + image.shape[1] // 2
    g = np.split(x, np.flatnonzero(np.diff(x) > 12 * s) + 1); return [int(i[0] + i[-1]) // 2 for i in g if len(i)][::-1]

# ─── Captures ───
class Duo:
    def __init__(s): s.n, s.base, s.vide = 0, None, {}; os.makedirs(f"{o.sortie}/ecrans", exist_ok=True)
    def reposer(s, k="A"):
        sur(k); dans_session("systemctl --user stop 'regard-*' 2>/dev/null")
        for essai in range(4):
            f = fenetres(); reste = set(f) - set(s.vide)
            if not reste: break
            if essai: vm.touche("esc")
            time.sleep(1)
        else: constats.append(f"encore ouvert après la fermeture : {', '.join(sorted({f[i][0] or '?' for i in reste}))}"); s.vide = f
        return calme()
    def garder(s, nom, titre, images, raison=""):
        s.n += 1
        for k, im in images.items(): f = f"ecrans/{s.n:02d}-{nom}-{k}.png"; Image.fromarray(im).save(f"{o.sortie}/{f}"); vues.append(("Écran " + ("A, 2560x1440 à 150 %" if k == "A" else "B, 1920x1080 à 100 %"), titre, f, ""))
    def voir(s, nom, titre, action, fermer=None, fenetre=None, change=.004, delai=25, retour="A", base=True, reposer=True, image=None):
        """Une scène, photographiée sur les deux écrans. fenetre : largeur et hauteur logiques minimales (classe en option)."""
        t = time.monotonic(); ok, raison = False, ""
        try:
            if vm.eteinte(): raise Echec("la machine s'est arrêtée")
            if time.time() > o.fin: raise Echec("plus assez de temps")
            action()
            if fenetre:
                l, h, classe = (*fenetre, "")[:3]; attendre(lambda: [w for i, w in fenetres().items() if i not in s.vide and w[4] >= l and w[5] >= h and classe in w[0].lower()], delai, "aucune fenêtre ne s'est ouverte", .4)
            else: attendre(lambda: any(ecart(s.base[k], im) >= change for k, im in deux().items()), delai, "rien n'a changé à l'écran", .4)
            i = image() if image else calme(); e = max(ecart(s.base[k], i[k]) for k in i)
            if base and e < change: raise Echec(f"les écrans sont restés presque pareils ({e:.2%})")
            s.garder(nom, titre, i); ok = True
        except Echec as e:
            raison = str(e)
            try: s.garder(nom + "-MANQUEE", titre, deux()); print(f"   vu : {json.dumps(list(fenetres().values()), ensure_ascii=False)}", flush=True)
            except Echec: pass
            vues.append(("Écran A, 2560x1440 à 150 %", titre, None, raison))
        print(f"── {titre} : {'réussie' if ok else f'MANQUÉE, {raison}'} ({time.monotonic() - t:.0f} s)", flush=True)
        try:
            if fermer: fermer()
            if reposer: s.reposer(retour)
        except Echec as e: print(f"   retour au bureau : {e}", flush=True)
    def bureau(s):
        s.vide = fenetres(); s.base = s.reposer()
        s.garder("bureau", "Bureau", s.base)
        bords = [(w[0], w[6], w[2:6]) for w in s.vide.values() if w[4] > 200 and w[5] < 260]; print(f"   barres et Dock vus par KWin : {json.dumps(bords)}", flush=True)
        constats.append("barres et Dock (classe, écran, x y l h) : " + "; ".join(f"{c}@{e} {g}" for c, e, g in bords))
    def sur_ecran(s, k, nom, titre, action, **kw):
        """Même scène, la souris sur l'écran k d'abord."""
        s.voir(nom, titre, lambda: (sur(k, 330 * GEO[k][5], 620 * GEO[k][5]), time.sleep(.3), action()), retour=k, **kw)
    def panneau(s, k, nom, titre, rang):
        def ouvrir():
            im = tete(0 if k == "A" else 1); x = icones(k, im)
            if len(x) <= rang: raise Echec(f"icône absente de la barre de l'écran {k} ({len(x)} trouvées : {x})")
            clic(k, x[rang], 17 * GEO[k][5]); sur(k)
        s.voir(nom, titre, ouvrir, fenetre=(180, 60), delai=12, retour=k)

def visite():
    dans_session("wpctl set-volume @DEFAULT_AUDIO_SINK@ 40%"); s = Duo(); s.bureau()
    for i in range(3):
        d_ = plasma_js(DUMP_JS); constats.append(f"plasmashell (essai {i}) : {(d_ or '?')[:1800]}"); print(f"   plasmashell : {(d_ or '?')[:1800]}", flush=True)
        if d_ and "systemtray" in d_ and len(d_) > 200: break
        time.sleep(4)
    constats.append("script KWin tippos_ecran_actif : " + (dans_session("busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting isScriptLoaded s tippos_ecran_actif; ls ~/.local/state/tippos/") or "?").replace("\n", " "))
    sur("B"); time.sleep(.3)
    s.voir("menu-B", "Menu (souris sur B)", lambda: (sur("B"), vm.touche("meta_l")), fenetre=(300, 300), retour="B")
    s.voir("menu-A", "Menu (souris sur A)", lambda: (sur("A"), vm.touche("meta_l")), fenetre=(300, 300))
    s.voir("controle-B", "Centre de contrôle (Win+A, souris sur B)", lambda: (sur("B"), vm.touche("meta_l", "q")), fenetre=(250, 250), retour="B")
    s.voir("controle-A", "Centre de contrôle (Win+A, souris sur A)", lambda: (sur("A"), vm.touche("meta_l", "q")), fenetre=(250, 250))
    s.voir("menu-t-A", "Menu du T (Win+X, souris sur A)", lambda: (sur("A"), vm.touche("meta_l", "x")), fenetre=(150, 100))
    s.voir("calendrier-B", "Calendrier (clic sur l'heure de B)", lambda: (sur("B"), clic("B", GEO["B"][3] - 45, 17)), fenetre=(250, 250), retour="B")
    print(f"   icônes de la barre B : {icones('B', s.base['B'])} ; barre A : {icones('A', s.base['A'])}", flush=True)
    for n, t, r in (("controle-icone", "Centre de contrôle (icône de B)", 1), ("reseau", "Panneau Réseau (B)", 4), ("son", "Panneau Son (B)", 3), ("masquees", "Icônes sous la flèche (B)", 2)): s.panneau("B", f"{n}-B", t, r)
    s.panneau("A", "reseau-A", "Panneau Réseau (A)", 4)
    ia, ib = icones("A", s.base["A"]), icones("B", s.base["B"]); constats.append(f"icônes de la barre : {len(ia)} sur A, {len(ib)} sur B" + ("" if len(ia) == len(ib) else " : DIFFÉRENTES"))
    if len(ia) >= 6: s.panneau("B", "batterie-B", "Panneau Batterie (B)", 5)          # la machine virtuelle n'a pas de batterie : la scène n'existe alors ni sur A ni sur B ; la zone d'icônes de B est celle de A (voir « meme_zone_d_icones »)
    s.voir("menu-t-B", "Menu du T (Win+X, souris sur B)", lambda: (sur("B"), vm.touche("meta_l", "x")), fenetre=(150, 100), retour="B")
    s.voir("clic-droit-B", "Clic droit du bureau B", lambda: (sur("B", 700, 420), time.sleep(.3), [(evenement({"type": "btn", "data": {"down": b, "button": "right"}}), time.sleep(.08)) for b in (True, False)]), fenetre=(120, 100), retour="B")
    s.voir("notification", "Notification (souris sur B)", lambda: (sur("B"), lancer("notify-send -a TippOS -i tippos -t 9000 -h boolean:transient:true 'Tout est prêt' 'Ton bureau est à jour. Rien à faire de ton côté.'")), fenetre=(200, 50),
           fermer=lambda: attendre(lambda: not set(fenetres()) - set(s.vide), 20, "la notification reste", 1), retour="B")
    s.voir("volume-B", "Volume (souris sur B)", lambda: (sur("B"), lancer("--unit=regard-volume sh -c 'for i in $(seq 60); do busctl --user call org.kde.plasmashell /org/kde/osdService org.kde.osdService volumeChanged i 55; sleep .5; done'")), change=.0005, retour="B", image=lambda: bulle(s.base))
    # Fenêtres : ouvertes sur A, prises par la barre de titre, déposées sur B, puis ramenées
    def fenetre_deplacee(nom, titre, commande, classe, env=""):
        def ouvrir(): sur("A"); time.sleep(.3); lancer(f"--unit=regard-{nom} {env} {commande}")
        def trouver(): return next((w for i, w in fenetres().items() if i not in s.vide and classe in w[0].lower() and w[4] >= 300), None)
        s.voir(f"{nom}-A", f"{titre} : ouverte sur A", ouvrir, fenetre=(400, 300, classe), delai=45, reposer=False)
        w = trouver()
        if w and nom.startswith("xmessage"): nettete(f"{nom}-ouverte", w, "A")
        if not w: s.reposer("A"); return
        for cible, k in (("B", "B"), ("A", "A")):
            def deposer(cible=cible, k=k):
                w = trouver(); n, gx, gy, gl, gh, gs = GEO[cible]; glisser(w[2] + w[4] // 2, w[3] + 14, gx + gl // 2, gy + 300)
            s.voir(f"{nom}-vers-{cible}", f"{titre} : déposée sur {cible}", deposer, base=False, reposer=False)
            w2 = trouver(); print(f"   {nom} après dépôt : {w2}", flush=True)
            if w2 and nom.startswith("xmessage"): nettete(f"{nom}-{cible}", w2, k)
        s.reposer("A")
    fenetre_deplacee("fichiers", "Fichiers (Wayland)", "dolphin", "dolphin"); fenetre_deplacee("jeux", "Jeux (appli TippOS)", "tippos-jeux", "jeux")
    # Applis X11 : Qt forcé sur xcb, plus ce que l'image offre (xterm, xeyes…) ; passe 1 avec le réglage de l'image, passe 2 avec --xwayland
    d = dans_session("ls /tmp/.X11-unix | head -1 | sed 's/X/:/'") or ":0"; xa = (vm.sh("pgrep -a Xwayland | grep -o -e '-auth [^ ]*' | head -1 | cut -d' ' -f2") or "").strip(); print(f"   DISPLAY X11 : {d}, autorisation : {xa}", flush=True)          # Xwayland refuse les clients sans son fichier d'autorisation
    outils = vm.sh("for c in xterm xeyes xclock xmessage xdpyinfo xrandr xprop steam; do command -v $c || echo \"absent : $c\"; done; flatpak list --app --columns=application 2>/dev/null | head -20") or ""; constats.append("outils X11 : " + outils.replace("\n", " ; "))
    for passe in (1, 2):
        if passe == 2:
            if not o.xwayland: break
            g, c = o.xwayland.split("=")[0].split("/"); v = o.xwayland.split("=", 1)[1]
            print("   réglage X11 :", dans_session(f"kwriteconfig6 --file kwinrc --group {g} --key {c} {v}; qdbus-qt6 org.kde.KWin /KWin reconfigure; sleep 3; pkill Xwayland; sleep 3"), flush=True); time.sleep(5)
        env = f"--setenv=DISPLAY={d} --setenv=XAUTHORITY={xa} --setenv=QT_QPA_PLATFORM=xcb --setenv=GDK_BACKEND=x11"
        constats.append(f"X11 passe {passe} : " + (dans_session(f"DISPLAY={d} XAUTHORITY={xa} xdpyinfo | grep -E 'dimensions|resolution' | tr -s ' ' | tr '\\n' ';'; DISPLAY={d} XAUTHORITY={xa} xrdb -query | grep -i dpi | tr '\\n' ';'; kreadconfig6 --file kwinrc --group Xwayland --key Scale; kreadconfig6 --file kwinrc --group Xwayland --key XwaylandClientsScale", 30) or "?").replace("\n", " ; "))
        # xmessage : un client X11 qui ne sait rien de l'échelle (comme Steam ou un vieux jeu) ; c'est lui qui montre si le système l'agrandit net, flou, ou pas du tout
        fenetre_deplacee(f"xmessage-p{passe}", f"xmessage, client X11 sans échelle (passe {passe})", "xmessage -geometry 800x400 -center 'Netteté : Hello World 0123456789. Le vif renard brun saute par-dessus le chien paresseux.'", "xmessage", f"--setenv=DISPLAY={d} --setenv=XAUTHORITY={xa}")
        fenetre_deplacee(f"x11-fichiers-p{passe}", f"Fichiers en X11 (passe {passe})", "dolphin", "dolphin", env); fenetre_deplacee(f"x11-jeux-p{passe}", f"Jeux en X11 (passe {passe})", "tippos-jeux", "jeux", env)
        if "xterm" in outils and "absent : xterm" not in outils: fenetre_deplacee(f"xterm-p{passe}", f"xterm (passe {passe})", f"xterm -fa Monospace -fs 14 -geometry 70x20 -e 'echo Netteté Hello World 0123456789; sleep 600'", "xterm", f"--setenv=DISPLAY={d} --setenv=XAUTHORITY={xa}")
        if passe == 1 and "absent : xeyes" not in outils and "xeyes" in outils: fenetre_deplacee("xeyes", "xeyes", "xeyes", "xeyes", f"--setenv=DISPLAY={d} --setenv=XAUTHORITY={xa}")

def bureau_pret(delai=240):
    attendre(etat_session, delai, "ouverture de la session", 2)
    attendre(lambda: int(re.sub(r"\D", "", dans_session("timeout 5 qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(panels().length)'", 10) or "") or 0) >= 2, delai, "barre et Dock", 2)
    attendre(lambda: not vm.sh("pgrep -x ksplashqml", 10), delai, "fin de l'écran d'attente", 1)
def note(titre, commande, delai=60):
    with open(f"{o.sortie}/systeme.txt", "a") as f: f.write(f"═══ {titre} ═══\n{vm.sh(commande, delai) or '(rien)'}\n\n")

def tout():
    os.makedirs("/tmp/ecrans", exist_ok=True)
    vm.demarrer([(o.disque, "Disque")], ram="10G", affichage=f"virtio-vga,id=gpu,max_outputs=2,xres={MODES['A'][0]},yres={MODES['A'][1]}"); attendre(lambda: vm.sh("echo oui", 5) == "oui", 240, "démarrage du système")
    attendre(lambda: vm.sh("systemctl is-active plasmalogin", 5) == "active", 240, "écran de connexion"); print(vm.sh(PREPARER, 60), flush=True)
    poser("/var/tmp/regard/fenetres.js", FENETRES_JS); poser("/var/tmp/regard/fenetres.sh", FENETRES_SH)
    print(vm.sh(FORCER, 20), flush=True); vm.sh("systemctl restart plasmalogin", 60); bureau_pret()
    print(f"   bureau prêt après {time.monotonic() - debut:.0f} s", flush=True)
    vm.sh("pkill -f bin/tippos-bienvenue"); regler_ecrans()
    try: attendre(lambda: vm.sh("cat /var/lib/tippos/applis", 5) in ("1", "2", "3"), min(420, max(1, o.fin - time.time() - 900)), "applis de base", 3)
    except Echec as e: constats.append(f"{e} : le menu et le Dock peuvent être incomplets")
    vm.sh("pkill -f bin/tippos-bienvenue; sleep 2"); print(f"   applis de base prêtes après {time.monotonic() - debut:.0f} s", flush=True); calme(30)
    visite()

def principal():
    try: tout()
    except Echec as e: constats.append(f"visite interrompue : {e}")
    except Exception: traceback.print_exc(); constats.append("visite interrompue : erreur du pilote, voir le journal")
    try:
        if not vm.eteinte():
            try: vm.capture("dernier-ecran")
            except Echec: pass
            note("Écrans (kscreen-doctor)", f"u=$(id -u {COMPTE}); runuser -u {COMPTE} -- env XDG_RUNTIME_DIR=/run/user/$u WAYLAND_DISPLAY=$(ls /run/user/$u | grep -m1 -E '^wayland-[0-9]+$') kscreen-doctor -o | sed 's/\\x1b\\[[0-9;]*m//g'; for c in /sys/class/drm/card*-*; do echo \"$c $(cat $c/status) $(cat $c/enabled)\"; done")
            note("Réglages X11 de KWin", "grep -rn -A6 -i xwayland /etc/xdg/kwinrc /home/*/.config/kwinrc; for f in /usr/lib64/libkwin.so.6 /usr/bin/kwin_wayland; do strings -n 6 $f | grep -i -E 'xwayland.*(scale|client)|XwaylandClientsScale|Xwayland/' | sort -u | head -20; done; ls /usr/lib64/qt6/plugins/plasma/kcms/systemsettings/ | grep -i -E 'kscreen|xwayland'")
            note("Son (HDMI en VM)", "aplay -l; for c in /proc/asound/card*/codec#*; do echo $c; head -4 $c; done; lsmod | grep -i -E 'hda|hdmi'; runuser -u essai -- env XDG_RUNTIME_DIR=/run/user/$(id -u essai) wpctl status | head -30; ls /proc/asound/card*/eld* 2>&1 | head")
            note("KWin", f"u=$(id -u {COMPTE}); runuser -u {COMPTE} -- env XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus qdbus-qt6 org.kde.KWin /KWin org.kde.KWin.supportInformation | sed -n '/Screens/,/Compositing/p' | head -80")
            note("Programmes plantés", "coredumpctl --no-pager --no-legend list"); note("Erreurs du bureau", f"journalctl -b --no-pager -o short-monotonic _UID=$(id -u {COMPTE}) -p warning | grep -v REGARD | tail -n 150")
    except Echec as e: constats.append(str(e))
    finally:
        if not vm.eteinte(): vm.p.kill()
    bonnes = sum(bool(v[2]) for v in vues); manques = [v for v in vues if not v[2]]; titre = f"{o.image} : deux écrans, {bonnes} images, {len(manques)} scènes manquées"
    if vues: planche(o.sortie, vues, titre, f"{o.sortie}/planche.jpg")
    l = [f"## {titre}", "", "| Série | Écran | Résultat |", "|---|---|---|"] + [f"| {s} | {n} | **manquée** : {r} |" for s, n, f, r in manques] + ["", *[f"- {c}" for c in constats], f"- durée de la visite : {(time.monotonic() - debut) / 60:.0f} min"]
    t = vm.propre("\n".join(l)) + "\n"; open(f"{o.sortie}/verdict.md", "w").write(t); print("\n" + t)
    if (r := os.environ.get("GITHUB_STEP_SUMMARY")): open(r, "a").write(t)
    sys.exit(0 if not manques and bonnes else 1)
if __name__ == "__main__": principal()

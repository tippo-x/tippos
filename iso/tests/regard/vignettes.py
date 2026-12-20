#!/usr/bin/env python3
"""TEMPORAIRE (retiré avant la PR) : temps d'apparition des aperçus d'un groupe de trois fenêtres dans le Dock, en vrai temps (aucun ralenti).
  vignettes.py --disque tippos.raw --sortie s --image nom --fin heure
VIGNETTES_NOM=avant : nom de la série ; VIGNETTES_DELAIS="1 100" : valeurs de PlasmaToolTips/Delay (plasmarc) essayées à chaud, en alternance avec
le réglage de l'image ; VIGNETTES_TOURS=5. La souris passe d'un point au-dessus du Dock à l'icône de Fichiers ; on regarde la zone au-dessus du Dock.
« apparaît » : la première image où l'infobulle se voit ; « complet » : la dernière image qui change encore (vignettes remplies)."""
import json, os, socket, statistics, threading, time, traceback
os.environ["REGARD_FILM"] = "/tmp/regard/film.sock"
import numpy as np
from PIL import Image
import regard as R
from regard import vm, o, LARGEUR, HAUTEUR, Echec, attendre, fenetres, calme, dans_session, lancer
NOM = os.environ.get("VIGNETTES_NOM", "image"); DELAIS = os.environ.get("VIGNETTES_DELAIS", "").split(); TOURS = int(os.environ.get("VIGNETTES_TOURS", "5"))
lignes, temps, temps_w = [], {}, {}

class Camera(threading.Thread):
    """Deuxième fil QMP : photographie sans arrêt (copie de film.py)."""
    def __init__(s):
        super().__init__(daemon=True); s.k = socket.socket(socket.AF_UNIX); s.k.connect(os.environ["REGARD_FILM"]); s.f = s.k.makefile("rw"); s.f.readline(); s.demander("qmp_capabilities")
        s.ici = "/dev/shm" if os.path.isdir("/dev/shm") else "/tmp"; s.tourne = False; s.fin = False; s.verrou = threading.Lock(); s.images = []; s.vus = 0; s.start()
    def demander(s, c, **a):
        s.f.write(json.dumps({"execute": c, "arguments": a}) + "\n"); s.f.flush()
        while True:
            r = json.loads(s.f.readline())
            if "return" in r or "error" in r: return r
    def run(s):
        while not s.fin:
            if not s.tourne: time.sleep(.005); continue
            try:
                f = f"{s.ici}/vignettes.ppm"; t = time.monotonic(); r = s.demander("screendump", filename=f)
                if "error" in r: time.sleep(.02); continue
                with open(f, "rb") as h: h.readline(); l, a = map(int, h.readline().split()); h.readline(); b = h.read()
                if (l, a) != (LARGEUR, HAUTEUR): continue
                i = np.frombuffer(b, np.uint8).reshape(a, l, 3)
                with s.verrou:
                    s.vus += 1
                    if not s.images or (len(s.images) < 300 and not np.array_equal(s.images[-1][1], i)): s.images.append((t, i))
            except (OSError, ValueError): time.sleep(.02)
    def tourner(s):
        with s.verrou: s.images, s.vus = [], 0
        s.tourne = True
    def couper(s): s.tourne = False; time.sleep(.1); return s.images

def dock():
    return max((w for w in fenetres().values() if w[0] == "plasmashell" and w[3] + w[5] > HAUTEUR - 30 and 30 < w[5] < 200), key=lambda w: w[4])

def preparer():
    os.makedirs("/tmp/regard", exist_ok=True)
    vm.demarrer([(o.disque, "Disque")], ram="8G"); attendre(lambda: vm.sh("echo oui", 5) == "oui", 240, "démarrage du système")
    attendre(lambda: vm.sh("systemctl is-active plasmalogin", 5) == "active", 240, "écran de connexion"); vm.sh(R.PREPARER, 60)
    R.poser("/var/tmp/regard/fenetres.js", R.FENETRES_JS); R.poser("/var/tmp/regard/fenetres.sh", R.FENETRES_SH)
    # Comme sur un vrai PC : KWin garde ses animations (sans carte graphique, il les coupe), à vitesse normale.
    vm.sh("""mkdir -p /etc/environment.d; echo KWIN_EFFECTS_FORCE_ANIMATIONS=1 > /etc/environment.d/90-film.conf; systemctl stop tippos-applis 2>/dev/null; systemctl mask tippos-applis 2>/dev/null
systemctl restart plasmalogin""", 90)
    R.bureau_pret("fr_FR"); time.sleep(8); vm.sh("pkill -f tippos-bienvenue"); calme(30)

def regler(delai):
    if delai == "image": dans_session("kwriteconfig6 --file plasmarc --group PlasmaToolTips --key Delay --delete --notify")
    else: dans_session(f"kwriteconfig6 --file plasmarc --group PlasmaToolTips --key Delay {delai} --notify")
    time.sleep(1)

def un_essai(variante, n, x, y, haut, zone):
    x0, y0, x1, y1 = zone
    vm.souris(x, haut); time.sleep(1.2); calme(8, tours=3)
    cam.tourner(); attendre(lambda: cam.images, 5, "caméra", .01); time.sleep(.05); t0 = time.monotonic(); vm.souris(x, y); time.sleep(2.6); im = cam.couper()
    ref = im[0][1][y0:y1, x0:x1].astype(np.int16); fin = im[-1][1][y0:y1, x0:x1].astype(np.int16)
    part = lambda a, b: float((np.abs(a - b).max(2) > 12).mean())
    apres = [(t, i[y0:y1, x0:x1].astype(np.int16)) for t, i in im if t >= t0]
    vu = next(((t, k) for k, (t, i) in enumerate(apres) if part(i, ref) > .01), None)
    if vu is None: lignes.append(f"{variante:>6} #{n} : aucune infobulle ({len(im)} images)"); return
    stable = [k for k, (t, i) in enumerate(apres) if part(i, fin) > .002]
    complet = apres[stable[-1] + 1][0] if stable and stable[-1] + 1 < len(apres) else apres[-1][0]
    a, c = (vu[0] - t0) * 1000, (complet - t0) * 1000; temps.setdefault(variante, []).append((a, c))
    pas = float(np.median(np.diff([t for t, _ in im]))) * 1000 if len(im) > 2 else 0
    lignes.append(f"{variante:>6} #{n} : apparaît {a:5.0f} ms, complet {c:5.0f} ms  ({len(im)} images, une toutes les {pas:.0f} ms)"); print("── " + lignes[-1], flush=True)
    if n == 0:
        d = f"{o.sortie}/{NOM}-{variante}"; os.makedirs(d, exist_ok=True)
        for t, i in im: Image.fromarray(i[y0 - 40:min(HAUTEUR, y1 + 120), x0:x1]).save(f"{d}/{(t - t0) * 1000:05.0f}.jpg", quality=88)

def wayland(x, y, haut, variantes):
    """Côté plasmashell, à la milliseconde (horodatage de WAYLAND_DEBUG) : de l'arrivée de la souris sur le Dock (wl_pointer.enter) à la demande
    d'ouverture de l'infobulle (get_xdg_surface), puis à sa première image envoyée à KWin (commit). Sans la lenteur de KWin dans la machine virtuelle."""
    dans_session("systemctl --user set-environment WAYLAND_DEBUG=client"); dans_session("systemctl --user restart plasma-plasmashell", 60); time.sleep(20); calme(30)
    for n in range(-1, TOURS):
        for v in variantes:
            regler(v); vm.souris(x, haut); time.sleep(1.5); calme(8, tours=3)
            dans_session(f"logger -t VIGNETTE debut {v} {n}"); vm.souris(x, y); time.sleep(2.2); dans_session(f"logger -t VIGNETTE fin {v} {n}")
    dans_session("systemctl --user unset-environment WAYLAND_DEBUG"); dans_session("systemctl --user restart plasma-plasmashell", 60)
    j = vm.sh("journalctl -b --no-pager -o cat -t VIGNETTE -t plasmashell | grep -a -E 'VIGNETTE|^debut|^fin|wl_pointer#[0-9]+\\.enter\\(|get_xdg_surface|wl_surface#[0-9]+\\.commit\\(\\)' | tail -n 20000", 90) or ""
    open(f"{o.sortie}/{NOM}-wayland.txt", "w").write(j)
    import re
    heure = lambda l: (lambda m: int(m[1]) * 3600 + int(m[2]) * 60 + float(m[3]))(re.search(r"\[(\d+):(\d+):([\d.]+)\]", l))
    seg, res = None, {}
    for l in j.splitlines() + ["debut fin"]:
        if l.startswith("debut ") or l.startswith("fin "):
            if seg and seg[1] >= 0 and seg[2] is not None:
                res.setdefault(seg[0], []).append(((seg[3] - seg[2]) * 1000 if seg[3] else None, (seg[5] - seg[2]) * 1000 if seg[5] else None))
                lignes.append(f"{seg[0]:>6} #{seg[1]} wayland : ouverture demandée {res[seg[0]][-1][0] or -1:5.0f} ms, première image {res[seg[0]][-1][1] or -1:5.0f} ms après l'arrivée sur le Dock")
            seg = None
            if l.startswith("debut ") and len(l.split()) == 3: _, v, n = l.split(); seg = [v, int(n), None, None, None, None]
            continue
        if not seg: continue
        if seg[2] is None and ".enter(" in l and "wl_pointer" in l: seg[2] = heure(l)
        elif seg[2] is not None and seg[3] is None and "get_xdg_surface" in l: seg[3] = heure(l); seg[4] = re.search(r"wl_surface#(\d+)", l)[1]
        elif seg[3] is not None and seg[5] is None and f"wl_surface#{seg[4]}.commit()" in l and "mesa egl" in l: seg[5] = heure(l)
    for v, l in res.items():
        a = [x for x, _ in l if x is not None]; b = [x for _, x in l if x is not None]
        if a and b: temps_w[v] = (statistics.median(a), statistics.median(b), len(l))

try:
    preparer(); cam = Camera(); essai = R.Regard("vignettes", "vignettes"); essai.bureau()
    for k in range(3): lancer(f"--unit=regard-g{k} dolphin --new-window"); time.sleep(2)
    attendre(lambda: sum("dolphin" in w[0].lower() or "fichiers" in w[0].lower() for w in fenetres().values()) >= 3, 60, "trois fenêtres de Fichiers", .5)
    d = dock(); x, y = int(d[2] + 40 + 68), int(min(HAUTEUR - 45, d[3] + d[5] / 2)); haut = d[3] - 380
    zone = (max(0, x - 520), d[3] - 330, min(LARGEUR, x + 520), d[3] - 4); print("   Dock :", d, "icône :", (x, y), "zone :", zone, flush=True)
    vm.souris(*R.REPOS); calme()
    for v in ["image", *DELAIS]: regler(v); un_essai(v, -1, x, y, haut, zone)          # tour d'échauffement, non compté
    temps.clear(); lignes.clear()
    for n in range(TOURS):
        for v in ["image", *DELAIS]:
            if time.time() > o.fin: raise Echec("plus assez de temps")
            regler(v); un_essai(v, n, x, y, haut, zone)
    wayland(x, y, haut, ["image", *DELAIS])
except Echec as e: lignes.append(f"interrompu : {e}")
except Exception: traceback.print_exc(); lignes.append("interrompu : erreur du pilote")
finally:
    bilan = [f"{NOM} ({o.image}) : médianes sur {TOURS} tours"]
    for v, l in temps.items(): bilan.append(f"  Delay={v:>6} : apparaît {statistics.median(a for a, _ in l):5.0f} ms, complet {statistics.median(c for _, c in l):5.0f} ms  (apparaît : {', '.join(f'{a:.0f}' for a, _ in l)})")
    for v, (a, b, n) in temps_w.items(): bilan.append(f"  Delay={v:>6} : plasmashell demande l'ouverture {a:4.0f} ms après l'arrivée sur le Dock, première image {b:4.0f} ms ({n} tours)")
    t = "\n".join(bilan + lignes); print("\n" + t, flush=True); open(f"{o.sortie}/{NOM}.txt", "w").write(t + "\n")
    if (r := os.environ.get("GITHUB_STEP_SUMMARY")): open(r, "a").write("```\n" + t + "\n```\n")
    if not vm.eteinte(): vm.p.kill()

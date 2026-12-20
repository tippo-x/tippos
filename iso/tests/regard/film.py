#!/usr/bin/env python3
"""Le mouvement de TippOS, filmé au ralenti : chaque scène donne une bande d'images horodatées et quelques mesures.
  film.py --disque tippos.raw --sortie film [--image nom] [--fin heure limite]     (mêmes options que regard.py ; FILM_FACTEUR=8 : ralenti, FILM_SCENES=menu,volume : choix ; FILM_BLOCS="fenetre bulles" : groupes joués)
Les serveurs n'ont pas de carte graphique : KWin y coupe ses animations, on les force, et on les ralentit avec le réglage de vitesse de KDE. Une durée écrite en dur
ne ralentit pas : elle se voit tout de suite. Les heures affichées sont ramenées à la vitesse normale."""
import json, os, socket, sys, threading, time, traceback
os.environ["REGARD_FILM"] = "/tmp/regard/film.sock"
import numpy as np
from PIL import Image, ImageDraw
import regard as R
from regard import vm, o, LARGEUR, HAUTEUR, Echec, attendre, fenetres, calme
from planche import ecrire
FACTEUR = float(os.environ.get("FILM_FACTEUR", "8")); BLOCS = os.environ.get("FILM_BLOCS", "").split(); CHOIX = [c for c in os.environ.get("FILM_SCENES", "").split(",") if c]
dans_session, lancer = R.dans_session, R.lancer; scenes, mesures = [], []

class Camera(threading.Thread):
    """Deuxième fil QMP : photographie sans arrêt pendant que le premier agit. Ne garde que les images différentes de la précédente."""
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
            if not s.tourne: time.sleep(.01); continue
            try:
                f = f"{s.ici}/film.ppm"; t = time.monotonic(); r = s.demander("screendump", filename=f)
                if "error" in r: s.refus = getattr(s, "refus", 0) + 1; s.motif = str(r["error"])[:100]; time.sleep(.05); continue
                with open(f, "rb") as h: h.readline(); l, a = map(int, h.readline().split()); h.readline(); b = h.read()
                i = np.frombuffer(b, np.uint8).reshape(a, l, 3)
                if (l, a) != (LARGEUR, HAUTEUR):           # écran d'attente, changement de mode : l'image plus petite est posée sur du noir, on ne la perd pas
                    if l > LARGEUR or a > HAUTEUR: continue
                    j = np.zeros((HAUTEUR, LARGEUR, 3), np.uint8); j[:a, :l] = i; i = j
                with s.verrou:
                    s.vus += 1
                    if not s.images or (len(s.images) < 420 and not np.array_equal(s.images[-1][1], i)): s.images.append((t, i))
            except (OSError, ValueError): time.sleep(.05)
            except Exception as e: s.erreurs = getattr(s, "erreurs", 0) + 1; s.derniere = repr(e)[:120]; time.sleep(.05)
    def tourner(s):
        with s.verrou: s.images, s.vus = [], 0
        s.tourne = True
    def couper(s): s.tourne = False; time.sleep(.15); return s.images

def filmer(nom, titre, action, duree=0, repos=.5, marge=0, zone=None, maxi=9):
    """action() pendant que la caméra tourne, puis jusqu'au calme (aucun changement pendant `repos` s x facteur/4). Écrit la bande et les mesures."""
    if CHOIX and not any(nom.startswith(c) for c in CHOIX): action(); time.sleep(.5 * FACTEUR / 4 + .5); return
    if time.time() > o.fin: raise Echec("plus assez de temps")
    try:
        cam.tourner(); attendre(lambda: cam.images, 5, "caméra", .02); t0 = time.monotonic(); action(); t1 = time.monotonic(); calme_s = max(repos, .22 * FACTEUR)
        while time.monotonic() - t0 < max(duree, maxi):
            time.sleep(.05); d = cam.images[-1][0]
            if len(cam.images) > 1 and time.monotonic() - d > calme_s and time.monotonic() - t0 > duree: break
        im = cam.couper(); mesurer(nom, titre, im, t0, t1 - t0)
        if nom == "session": print(f"   caméra : {len(im)} images, {cam.vus} prises, refus {getattr(cam, 'refus', 0)} ({getattr(cam, 'motif', '')}), erreurs {getattr(cam, 'erreurs', 0)} ({getattr(cam, 'derniere', '')})", flush=True)
    except Echec as e: cam.tourne = False; print(f"── {nom} : MANQUÉE, {e}", flush=True); mesures.append(f"{nom:34} MANQUÉE : {e}")

def mesurer(nom, titre, im, t0, pris):
    petit = [(t, i[::3, ::3].astype(np.int16)) for t, i in im]; a, z = petit[0][1], petit[-1][1]; pas = [0] + [float((np.abs(petit[k][1] - petit[k - 1][1]).max(2) > 6).mean()) for k in range(1, len(petit))]
    touche = np.zeros(a.shape[:2], bool)
    for _, i in petit[1:]: touche |= np.abs(i - a).max(2) > 6
    if touche.sum() < 12: print(f"── {nom} : rien ne bouge", flush=True); mesures.append(f"{nom:34} RIEN NE BOUGE"); return
    y, x = np.where(touche); bx = [max(0, x.min() * 3 - 24), max(0, y.min() * 3 - 24), min(LARGEUR, x.max() * 3 + 27), min(HAUTEUR, y.max() * 3 + 27)]
    total = np.abs(z - a).sum() or 1; avance = [1 - float(np.abs(i - z).sum()) / total for _, i in petit]          # 0 au départ, 1 à la fin ; plus de 1 ou un recul = rebond
    ms = [(t - t0) * 1000 / FACTEUR for t, _ in petit]; bouge = [k for k in range(1, len(petit)) if pas[k] > .00002]
    if not bouge: mesures.append(f"{nom:34} RIEN NE BOUGE"); return
    aller_retour = total < .5 * max(float(np.abs(i - a).sum()) for _, i in petit)
    if aller_retour:              # arrivée proche du départ (fenêtre qui part puis revient, pile de notifications, plein écran, mois du calendrier) : l'avancement se lit au mouvement cumulé, et « recul » n'a pas de sens
        cum = np.cumsum(pas); avance = [float(c / (cum[-1] or 1)) for c in cum]
    p95 = next((k for k in range(len(petit)) if avance[k] >= .95), len(petit) - 1); tard = np.zeros(a.shape[:2], bool)
    for k in range(p95 + 1, len(petit)): tard |= np.abs(petit[k][1] - petit[k - 1][1]).max(2) > 14
    ty, tx = np.where(tard); zt = f"tardif {tx.min()*3},{ty.min()*3}-{tx.max()*3},{ty.max()*3} ({tard.mean():.2%})" if tard.sum() > 25 else ""
    recul = max((max(avance[:k + 1]) - avance[k] for k in range(len(avance))), default=0); marque_recul = "aller-retour" if aller_retour else f"{recul:5.1%}"
    lum = [float(i.mean()) for _, i in petit]; noir, k = 0, 0
    while k < len(petit):                                      # plus longue plage d'écran noir (moins de 6/255 en moyenne) entre deux images claires
        if lum[k] < 6:
            e = k
            while e + 1 < len(petit) and lum[e + 1] < 6: e += 1
            noir = max(noir, (ms[min(e + 1, len(petit) - 1)] - ms[k]) if k > 0 or e + 1 < len(petit) else 0); k = e + 1
        else: k += 1
    zt += f"  noir {noir:.0f} ms (réel {noir * FACTEUR:.0f})" if noir > 60 else ""
    ligne = f"{nom:34} début {ms[bouge[0]]:6.0f}  95% {ms[p95]:6.0f}  fin {ms[bouge[-1]]:6.0f}  images {len(im):3}/{cam.vus:3}  recul {marque_recul:>12}  {zt}"
    mesures.append(ligne); print("── " + ligne, flush=True)
    d = f"{o.sortie}/{nom}"; os.makedirs(d, exist_ok=True); debut, fin = bouge[0] - 1, bouge[-1]; n = 8; l = fin - debut + 1
    # les images de la bande sont prises à intervalles égaux dans le temps : le rythme se lit comme un film
    if l > n:
        cibles = np.linspace(petit[debut][0], petit[fin][0], n); choix = sorted({min(range(debut, fin + 1), key=lambda k: abs(petit[k][0] - c)) for c in cibles} | {debut, fin})
    else: choix = list(range(debut, fin + 1))
    for k in range(debut, fin + 1):
        if k in choix or (fin - debut) < 60 or k % 3 == 0: Image.fromarray(im[k][1][bx[1]:bx[3], bx[0]:bx[2]]).save(f"{d}/{ms[k]:05.0f}.jpg", quality=90)
    scenes.append((nom, titre, ligne[35:], [(ms[k], avance[k], Image.fromarray(im[k][1][bx[1]:bx[3], bx[0]:bx[2]])) for k in choix]))
    if len(scenes) == 4: page()

pages = 0
def page():
    """Quatre scènes par page, une ligne chacune."""
    global pages, scenes
    if not scenes: return
    pages += 1; C, H, M = 244, 236, 8; p = Image.new("RGB", (9 * (C + M) + M, len(scenes) * (H + 60) + M), "#16161d"); d = ImageDraw.Draw(p); y = M
    for nom, titre, ligne, vues in scenes:
        ecrire(d, (M, y), f"{titre}   [{nom}]", 19, "#9db2ff", True); ecrire(d, (700, y + 2), " ".join(ligne.split()), 15, "#b8b8c8")
        for i, (ms, av, v) in enumerate(vues[:9]):
            e = min(C / v.width, H / v.height); w = v.resize((max(1, int(v.width * e)), max(1, int(v.height * e))), Image.LANCZOS); p.paste(w, (M + i * (C + M), y + 26)); ecrire(d, (M + i * (C + M), y + 28 + w.height), f"{ms:.0f} ms  {av:.0%}", 14, "#e8e8f0")
        y += H + 60
    p.save(f"{o.sortie}/film-{pages:02d}.jpg", quality=90); scenes = []

# ─── Actions ───
def rac(nom): dans_session(f"busctl --user call org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component invokeShortcut s '{nom}'")
def coin(): vm.souris(*R.REPOS)
def dock():
    w = max((w for w in fenetres().values() if w[0] == "plasmashell" and w[3] + w[5] > HAUTEUR - 30 and 30 < w[5] < 200), key=lambda w: w[4]); return w
def tache(n):
    """Milieu de la n-ième icône du Dock, trouvée sur l'image (0 : le T)."""
    x0, y0, l, h = dock()[2:6]; pas = 68; return int(x0 + 40 + n * pas), int(min(HAUTEUR - 45, y0 + h / 2))
def icone(rang): x = essai.icones(); return x[rang] if len(x) > rang else None
def clic(x, y): vm.souris(x, y); vm.qmp("input-send-event", events=[{"type": "btn", "data": {"down": True, "button": "left"}}]); time.sleep(.06); vm.qmp("input-send-event", events=[{"type": "btn", "data": {"down": False, "button": "left"}}])

def panneau(nom, titre, ouvrir, fermer=None, dedans=None):
    filmer(f"{nom}-ouvre", f"{titre} : ouverture", ouvrir)
    if dedans: dedans()
    filmer(f"{nom}-ferme", f"{titre} : fermeture", fermer or (lambda: vm.touche("esc"))); essai.reposer()
def barre(rang):
    x = icone(rang); vm.souris(x, 17); time.sleep(.3); return lambda: clic(x, 17)

def tout_filmer():
    global essai
    dans_session("wpctl set-volume @DEFAULT_AUDIO_SINK@ 40%"); essai = R.Regard("film", "film"); essai.bureau(); print("   icônes :", essai.icones(), "Dock :", dock(), flush=True)
    def bloc(f):
        try: f()
        except Echec as e: print(f"   {f.__name__} : {e}", flush=True); mesures.append(f"{f.__name__} : interrompu, {e}")
        except Exception as e: traceback.print_exc(); mesures.append(f"{f.__name__} : erreur du pilote, {e}")
        try: vm.touche("esc"); essai.reposer()
        except Echec as e: print(f"   retour : {e}", flush=True)
    def menus():
        panneau("menu", "Menu", lambda: vm.touche("meta_l"))
        panneau("controle", "Centre de contrôle", barre(1))
        def mois(): filmer("calendrier-mois", "Calendrier : mois suivant", lambda: vm.touche("pgdn"))
        panneau("calendrier", "Calendrier", barre(0), dedans=mois)
        panneau("reseau", "Réseau", barre(4)); panneau("son", "Son", barre(3)); panneau("batterie", "Batterie", barre(5)); panneau("fleche", "Icônes masquées", barre(2))
    def enchaine():
        a, b = icone(0), icone(1); clic(a, 17); time.sleep(.35 * FACTEUR); filmer("passe-calendrier-controle", "Du calendrier au centre de contrôle", lambda: clic(b, 17))
        vm.touche("esc"); essai.reposer(); a, b = icone(3), icone(4); clic(a, 17); time.sleep(.35 * FACTEUR); filmer("passe-son-reseau", "Du son au réseau (même fenêtre)", lambda: clic(b, 17))
    def presse():
        dans_session("busctl --user call org.kde.klipper /klipper org.kde.klipper.klipper setClipboardContents s 'Bonjour'"); vm.souris(900, 420)
        panneau("presse-papiers", "Presse-papiers", lambda: vm.touche("meta_l", "v"))
    def bulles():
        note = lambda t: lancer(f"notify-send -a TippOS -i tippos -t {int(1500 * FACTEUR ** .5)} -h boolean:transient:true '{t}' 'Ton bureau est à jour. Rien à faire de ton côté.'")
        filmer("volume", "Volume : arrivée puis départ", lambda: vm.touche("volumeup"), duree=3, maxi=14); filmer("volume-deux", "Volume : deux appuis", lambda: (vm.touche("volumeup"), time.sleep(.3), vm.touche("volumeup")), duree=3, maxi=14)
    def notifs():
        ids = []
        def note(t, ms=120000): ids.append((dans_session(f"notify-send -p -a TippOS -i tippos -t {ms} -h boolean:transient:true '{t}' 'Ton bureau est à jour. Rien à faire de ton côté.'", 20) or "").strip().split("\n")[-1])
        def ferme(i): dans_session(f"busctl --user call org.freedesktop.Notifications /org/freedesktop/Notifications org.freedesktop.Notifications CloseNotification u {i}", 20)
        filmer("notif-seule-arrive", "Une notification seule : arrivée", lambda: note("Tout est prêt"), duree=1, maxi=14, repos=.3)
        filmer("notif-seule-part", "Une notification seule : départ", lambda: ferme(ids[0]), duree=1, maxi=14, repos=.3); essai.reposer(); ids.clear()
        note("Première"); time.sleep(1.5 * FACTEUR ** .5)
        filmer("notif-pile-deux", "Pile : la deuxième arrive", lambda: note("Seconde"), maxi=14, repos=.3); time.sleep(1.5 * FACTEUR ** .5)
        filmer("notif-pile-trois", "Pile : la troisième arrive", lambda: note("Troisième"), maxi=14, repos=.3); time.sleep(1.5 * FACTEUR ** .5)
        filmer("notif-pile-part-une", "Pile : la plus ancienne part", lambda: ferme(ids[0]), duree=1, maxi=14, repos=.3); time.sleep(1.5 * FACTEUR ** .5)
        filmer("notif-pile-part", "Pile : les deux autres partent ensemble", lambda: (ferme(ids[1]), ferme(ids[2])), duree=1, maxi=14, repos=.3); essai.reposer()
    def groupe():
        x, y = tache(1)
        for k in range(3): lancer(f"--unit=regard-g{k} dolphin --new-window"); time.sleep(2 * FACTEUR / 4)
        attendre(lambda: sum("dolphin" in w[0].lower() or "fichiers" in w[0].lower() for w in fenetres().values()) >= 3, 60, "trois fenêtres de Fichiers", .5); coin(); calme()
        vm.souris(x, y - 200); time.sleep(.4); filmer("groupe-apercu", "Groupe de trois fenêtres : les aperçus", lambda: vm.souris(x, y), duree=3.5)
        filmer("groupe-clic", "Groupe : clic sur l'icône", lambda: clic(x, y), duree=4, maxi=14); coin(); calme()
        filmer("groupe-clic2", "Groupe : second clic", lambda: (vm.souris(x, y), clic(x, y)), duree=4, maxi=14); coin(); calme()
        filmer("groupe-apercu-ferme", "Groupe : la souris part", coin, duree=2)
        for _ in range(3): rac("Window Close"); time.sleep(1.5)
        calme()
    def libre():
        a = fenetres(); lancer("--unit=regard-libre tippos-aide")
        filmer("libre-lance", "Appli non épinglée : elle s'ouvre, l'icône arrive", lambda: None, duree=7, maxi=30)
        attendre(lambda: any("aide" in w[0].lower() for w in fenetres().values()), 45, "l'Aide ne s'ouvre pas", .5); calme(); d = dock(); n = round((d[4] - 80) / 68); x, y = tache(n); print("   icône non épinglée : rang", n, x, y, flush=True)
        vm.souris(x, y); time.sleep(.6); filmer("libre-clic-reduit", "Non épinglée : clic, elle se réduit", lambda: clic(x, y), duree=4.5); filmer("libre-clic-rend", "Non épinglée : clic, elle revient", lambda: clic(x, y), duree=4.5)
        coin(); calme(); filmer("libre-ferme", "Non épinglée : fermer, l'icône part", lambda: rac("Window Close"), duree=4, maxi=14); coin(); calme()
    def agrandie():
        lancer("--unit=regard-gr dolphin --new-window"); attendre(lambda: any("dolphin" in w[0].lower() or "fichiers" in w[0].lower() for w in fenetres().values()), 45, "Fichiers ne s'ouvre pas", .5); calme(); x, y = tache(1)
        rac("Window Maximize"); calme(); vm.souris(x, y); time.sleep(.4)
        filmer("agrandie-reduit", "Fenêtre agrandie : réduire", lambda: rac("Window Minimize"), duree=2); filmer("agrandie-rend", "Fenêtre agrandie : retour par le Dock", lambda: clic(x, y), duree=4, maxi=14); coin(); calme()
        filmer("agrandie-reduit-dock", "Fenêtre agrandie : réduire par le Dock", lambda: clic(x, y), duree=3); filmer("agrandie-rend-dock", "Fenêtre agrandie : rendre par le Dock", lambda: clic(x, y), duree=4, maxi=14); coin(); calme()
        filmer("agrandie-plein", "Plein écran (F11)", lambda: rac("Window Fullscreen"), duree=2, maxi=12); filmer("agrandie-plein-sort", "Plein écran : sortie", lambda: rac("Window Fullscreen"), duree=2, maxi=12); calme(); rac("Window Close"); time.sleep(1.5)
        c = (dans_session("command -v google-chrome-stable chromium-browser chromium | head -1", 10) or "").strip(); print("   navigateur :", c or "aucun", flush=True)
        if c:
            lancer(f"--unit=regard-chrome {c} --no-first-run --user-data-dir=/tmp/chrome-film --new-window 'data:text/html,<body style=background:#246;color:#fff><h1>Film</h1>'"); attendre(lambda: any("chrom" in w[0].lower() for w in fenetres().values()), 60, "le navigateur ne s'ouvre pas", .5); calme(30)
            filmer("chrome-plein", "Chrome : F11", lambda: vm.touche("f11"), duree=2, maxi=12); filmer("chrome-plein-sort", "Chrome : sortie du plein écran", lambda: vm.touche("f11"), duree=2, maxi=12); rac("Window Close"); calme()
    def bureaux():
        lancer("--unit=regard-bu dolphin --new-window"); attendre(lambda: any("dolphin" in w[0].lower() or "fichiers" in w[0].lower() for w in fenetres().values()), 45, "Fichiers ne s'ouvre pas", .5); coin(); calme()
        dans_session("busctl --user call org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager createDesktop us 1 Deux", 15); time.sleep(1)
        filmer("bureau-virtuel-suivant", "Bureau virtuel : le suivant (vide)", lambda: rac("Switch to Next Desktop"), duree=1.5, maxi=14); filmer("bureau-virtuel-retour", "Bureau virtuel : retour (avec la fenêtre)", lambda: rac("Switch to Previous Desktop"), duree=1.5, maxi=14)
        filmer("bureau-virtuel-envoie", "Envoyer la fenêtre au bureau suivant", lambda: rac("Window to Next Desktop"), duree=1.5, maxi=14); rac("Switch to Next Desktop"); time.sleep(2 * FACTEUR / 4); rac("Window Close"); time.sleep(1.5); rac("Switch to Previous Desktop"); calme()
    def droit():
        filmer("droit-ouvre", "Clic droit du bureau", lambda: R.clic_droit(700, 420)); vm.souris(760, 440); time.sleep(.2); 
        filmer("droit-sous-menu", "Sous-menu", lambda: (vm.touche("down"), vm.touche("down"), vm.touche("right"))); filmer("droit-ferme", "Clic droit : fermeture", lambda: (vm.touche("esc"), vm.touche("esc"))); essai.reposer()
        panneau("menu-t", "Menu du T", lambda: vm.touche("meta_l", "x")); x, y = tache(1); panneau("droit-dock", "Clic droit du Dock", lambda: R.clic_droit(x, y), fermer=lambda: (vm.touche("esc"), coin()))
    def dock_survol():
        x, y = tache(3); vm.souris(x - 136, y - 220); time.sleep(.3)
        filmer("dock-loupe", "Dock : la souris arrive, loupe et infobulle", lambda: vm.souris(x, y), duree=2); filmer("dock-glisse", "Dock : vers l'icône voisine", lambda: vm.souris(x + 68, y), duree=1.5); filmer("dock-sort", "Dock : la souris part", coin, duree=1.5)
    def fenetre():
        x, y = tache(1); vm.souris(x, y); time.sleep(.6)
        filmer("fen-lancer", "Lancer Fichiers depuis le Dock", lambda: clic(x, y), duree=6, maxi=25)
        filmer("dock-silence", "La souris bouge un peu sur l'icône cliquée : pas d'aperçu", lambda: (vm.souris(x + 5, y + 3), time.sleep(.2), vm.souris(x - 4, y)), duree=3)
        vm.souris(x, y - 200); time.sleep(.4); filmer("dock-revient", "Sortie puis retour : l'aperçu vient, jamais vide", lambda: vm.souris(x, y), duree=3.5); vm.souris(x, y - 200); time.sleep(1.5)
        vm.souris(x, y); time.sleep(.2); filmer("dock-clic-reduit", "Clic : réduire, la souris reste", lambda: clic(x, y), duree=4.5); filmer("dock-clic-rend", "Clic : rendre, la souris reste", lambda: clic(x, y), duree=4.5); coin(); calme()
        filmer("fen-agrandir", "Agrandir", lambda: rac("Window Maximize")); filmer("fen-restaurer", "Taille d'avant", lambda: rac("Window Maximize")); calme()
        filmer("fen-moitie", "Moitié d'écran à gauche", lambda: rac("Window Quick Tile Left"), duree=1); filmer("fen-moitie-droite", "Puis à droite", lambda: rac("Window Quick Tile Right"), duree=1); rac("Window Quick Tile Right"); time.sleep(1)
        filmer("ranger-ouvre", "Ranger les fenêtres : le panneau", lambda: rac("TipposRanger"), duree=1); filmer("ranger-place", "Ranger : deux tiers", lambda: rac("Ranger-2"), duree=1.5); filmer("ranger-pose", "Ranger : la fenêtre va à sa place", lambda: rac("Ranger-Entree"), duree=2); vm.touche("esc"); time.sleep(1); calme()
        filmer("fen-reduire", "Réduire", lambda: rac("Window Minimize")); filmer("fen-retablir", "Rétablir (clic dans le Dock)", lambda: clic(x, y)); coin(); calme()
        vm.souris(x, y - 200); time.sleep(.3); filmer("dock-apercu", "Aperçu d'une fenêtre dans le Dock", lambda: vm.souris(x, y), duree=2.5); filmer("dock-apercu-ferme", "Aperçu : départ", coin, duree=1.5)
        filmer("fen-menu", "Menu d'une appli (clic droit dans Fichiers)", lambda: R.clic_droit(1000, 600)); filmer("fen-menu-ferme", "Menu d'une appli : fermeture", lambda: vm.touche("esc"))
        filmer("fen-fermer", "Fermer la fenêtre", lambda: rac("Window Close"))
    def plusieurs():
        for n, c in (("fichiers", "dolphin"), ("jeux", "tippos-jeux")): lancer(f"--unit=regard-{n} {c}"); attendre(lambda: any(n[:4] in w[0].lower() or c.split("-")[-1] in w[0].lower() for w in fenetres().values()), 45, f"{c} ne s'ouvre pas", .5)
        coin(); calme(); filmer("alttab-ouvre", "Alt+Tab", R.alt_tab, duree=1.5); filmer("alttab-ferme", "Alt+Tab : choix", lambda: R.appuyer("alt", False), duree=1)
        filmer("vue-ouvre", "Vue d'ensemble", lambda: vm.touche("meta_l", "z"), duree=1.5); filmer("vue-ferme", "Vue d'ensemble : retour", lambda: vm.touche("esc"), duree=1)
        filmer("vue-ouvre-2", "Vue d'ensemble : deuxième ouverture", lambda: vm.touche("meta_l", "z"), duree=1.5); filmer("vue-ferme-2", "Vue d'ensemble : deuxième retour", lambda: vm.touche("esc"), duree=1)
        for k in (3, 4, 5): filmer(f"vue-ouvre-{k}", f"Vue d'ensemble : ouverture {k}", lambda: vm.touche("meta_l", "z"), duree=1.5); filmer(f"vue-ferme-{k}", f"Vue d'ensemble : retour {k}", lambda: vm.touche("esc"), duree=1)
        filmer("bureau-montre", "Montrer le bureau", lambda: rac("MinimizeAll"), duree=1); filmer("bureau-remet", "Remettre les fenêtres", lambda: rac("MinimizeAll"), duree=1)
    def reglages():       # rien ne doit bouger après l'affichage : première ouverture (sans cache de pertinence) puis deuxième (avec)
        filmer("reglages-ouvre-1", "Réglages : première ouverture", lambda: lancer("--unit=regard-reglages systemsettings"), duree=10, maxi=40)
        print("   cache :", dans_session("cat /home/essai/.cache/systemsettings/pertinence.txt | head -40", 20), flush=True); rac("Window Close"); time.sleep(3)
        filmer("reglages-ouvre-2", "Réglages : deuxième ouverture", lambda: lancer("--unit=regard-reglages2 systemsettings"), duree=10, maxi=40); rac("Window Close")
    def applis():
        lancer("--unit=regard-aide tippos-aide"); attendre(lambda: any("aide" in w[0].lower() for w in fenetres().values()), 45, "l'Aide ne s'ouvre pas", .5); calme()
        w = next(w for w in fenetres().values() if "aide" in w[0].lower()); filmer("aide-page", "Aide : changement de page", lambda: clic(w[2] + 90, w[3] + 200), duree=1); filmer("aide-page2", "Aide : autre page", lambda: clic(w[2] + 90, w[3] + 250), duree=1)
    def bienvenue():
        filmer("bienvenue-arrive", "Bienvenue : première page", lambda: lancer("--unit=regard-bienvenue tippos-bienvenue"), duree=6, maxi=20); w = next((w for w in fenetres().values() if "bienvenue" in w[0].lower()), None)
        if not w: raise Echec("Bienvenue ne s'ouvre pas")
        filmer("bienvenue-page1", "Bienvenue : page suivante", lambda: vm.touche("ret"), duree=1.5); sx, sy = w[2] + w[4] // 2 + 350, w[3] + w[5] - 48
        filmer("bienvenue-page2", "Bienvenue : page suivante", lambda: clic(sx, sy), duree=1.5); filmer("bienvenue-page3", "Bienvenue : page suivante", lambda: clic(sx, sy), duree=1.5)
    def seance():
        filmer("quitter-ouvre", "Écran pour quitter", lambda: dans_session("busctl --user call org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt promptAll"), duree=2, maxi=15); filmer("quitter-ferme", "Quitter : annulé", lambda: vm.touche("esc"), duree=1); essai.reposer()
    def verrou():
        filmer("verrou-ouvre", "Verrouiller", lambda: vm.touche("meta_l", "l"), duree=14, maxi=25); filmer("verrou-saisie", "Verrou : le champ arrive", lambda: clic(960, 700), duree=1.5); filmer("verrou-ferme", "Déverrouiller", lambda: vm.sh("loginctl unlock-sessions"), duree=2, maxi=12)
    def theme():
        for a in ("clair", "sombre"): filmer(f"theme-{a}", f"Passage en {a}", lambda: lancer(f"/usr/libexec/tippos/apparence {a}"), duree=6, maxi=25, repos=2.5)
    def retour():
        def relancer():
            print("   session avant :", vm.sh("loginctl list-sessions --no-legend | tr '\\n' ';'; systemctl is-active plasmalogin", 10), flush=True); r = vm.sh("systemctl restart plasmalogin; echo code=$?", 60); print("   restart :", r, flush=True)
            print("   session après :", vm.sh("loginctl list-sessions --no-legend | tr '\\n' ';'; systemctl is-active plasmalogin", 10), flush=True)
        filmer("session", "Écran d'attente vers bureau", relancer, duree=40, maxi=75, repos=6)
    for f in (menus, enchaine, presse, bulles, notifs, groupe, libre, agrandie, bureaux, droit, dock_survol, fenetre, plusieurs, reglages, applis, bienvenue, seance, verrou, theme, retour):
        if not BLOCS or f.__name__ in BLOCS: bloc(f)

def preparer():
    os.makedirs("/tmp/regard", exist_ok=True); import subprocess
    if subprocess.run(["iasl", "-p", "/tmp/regard/batterie", f"{R.ICI}/batterie.dsl"], capture_output=True).returncode == 0: os.environ["REGARD_ACPI"] = "/tmp/regard/batterie.aml"
    vm.demarrer([(o.disque, "Disque")], ram="8G"); attendre(lambda: vm.sh("echo oui", 5) == "oui", 240, "démarrage du système")
    attendre(lambda: vm.sh("systemctl is-active plasmalogin", 5) == "active", 240, "écran de connexion"); vm.sh(R.PREPARER, 60)
    R.poser("/var/tmp/regard/fenetres.js", R.FENETRES_JS); R.poser("/var/tmp/regard/fenetres.sh", R.FENETRES_SH)
    # Sans carte graphique, KWin coupe ses animations. L'assistant et les applis de base ne doivent pas s'ouvrir au milieu d'une scène.
    vm.sh(f"""mkdir -p /etc/environment.d; echo KWIN_EFFECTS_FORCE_ANIMATIONS=1 > /etc/environment.d/90-film.conf; systemctl stop tippos-applis 2>/dev/null; systemctl mask tippos-applis 2>/dev/null
h=/home/essai/.config; mkdir -p $h; printf '[KDE]\\nAnimationDurationFactor={FACTEUR:g}\\n' > $h/kdeglobals; chown -R essai:essai $h; systemctl restart plasmalogin""", 90)
    R.bureau_pret("fr_FR"); time.sleep(8); vm.sh("pkill -f tippos-bienvenue"); vm.sh("grep -rl bienvenue /home/essai/.config/autostart /etc/xdg/autostart | head"); calme(30)

try:
    preparer(); cam = Camera()
    charges = dans_session("busctl --user get-property org.kde.KWin /Effects org.kde.kwin.Effects loadedEffects", 10) or ""; print("   effets chargés :", charges, flush=True); mesures.append("effets : " + charges)
    tout_filmer()
except Echec as e: mesures.append(f"film interrompu : {e}")
except Exception: traceback.print_exc(); mesures.append("film interrompu : erreur du pilote")
finally:
    page()
    try: j = vm.sh("journalctl -b --no-pager -o short-monotonic _UID=$(id -u essai) -p warning | grep -v REGARD | tail -n 120", 30) or "" if not vm.eteinte() else ""
    except Echec: j = ""
    t = "\n".join([f"{o.image}, ralenti x{FACTEUR:g} (heures ramenées à la vitesse normale)", *mesures]); open(f"{o.sortie}/mesures.txt", "w").write(t + "\n\n═══ journal ═══\n" + j + "\n"); print("\n" + t)
    if (r := os.environ.get("GITHUB_STEP_SUMMARY")): open(r, "a").write("```\n" + vm.propre(t) + "\n```\n")
    if not vm.eteinte(): vm.p.kill()

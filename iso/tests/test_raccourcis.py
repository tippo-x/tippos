"""Raccourcis posés dans le compte : compte neuf, mise à jour depuis la 1.4, choix de l'utilisateur respecté."""
import os, subprocess, sys, tempfile
R = os.path.dirname(os.path.abspath(__file__)) + "/../.."; d = tempfile.mkdtemp(); ini = f"{d}/r.ini"; script = f"{d}/p"
open(script, "w", encoding="utf-8").write(open(f"{R}/system_files/usr/libexec/tippos/preparer-session", encoding="utf-8").read().replace("/usr/share/tippos/raccourcis.ini", ini))
def lancer(reglages, avant=None, version=None, home=None):
    h = home or tempfile.mkdtemp(); c = f"{h}/.config/kglobalshortcutsrc"; e = f"{h}/.local/state/tippos"; os.makedirs(f"{h}/.config", exist_ok=True); os.makedirs(e, exist_ok=True); open(f"{e}/migration", "w").write("x")
    open(ini, "w", encoding="utf-8").write(reglages)
    if avant is not None: open(c, "w", encoding="utf-8").write(avant)
    if version: open(f"{e}/raccourcis", "w").write(version)
    elif os.path.exists(f"{e}/raccourcis"): os.remove(f"{e}/raccourcis")
    subprocess.run([sys.executable, script], check=True, env={**os.environ, "HOME": h, "XDG_CONFIG_HOME": f"{h}/.config", "XDG_STATE_HOME": f"{h}/.local/state", "XDG_DATA_HOME": f"{h}/.local/share"}); return open(c, encoding="utf-8").read(), h
N = "[kwin]\nEdit Tiles=Meta+T,Meta+T,Edit Tiles\nTipposRanger=Meta+Z,Meta+Z,Ranger\nOverview=Meta+Tab\\tMeta+W,Meta+W,Overview\n"
s, h = lancer(N); assert "Edit Tiles=Meta+T,Meta+T," in s and "TipposRanger=Meta+Z,Meta+Z," in s
s, _ = lancer(N, "[kwin]\nEdit Tiles=Meta+Z,Meta+T,Éditeur de tuiles\n", "3"); assert "Edit Tiles=Meta+T,Meta+T,Éditeur de tuiles" in s, s            # posé par la 1.4 : mis à jour, nom traduit gardé
s, _ = lancer(N, "[kwin]\nEdit Tiles=Meta+K,Meta+T,Éditeur\nOverview=none,Meta+W,Vue\n", "3"); assert "Edit Tiles=Meta+K,Meta+T," in s and "Overview=none,Meta+W," in s, s      # choisi par l'utilisateur : intouché
s, _ = lancer(N.replace("Overview=Meta+Tab\\tMeta+W", "Overview=Meta+O"), None, None, h); assert "Overview=Meta+O,Meta+W," in s, s                 # posé par nous la fois d'avant : mis à jour

# Passage d'un compte de la 1.5 à la 1.6 : horloge, icônes de la barre, hauteur, police de « Confort », fond d'écran
import json
B = "[Containments][2]\nlocation=3\nplugin=org.kde.panel\n\n[Containments][2][Applets][3]\nplugin=org.tippos.menu\n\n[Containments][2][Applets][5]\nimmutability=1\nplugin=org.kde.plasma.systemtray\n\n[Containments][2][Applets][20]\nimmutability=1\nplugin=org.kde.plasma.digitalclock\n\n[Containments][2][Applets][20][Configuration][Appearance]\ndateFormat=custom\nfontFamily=Inter\n"
def compte(applets, coquille="", globaux="", confort=None):
    h = tempfile.mkdtemp(); os.makedirs(f"{h}/.config"); os.makedirs(f"{h}/.local/state/tippos"); f = {"plasma-org.kde.plasma.desktop-appletsrc": applets, "plasmashellrc": coquille, "kdeglobals": globaux}
    for n, t in f.items():
        if t: open(f"{h}/.config/{n}", "wb").write(t if isinstance(t, bytes) else t.encode())
    if confort: json.dump(confort, open(f"{h}/.local/state/tippos/confort.json", "w"))
    lancer(N, home=h); r = [open(f"{h}/.config/{n}", encoding="utf-8", errors="replace").read() if f[n] else "" for n in f]
    lancer(N, home=h); assert r == [open(f"{h}/.config/{n}", encoding="utf-8", errors="replace").read() if f[n] else "" for n in f], "la deuxième ouverture change encore quelque chose"
    return *r, h
a, p, *_ = compte(B, "[PlasmaViews][Panel 2]\nfloating=0\n\n[PlasmaViews][Panel 2][Defaults]\nthickness=44\n\n[PlasmaViews][Panel 9]\nfloating=1\n\n[PlasmaViews][Panel 9][Defaults]\nthickness=44\n")
assert "plugin=org.tippos.horloge" in a and "digitalclock" not in a and "shownItems=" in a and a.startswith(B[:60]), a
assert p.count("thickness=34") == 1 and p.count("thickness=44") == 1, p
for choix in ("selectedTimeZones=Local,Asia/Tokyo", "lastSelectedTimezone=Local\nselectedTimeZones=Asia/Tokyo", "showSeconds=2", "use24hFormat=2", "showWeekNumbers=true"):
    assert "plugin=org.kde.plasma.digitalclock" in compte(B + choix + "\n")[0], choix                                                   # réglée par la personne : elle reste
for choix in ("selectedTimeZones=Local", "showSeconds=0", "enabledCalendarPlugins=holidaysevents"): assert "digitalclock" not in compte(B + choix + "\n")[0], choix
F = "\n[Containments][1][Wallpaper][org.kde.image][General]\nImage="
for f, garde in (("file:///run/media/moi/Photos/a.jpg", 1), ("/mnt/nas/a%20b.jpg", 1), ("file:///disparu/a.jpg", 0), ("#couleur", 1)): assert (F + f in compte(B + F + f + "\n")[0]) == bool(garde), f
P15 = "Inter,12.5,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"; G = f"[General]\nfixed=Fira Code,12.5,-1,5,400\nfont={P15}\n\n[WM]\nactiveFont=Inter,12.5,-1,5,600,0\n"; K = {"cles": {"kdeglobals|General|font": None}, "choix": {"texte": "grand"}, "bases": {"font": "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"}}
g, h = compte(B, "", G, K)[2:]; assert "font=Google Sans Flex,12.5,-1,5,500,0" in g and "activeFont=Google Sans Flex,12.5,-1,5,600,0" in g and "fixed=Fira Code," in g, g
assert json.load(open(f"{h}/.local/state/tippos/confort.json"))["bases"]["font"].startswith("Google Sans Flex,10,-1,5,500,")
assert compte(B, "", G)[2] == G                                                          # Inter choisie par la personne, sans Confort : intouchée
a, _, _, h = compte(B.encode() + b"nom=caf\xe9\n"); assert "Edit Tiles=Meta+T" in open(f"{h}/.config/kglobalshortcutsrc", encoding="utf-8").read()          # fichier abîmé : les raccourcis sont posés quand même
# Retour à la 1.5, puis de nouveau la 1.6
def relancer(h, *a): subprocess.run([sys.executable, script, *a], check=True, env={**os.environ, "HOME": h, "XDG_CONFIG_HOME": f"{h}/.config", "XDG_STATE_HOME": f"{h}/.local/state", "XDG_DATA_HOME": f"{h}/.local/share"}); return [open(f"{h}/.config/{n}").read() for n in ("plasma-org.kde.plasma.desktop-appletsrc", "kdeglobals")]
apres, globaux, _, h = (lambda r: (r[0], r[2], 0, r[3]))(compte(B, "", G, K))
a, g = relancer(h, "retour"); assert "plugin=org.kde.plasma.digitalclock" in a and "tippos.horloge" not in a and "font=Inter,12.5" in g and "Google" not in g, (a, g)
assert relancer(h) == [apres, globaux]
print("Raccourcis et passage à la 1.6 : tout est bon")

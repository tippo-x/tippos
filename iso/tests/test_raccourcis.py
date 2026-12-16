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
print("Raccourcis : tout est bon")

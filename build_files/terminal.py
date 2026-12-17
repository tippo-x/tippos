#!/usr/bin/python3
"""Terminal TippOS : Konsole sans barre d'outils, nommé « Terminal » comme dans le Dock.
Konsole ne sait pas cacher ses barres par un réglage du système : on reprend SA description de fenêtre, rangée dans sa bibliothèque, et on y cache les barres.
Tout reste au clic droit, et Ctrl+Maj+M montre les menus. S'arrête en erreur si Konsole a changé."""
import glob, os, re, subprocess, sys, zlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from textes_mo import catalogue, ecrire_mo, pluriels
def stop(m): sys.exit(f"::error::Terminal : {m}")
def zstd(b): return subprocess.run(["zstd", "-dcq"], input=b, capture_output=True).stdout    # ce qui suit le morceau ne compte pas
def description(nom):
    for f in sorted(glob.glob("/usr/lib64/libkonsole*.so.*.*")):
        d = open(f, "rb").read()
        for signe, ouvrir in ((b"\x28\xb5\x2f\xfd", zstd), (b"\x78\xda", lambda b: zlib.decompressobj().decompress(b)), (b"\x78\x9c", lambda b: zlib.decompressobj().decompress(b))):
            for m in re.finditer(re.escape(signe), d):
                n = int.from_bytes(d[m.start() - 4:m.start()], "big")                        # Qt écrit la taille juste avant
                if not 0 < n < 1 << 20: continue
                try: t = ouvrir(d[m.start():m.start() + n]).decode("utf-8", "ignore")
                except zlib.error: continue
                if re.search(rf'<gui[^>]*name="{nom}"', t): return t
    stop(f"description « {nom} » introuvable")
os.makedirs("/usr/share/kxmlgui5/konsole", exist_ok=True); total = 0
for nom, rc in (("konsole", "konsoleui.rc"), ("session", "sessionui.rc")):      # la fenêtre, et la session (copier, coller, rechercher)
    t = description(nom); v = re.search(r'(<gui[^>]*version=")(\d+)(")', t)
    if not v: stop("version de la description introuvable")
    t, n = re.subn(r"<ToolBar(?![^>]*hidden=)", '<ToolBar hidden="true"', t)
    if n < 1: stop("plus aucune barre d'outils dans la description")
    t = t.replace(v[0], f"{v[1]}{int(v[2]) + 100}{v[3]}", 1)                                     # KDE garde la description au plus grand numéro
    open(f"/usr/share/kxmlgui5/konsole/{rc}", "w", encoding="utf-8").write(t); total += n
for l, nom in (("fr", "Terminal"), ("de", "Terminal"), ("es", "Terminal"), ("ja", "ターミナル"), ("ko", "터미널")):
    p = f"/usr/share/locale/{l}/LC_MESSAGES/konsole.mo"
    if not os.path.exists(p): continue
    c = catalogue(p); k = [k for k in c if isinstance(k, str) and k.split("\x04")[-1] == "Konsole"]
    if not k: stop(f"le nom de Konsole n'est plus traduisible ({l})")
    c.update(dict.fromkeys(k, nom)); ecrire_mo(p, c, pluriels(p))
print("Terminal TippOS posé :", total, "barres cachées")

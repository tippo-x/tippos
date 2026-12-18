#!/usr/bin/python3
"""La racine du système (overlay sur /) ne doit jamais apparaître sous « Périphériques » dans Fichiers :
preparer-session la range, masquée, dans user-places.xbel (compte neuf, fichier existant, entrée déjà visible, ré-affichée à la main)."""
import os, re, subprocess, sys, tempfile
ICI = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(ICI, "..", "..", "system_files", "usr", "libexec", "tippos", "preparer-session")
UDI = "/org/kde/fstab/overlay/"
def lancer(d):
    env = dict(os.environ, XDG_DATA_HOME=d + "/data", XDG_STATE_HOME=d + "/state", XDG_CONFIG_HOME=d + "/config", HOME=d)
    subprocess.run([sys.executable, "-I", SCRIPT], env=env, check=True, capture_output=True, timeout=60)
def bloc(t):
    m = re.search(r"<separator>(?:(?!</separator>)[\s\S])*?<UDI>" + re.escape(UDI) + r"</UDI>[\s\S]*?</separator>", t)
    return m[0] if m else ""
def xbel(d): return open(d + "/data/user-places.xbel", encoding="utf-8").read()
def poser(d, t): os.makedirs(d + "/data", exist_ok=True); open(d + "/data/user-places.xbel", "w", encoding="utf-8").write(t)
EN = '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE xbel>\n<xbel dbusName="kfileplaces">\n <info><metadata owner="http://www.kde.org"><kde_places_version>4</kde_places_version></metadata></info>\n'
SEP = ' <separator>\n  <info>\n   <metadata owner="http://www.kde.org">\n    <UDI>' + UDI + '</UDI>\n    <isSystemItem>true</isSystemItem>\n%s   </metadata>\n  </info>\n </separator>\n'

with tempfile.TemporaryDirectory() as d:                                  # compte neuf : le fichier n'existe pas encore
    lancer(d); t = xbel(d)
    assert "<IsHidden>true</IsHidden>" in bloc(t) and t.count("<separator>") == 1 and t.rstrip().endswith("</xbel>") and "kde_places_version" not in t, t
    lancer(d); assert xbel(d) == t                                          # une seule fois

with tempfile.TemporaryDirectory() as d:                                  # fichier existant, sans l'entrée : on l'ajoute, les emplacements de la personne restent
    poser(d, EN + ' <bookmark href="file:///home/a"><title>Maison</title></bookmark>\n</xbel>\n'); lancer(d); t = xbel(d)
    assert "Maison" in t and "<IsHidden>true</IsHidden>" in bloc(t) and "kde_places_version>4<" in t

with tempfile.TemporaryDirectory() as d:                                  # entrée ajoutée par KDE, visible : masquée
    poser(d, EN + SEP % "" + "</xbel>\n"); lancer(d); assert "<IsHidden>true</IsHidden>" in bloc(xbel(d))
with tempfile.TemporaryDirectory() as d:
    poser(d, EN + SEP % "    <IsHidden>false</IsHidden>\n" + "</xbel>\n"); lancer(d); assert "<IsHidden>true</IsHidden>" in bloc(xbel(d)) and "false" not in bloc(xbel(d))
    poser(d, EN + SEP % "    <IsHidden>false</IsHidden>\n" + "</xbel>\n"); lancer(d); assert "<IsHidden>false</IsHidden>" in bloc(xbel(d))   # ré-affichée à la main : respectée

with tempfile.TemporaryDirectory() as d:                                  # fichier étranger : intact
    poser(d, "pas du xml"); lancer(d); assert xbel(d) == "pas du xml"
print("racine : ok")

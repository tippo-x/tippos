#!/usr/bin/env python3
"""Accessibilité : garde-fous statiques sur nos pièces QML.
- chaque représentation compacte d'un plasmoïde (bouton de la barre) a un rôle, un nom, le focus au clavier et un anneau de focus ;
- aucune animation infinie qui ignore « réduire les animations » ;
- les messages d'erreur de l'écran de verrouillage et de connexion sont des alertes pour le lecteur d'écran."""
import pathlib, re, sys
R = pathlib.Path(__file__).resolve().parents[2]
P = R / "system_files/usr/share/plasma/plasmoids"
def lire(p): return p.read_text(encoding="utf8")
echecs = []
for q in ("org.tippos.controle", "org.tippos.launcher", "org.tippos.menu"):
    s = lire(P / q / "contents/ui/main.qml")
    for n in ("Accessible.role: Accessible.Button", "Accessible.name:", "activeFocusOnTab: true", "Keys.onPressed", "highlightColor"):
        if n not in s: echecs.append(f"{q}/main.qml : manque « {n} »")
for f in (R / "build_files").rglob("*.qml"):
    s = lire(f)
    for m in re.finditer(r"loops: Animation\.Infinite", s):
        ligne = s[:m.start()].count("\n") + 1
        debut = s[max(0, m.start() - 200):m.start()]
        if "running:" in debut and "Systeme.animations" not in debut.split("running:")[-1] and f.name != "Attente.qml":
            echecs.append(f"{f.relative_to(R)}:{ligne} : animation infinie sans Systeme.animations")
s = lire(P / "org.tippos.launcher/contents/ui/Plein.qml")
if "Accessible.name: page.tr(\"rechercher\")" not in s: echecs.append("launcher/Plein.qml : champ de recherche sans nom")
for f in ("system_files/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/TipposVerrou.qml", "system_files/usr/share/tippos/connexion/Main.qml"):
    s = lire(R / f)
    if "Accessible.AlertMessage" not in s: echecs.append(f"{f} : message d'erreur sans rôle d'alerte")
    if "refus.restart()" in s and "longDuration > 0) refus.restart()" not in s: echecs.append(f"{f} : secousse sans égard pour les animations réduites")
s = lire(R / "system_files/usr/share/kwin/tabbox/org.tippos.alttab/contents/ui/main.qml")
if s.count("Accessible.role: Accessible.Button") < 2: echecs.append("alttab : bouton de fermeture sans nom")
s = lire(R / "iso/produit/usr/share/tippos-installateur/interface.py")
if "AccessibleProperty.LABEL" not in s: echecs.append("installateur : l'œil du mot de passe n'a pas de nom")
if "Accessible.AlertMessage" not in lire(R / "build_files/applis/commun/Dialogue.qml"): echecs.append("commun/Dialogue.qml : la question n'est pas annoncée")
for f in (R / "build_files").rglob("*.qml"):
    for i, l in enumerate(lire(f).split("\n"), 1):
        if re.search(r"Text \{|couleurDetail|placeholderTextColor", l) and re.search(r"Qt\.alpha\([\w.]*texte, \.[0-6]\d*\)", l):
            echecs.append(f"{f.relative_to(R)}:{i} : texte secondaire trop pâle en thème clair (utiliser la variante hslLightness)")
# Lot 3 : Dock, panneaux, horloge
dock = lire(R / "build_files/dock.py")
if "task.activeFocus && !task.inPopup" not in dock: echecs.append("dock.py : pas d'anneau de focus au clavier sur les icônes du Dock")
pan = lire(R / "build_files/panneaux.py")
if "plasmoidContainer.applet // TippOS" not in pan and "plasmoidContainer?.applet // TippOS" not in pan: echecs.append("panneaux.py : « Réseaux » reste deux arrêts de tabulation")
if re.search(r'visualFocus \? 2 : 0; color: "#6a8dff"', pan) or re.search(r'activeFocus \? 2 : 0; color: "#6a8dff"', pan): echecs.append("panneaux.py : anneau de focus #6a8dff seul, trop pâle en thème clair")
if 'Accessible.name: text !== "" ? text : i18nd("plasma_applet_org.kde.plasma.volume"' not in pan: echecs.append("panneaux.py : bouton muet du son sans nom")
if pan.count("border { width: b.visualFocus ? 2 : 0; color: (Kirigami") < 3 or "text.replace(/&(?!&)/g" not in pan: echecs.append("panneaux.py : boutons sans anneau de focus lisible")
h = lire(P / "org.tippos.horloge/contents/ui/main.qml")
if "annonce: F.heure(maintenant, loc)" not in h or "toLocaleDateString(loc, Locale.LongFormat)" not in h.split("annonce:")[1].split("\n")[0] or h.count("Accessible.name: appli.annonce") < 1: echecs.append("horloge : l'annonce doit donner la date et l'heure")
if echecs:
    print("\n".join(echecs)); sys.exit(1)
print("accessibilité : ok")

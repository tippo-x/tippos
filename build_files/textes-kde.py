"""Textes français de KDE retouchés pour TippOS : majuscules à l'anglaise (« Dossier Personnel »), jargon (« donner le focus »), guillemets inutiles.
  textes-kde.py [dossier des .mo français]        par défaut /usr/share/locale/fr/LC_MESSAGES
Chaque ligne de TABLE : (catalogue sans .mo, texte anglais qui sert de clé, traduction actuelle attendue, nouvelle traduction).
La traduction actuelle sert de garde : si KDE l'a déjà changée, on n'y touche pas. None = on remplace quelle qu'elle soit.
La clé peut porter un contexte (« ctx\\x04texte ») : on compare la fin. Rien n'est jamais changé en anglais ni en japonais.
Un texte introuvable = un avertissement, jamais une panne de fabrication."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from textes_mo import catalogue, ecrire_mo, pluriels
TABLE = [
    ("kio6", "Home", "Dossier Personnel", "Dossier personnel"),
    ("kio6", "Home Folder", "Dossier Personnel", "Dossier personnel"),
    ("dolphin", "Show &Terminal Panel", "Afficher le Panneau &Terminal", "Afficher le panneau &Terminal"),
    ("dolphin", "Focus Terminal Panel", "Mettre le focus sur le panneau Terminal", "Aller au panneau Terminal"),
    ("dolphin", "Defocus Terminal Panel", "Enlever le focus du panneau Terminal", "Quitter le panneau Terminal"),
    ("dolphin", "Defocus Terminal Panel", "Enlever le focus du panneau « Terminal »", "Quitter le panneau Terminal"),
    ("dolphin", "Focus Places Panel", "Mettre le focus sur le panneau « Emplacements »", "Aller au panneau Emplacements"),
    ("dolphin", "Defocus Places Panel", "Enlever le focus du panneau « Emplacements »", "Quitter le panneau Emplacements"),
    ("dolphin", "Focus Other View", "Donner le focus à une autre vue", "Aller à l’autre vue"),
    ("bluedevil", "Add Bluetooth Device", "Ajouter un Périphérique Bluetooth", "Ajouter un périphérique Bluetooth"),
    ("plasmanetworkmanagement-libs", "Wired Ethernet", "Câblé Ethernet", "Ethernet filaire"),
    ("plasmanetworkmanagement-libs", "Wired Ethernet (shared)", "Câblé Ethernet (partagé)", "Ethernet filaire (partagé)"),
    ("plasma_applet_org.kde.plasma.notifications", "Until Monday", "Jusqu'à Lundi", "Jusqu’à lundi"),
    ("plasma_applet_org.kde.plasma.brightness", "Configure Night Light…", "Configurer en mode « Nuit »…", "Régler la lumière douce…"),
    ("plasmashell", "Enter Edit Mode", "Entrer en mode « Édition »", "Modifier le bureau"),
    ("plasmashell", "Exit Edit Mode", "Sortir du mode « Édition »", "Terminer la modification"),
    ("plasmashell", "Power Save Mode", "Mode « Économie d'énergie »", "Économie d’énergie"),
    ("plasmashell", "Balanced Power Mode", "Mode « Puissance équilibrée »", "Équilibré"),
    ("plasmashell", "Performance Mode", "Mode « Performance »", "Performances"),
    ("kwin", "Undo Fullscreen", "Annuler le mode « Plein écran »", "Quitter le plein écran"),
    ("kwin", "Window Menu", "Menu « Fenêtre »", "Menu de la fenêtre"),
]
def norme(s): return s.replace("\u00a0", " ").replace("\u202f", " ").replace("’", "'")
def appliquer(dossier, table=None):
    """Retourne (changés, introuvables)."""
    changes, manques, ouverts = 0, [], {}
    for cat, en, ancien, nouveau in (TABLE if table is None else table):
        p = f"{dossier}/{cat}.mo"
        if cat not in ouverts:
            try: ouverts[cat] = [catalogue(p), False]
            except Exception as e: ouverts[cat] = None; print(f"::warning title=TippOS::textes-kde : {cat}.mo laissé tel quel ({e})")
        o = ouverts[cat]
        trouve = False
        if o:
            for k, v in o[0].items():
                if not isinstance(k, str) or not isinstance(v, str) or not (k == en or k.endswith("\x04" + en)): continue
                if ancien is not None and norme(v) != norme(ancien): continue
                o[0][k] = nouveau; o[1] = trouve = True; changes += 1
        if not trouve: manques.append(f"{cat} : {en}")
    for cat, (c, modifie) in ((c, o) for c, o in ouverts.items() if o):
        if modifie:
            try: ecrire_mo(f"{dossier}/{cat}.mo", c, pluriels(f"{dossier}/{cat}.mo"))
            except Exception as e: print(f"::warning title=TippOS::textes-kde : {cat}.mo non réécrit ({e})")
    return changes, manques
if __name__ == "__main__":
    n, m = appliquer(sys.argv[1] if len(sys.argv) > 1 else "/usr/share/locale/fr/LC_MESSAGES")
    if m: print(f"::warning title=TippOS::textes-kde : {len(m)} texte(s) introuvable(s) ou déjà changé(s) : " + " ; ".join(m))
    print(f"Textes KDE : {n} retouchés")

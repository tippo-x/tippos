"""Tests de l'appli Aide : python3 test_aide.py
Chaque entrée a ses trois langues ; chaque raccourci affiché existe vraiment (raccourcis.ini, barre du Dock, ou défauts de KDE cités avec leur source) ;
chaque bouton lance une commande qui existe dans l'image ou dans ce dépôt."""
import json, os, re, sys
sys.dont_write_bytecode = True
RACINE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
AIDE = os.path.join(RACINE, "build_files/applis/aide")
LANGUES = ("en", "fr", "ja")

def donnees(nom):                       # « .pragma library » puis « var X = <JSON>; »
    t = open(os.path.join(AIDE, nom), encoding="utf-8").read()
    return json.loads(t[t.index("=") + 1:].strip().rstrip(";"))
def trois(o, ou):
    assert isinstance(o, dict) and set(o) == set(LANGUES), f"{ou} : il faut exactement en, fr et ja"
    for l in LANGUES: assert isinstance(o[l], str) and o[l].strip(), f"{ou} : texte {l} vide"
RACC, FICHES, GESTES, ACTIONS, DEFAUTS = (donnees(n) for n in ("raccourcis.js", "fiches.js", "decouvrir.js", "actions.js", "defauts-kde.js"))

# ---- raccourcis.ini : { groupe : { clé : valeur } }
ini, g = {}, ""
for l in open(os.path.join(RACINE, "system_files/usr/share/tippos/raccourcis.ini"), encoding="utf-8").read().splitlines():
    if l.startswith("["): g = l; ini.setdefault(g, {})
    elif "=" in l: k, v = l.split("=", 1); ini[g][k] = v
def actives(g, k):                      # touches réellement actives : 1er champ « actif,défaut,description », séparées par \t
    v = ini[g][k]; actif = re.split(r"(?<!\\),", v)[0]
    return [x for x in actif.split("\\t") if x and x != "none"]
assert actives("[services][org.tippos.aide.desktop]", "_launch") == ["Meta+F1"], "Win+F1 doit ouvrir l'Aide"

# ---- défauts de KDE : chacun cite sa source
assert DEFAUTS, "défauts vides"
for d in DEFAUTS:
    assert re.fullmatch(r"[A-Za-z0-9+.]+", d["touches"]) and len(d["source"]) > 20 and isinstance(d["verifie"], bool), d
defauts = {d["touches"] for d in DEFAUTS}
barre = open(os.path.join(RACINE, "system_files/usr/share/tippos/barre-dock.js"), encoding="utf-8").read()

assert 25 <= len(RACC) <= 35, f"{len(RACC)} raccourcis : il en faut 25 à 35"
ids = set(); groupes = {"fenetres", "bureaux", "ecran", "texte", "systeme"}; vus = set()
for r in RACC:
    assert r["id"] not in ids, "id en double : " + r["id"]; ids.add(r["id"])
    assert r["groupe"] in groupes; vus.add(r["groupe"])
    trois(r["titre"], r["id"]); trois(r["mots"], r["id"] + " (mots)")
    for c in [r["touches"]] + r["aussi"]:
        s = r["source"]
        if s["t"] == "ini": assert c in actives(s["g"], s["k"]), f"{r['id']} : {c} n'est pas actif dans raccourcis.ini ({s['g']} {s['k']})"
        elif s["t"] == "barre": assert any(f'globalShortcut = "{x}"' in barre for x in [c] + r["aussi"]), f"{r['id']} : {c} absent de la barre"
        elif s["t"] == "defaut": assert c in defauts, f"{r['id']} : {c} n'est pas dans defauts-kde.js (source à citer)"
        else: raise AssertionError("source inconnue : " + r["id"])
assert vus == groupes, "chaque besoin doit avoir ses raccourcis"

# ---- boutons : commandes fixes, vérifiées dans l'image publiée (sonde du 2026-12-17) ou présentes dans ce dépôt
DANS_IMAGE = {"kcmshell6", "gtk-launch", "fcitx5-configtool", "flatpak", "spectacle", "steam", "filelight", "konsole", "plasma-systemmonitor", "tippos-bienvenue"}
KCM = {"kcm_networkmanagement", "kcm_wallpaper", "kcm_kscreen", "kcm_printer_manager", "kcm_bluetooth", "kcm_gamecontroller"}      # présents dans /usr/share/applications de l'image
DESKTOP_IMAGE = {"io.github.kolunmi.Bazaar"}
applis = {d for d in os.listdir(os.path.join(RACINE, "build_files/applis")) if os.path.exists(os.path.join(RACINE, "build_files/applis", d, "Main.qml"))}
applis_txt = open(os.path.join(RACINE, "system_files/usr/share/tippos/applis.txt"), encoding="utf-8").read()
for i, a in ACTIONS.items():
    c = a["cmd"]; assert isinstance(c, list) and all(isinstance(x, str) for x in c), i
    prog = c[0]
    if prog.startswith("/"): assert os.path.exists(os.path.join(RACINE, "system_files" + prog)), f"{i} : {prog} n'est pas dans le dépôt"
    elif prog.startswith("tippos-") and prog not in DANS_IMAGE: assert prog[7:] in applis, f"{i} : {prog} n'est pas une appli de applis/"
    else: assert prog in DANS_IMAGE, f"{i} : {prog} n'a pas été vu dans l'image"
    if prog == "kcmshell6": assert c[1] in KCM, i
    if prog == "gtk-launch": assert c[1] in DESKTOP_IMAGE, i
    if prog == "tippos-bienvenue": assert c[1:] == ["--connexion"], i
    if prog == "spectacle": assert c[1:] in ([], ["-R", "region"]), i                  # actions de org.kde.spectacle.desktop
    if prog == "konsole": assert c[1:] in ([], ["--hold", "-e", "ujust", "clean-system"], ["--hold", "-e", "ujust", "distrobox-new"]), i      # recettes ujust listées dans l'image
    if "flatpak" in a: assert c == ["flatpak", "run", a["flatpak"]] and a["flatpak"] in applis_txt, i

# ---- fiches
assert 15 <= len(FICHES) <= 20, f"{len(FICHES)} fiches : il en faut 15 à 20"
fi = set()
for x in FICHES:
    assert x["id"] not in fi; fi.add(x["id"])
    trois(x["titre"], x["id"]); trois(x["mots"], x["id"] + " (mots)")
    assert set(x["etapes"]) == set(LANGUES)
    assert len({len(x["etapes"][l]) for l in LANGUES}) == 1 and 2 <= len(x["etapes"]["fr"]) <= 5, f"{x['id']} : 2 à 5 lignes, autant dans chaque langue"
    for l in LANGUES: assert all(s.strip() for s in x["etapes"][l])
    for b in x["actions"]: assert b["id"] in ACTIONS, f"{x['id']} : bouton {b['id']} sans commande"; trois(b["label"], x["id"] + " bouton")
assert {b["id"] for x in FICHES for b in x["actions"]} <= set(ACTIONS) and set(ACTIONS) <= {b["id"] for x in FICHES for b in x["actions"]}, "action jamais utilisée"

# ---- visite « Découvrir »
assert len(GESTES) == 5
for x in GESTES:
    trois(x["titre"], x["id"]); trois(x["texte"], x["id"]); trois(x["mots"], x["id"] + " (mots)")
    assert x["ref"] and all(r in ids for r in x["ref"]), f"{x['id']} : raccourci inconnu"
assert len({x["id"] for x in GESTES}) == 5

# ---- fichiers de l'appli
for f in ("Main.qml", "org.tippos.aide.desktop", "etats.txt"): assert os.path.exists(os.path.join(AIDE, f)), f
dt = open(os.path.join(AIDE, "org.tippos.aide.desktop"), encoding="utf-8").read()
assert "Icon=help-browser" in dt and "Exec=tippos-aide" in dt and "Name[ja]=" in dt and "Name[fr]=" in dt
for cas in open(os.path.join(AIDE, "etats.txt")).read().split(): assert cas in open(os.path.join(AIDE, "Main.qml"), encoding="utf-8").read()
print("Aide : tout est bon")

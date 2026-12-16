"""Tests de Confort (system_files/usr/libexec/tippos/confort) : python3 test_confort.py
Un faux HOME, de faux kwriteconfig6, qdbus-qt6, dbus-send, fc-list, pgrep et orca : rien du vrai système n'est touché."""
import json, os, stat, subprocess, sys, tempfile
sys.dont_write_bytecode = True
CONFORT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../system_files/usr/libexec/tippos/confort")

FAUX = {
"kwriteconfig6": '''import os, sys
a = sys.argv[1:]; g = []; f = k = None; sup = False; val = None; i = 0
while i < len(a):
    if a[i] == "--file": f = a[i + 1]; i += 2
    elif a[i] == "--group": g.append(a[i + 1]); i += 2
    elif a[i] == "--key": k = a[i + 1]; i += 2
    elif a[i] == "--delete": sup = True; i += 1
    elif a[i] in ("--notify",): i += 1
    elif a[i] == "--type": i += 2
    else: val = a[i]; i += 1
open(os.environ["LOG"], "a").write("kwriteconfig6 " + " ".join(sys.argv[1:]) + "\\n")
if os.environ.get("ECHEC_ECRITURE"): sys.exit(1)
p = os.path.join(os.environ["XDG_CONFIG_HOME"], f); d = {}; ordre = []; cur = None
if os.path.exists(p):
    for l in open(p, encoding="utf-8").read().splitlines():
        if l.startswith("["): cur = l[1:-1]; ordre.append(cur); d.setdefault(cur, {})
        elif "=" in l: x, y = l.split("=", 1); d[cur][x] = y
gr = "][".join(g)
if sup: d.get(gr, {}).pop(k, None)
else:
    if gr not in d: d[gr] = {}; ordre.append(gr)
    d[gr][k] = val
open(p, "w", encoding="utf-8").write("".join("[%s]\\n%s\\n" % (n, "".join("%s=%s\\n" % kv for kv in d[n].items())) for n in dict.fromkeys(ordre) if d[n]))
''',
"qdbus-qt6": 'import os, sys\nopen(os.environ["LOG"], "a").write("qdbus " + " ".join(sys.argv[1:]) + "\\n")\n',
"dbus-send": 'import os, sys\nopen(os.environ["LOG"], "a").write("dbus-send " + " ".join(sys.argv[1:]) + "\\n")\n',
"fc-list": 'import os\nprint("Inter\\nNoto Sans")\nif os.environ.get("POLICES_LISIBLES"): print("Atkinson Hyperlegible Next,Atkinson Hyperlegible Next Medium\\nOpenDyslexic")\n',
"pgrep": 'import os, sys\nsys.exit(0 if os.path.exists(os.environ["ORCA_ACTIF"]) else 1)\n',
"orca": 'import os, sys\nopen(os.environ["LOG"], "a").write("orca " + " ".join(sys.argv[1:]) + "\\n")\nif sys.argv[1:] == ["--quit"]:\n    os.path.exists(os.environ["ORCA_ACTIF"]) and os.remove(os.environ["ORCA_ACTIF"])\nelse: open(os.environ["ORCA_ACTIF"], "w").close()\n',
}

def ecrire(chemin, texte):
    os.makedirs(os.path.dirname(chemin), exist_ok=True); open(chemin, "w", encoding="utf-8").write(texte)

def ini(chemin):
    d, g = {}, None
    if not os.path.exists(chemin): return d
    for l in open(chemin, encoding="utf-8").read().splitlines():
        if l.startswith("["): g = l[1:-1]; d.setdefault(g, {})
        elif "=" in l: k, v = l.split("=", 1); d[g][k] = v
    return d

with tempfile.TemporaryDirectory() as tmp:
    home, cfg, sysd, etat_d, bin_d = (os.path.join(tmp, x) for x in ("home", "home/.config", "sys", "home/.local/state", "bin"))
    log, orca = os.path.join(tmp, "log"), os.path.join(tmp, "orca-actif")
    os.makedirs(bin_d)
    for nom, code in FAUX.items():
        p = os.path.join(bin_d, nom); open(p, "w").write("#!" + sys.executable + "\n" + code); os.chmod(p, os.stat(p).st_mode | stat.S_IXUSR)
    ecrire(os.path.join(sysd, "kdeglobals"), "[General]\nfont=Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\nmenuFont=Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\n"
           "toolBarFont=Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\nsmallestReadableFont=Inter,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\nfixed=Fira Code,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\n"
           "[WM]\nactiveFont=Inter,10,-1,5,600,0,0,0,0,0,0,0,0,0,0,1\n")
    ecrire(os.path.join(sysd, "kcminputrc"), "[Mouse]\ncursorSize=24\n")
    # Le fichier de l'utilisateur a déjà des choses à lui : on doit les retrouver exactement
    ecrire(os.path.join(cfg, "kdeglobals"), "[General]\nfixed=Hack,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\n[KDE]\nAnimationDurationFactor=0.5\n")
    ecrire(os.path.join(cfg, "kwinrc"), "[Plugins]\nzoomEnabled=true\nglassEnabled=true\n")
    env = {**os.environ, "HOME": home, "XDG_CONFIG_HOME": cfg, "XDG_CONFIG_DIRS": sysd, "XDG_STATE_HOME": etat_d, "LOG": log, "ORCA_ACTIF": orca,
           "PATH": bin_d + os.pathsep + os.environ.get("PATH", "")}
    env.pop("POLICES_LISIBLES", None)
    open(log, "w").close()

    def lancer(*a, env=env):
        r = subprocess.run([sys.executable, CONFORT, *a], capture_output=True, text=True, env=env)
        return r.returncode, r.stdout, r.stderr
    def ok(*a):
        c, o, e = lancer(*a); assert c == 0, (a, c, e); return json.loads(o)
    def journal(): return open(log).read()
    avant = {f: ini(os.path.join(cfg, f)) for f in ("kdeglobals", "kwinrc", "kcminputrc")}

    # 1. Départ : tout est « comme avant », rien n'est écrit, aucune police d'aide n'est offerte
    e = ok("etat")
    assert e["texte"] == "normal" and e["curseur"] == "normal" and e["daltonisme"] == "aucun" and e["police"] == "defaut" and e["modifie"] is False
    assert e["animations"] == "normales"                       # l'utilisateur avait déjà 0.5 (un peu plus vif) : on le lit tel quel
    assert e["loupe"] is True and e["polices"] == {"atkinson": False, "opendyslexic": False} and e["lecteur"] == {"disponible": True, "actif": False}
    assert not os.path.exists(os.path.join(etat_d, "tippos", "confort.json")) and journal() == ""

    # 2. Taille du texte : toutes les polices grandissent, la famille ne change pas, KDE est prévenu
    e = ok("regler", "texte", "grand")
    assert e["texte"] == "grand" and e["modifie"] is True
    k = ini(os.path.join(cfg, "kdeglobals"))
    assert k["General"]["font"].startswith("Inter,12.5,") and k["General"]["smallestReadableFont"].startswith("Inter,10,") and k["General"]["fixed"].startswith("Hack,14,")
    assert k["WM"]["activeFont"].startswith("Inter,12.5,") and k["WM"]["activeFont"].split(",")[4] == "600"
    assert "dbus-send --session --type=signal /KDEPlatformTheme org.kde.KDEPlatformTheme.refreshFonts" in journal()
    assert "--notify" in journal()
    e = ok("regler", "texte", "enorme"); assert ini(os.path.join(cfg, "kdeglobals"))["General"]["font"].startswith("Inter,20,")
    e = ok("regler", "texte", "normal"); assert ini(os.path.join(cfg, "kdeglobals"))["General"]["font"].startswith("Inter,10,") and e["texte"] == "normal"

    # 3. Curseur
    e = ok("regler", "curseur", "tres-grand"); assert e["curseur"] == "tres-grand" and ini(os.path.join(cfg, "kcminputrc"))["Mouse"]["cursorSize"] == "48"
    assert "/KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:5 int32:0" in journal()

    # 4. Daltonisme : le mode, l'effet allumé, KWin prévenu ; puis éteint
    e = ok("regler", "daltonisme", "deuteranopie")
    w = ini(os.path.join(cfg, "kwinrc"))
    assert e["daltonisme"] == "deuteranopie" and w["Effect-colorblindnesscorrection"]["Mode"] == "1" and w["Plugins"]["colorblindnesscorrectionEnabled"] == "true"
    j = journal(); assert "qdbus org.kde.KWin /KWin reconfigure" in j and "qdbus org.kde.KWin /Effects loadEffect colorblindnesscorrection" in j
    assert ok("regler", "daltonisme", "tritanopie")["daltonisme"] == "tritanopie" and ini(os.path.join(cfg, "kwinrc"))["Effect-colorblindnesscorrection"]["Mode"] == "2"
    assert ok("regler", "daltonisme", "aucun")["daltonisme"] == "aucun" and "unloadEffect colorblindnesscorrection" in journal()

    # 5. Animations : réduites = instantanées ; le réglage d'origine (0.5) revient avec « defaut »
    e = ok("regler", "animations", "reduites"); assert ini(os.path.join(cfg, "kdeglobals"))["KDE"]["AnimationDurationFactor"] == "0"
    e = ok("regler", "animations", "normales"); assert e["animations"] == "normales"
    assert "notifyChange int32:3 int32:0" in journal()

    # 6. Loupe
    e = ok("regler", "loupe", "non"); assert e["loupe"] is False and ini(os.path.join(cfg, "kwinrc"))["Plugins"]["zoomEnabled"] == "false" and "unloadEffect zoom" in journal()
    e = ok("regler", "loupe", "oui"); assert e["loupe"] is True and "/Effects loadEffect zoom" in journal()

    # 7. Police d'aide : refusée si absente, acceptée si présente (et gardée avec la taille)
    c, _, err = lancer("regler", "police", "opendyslexic"); assert c == 4, (c, err)
    env2 = {**env, "POLICES_LISIBLES": "1"}
    e = json.loads(lancer("etat", env=env2)[1]); assert e["polices"] == {"atkinson": True, "opendyslexic": True}
    c, o, err = lancer("regler", "police", "atkinson", env=env2); assert c == 0, err
    c, o, err = lancer("regler", "texte", "grand", env=env2); assert c == 0, err
    e = json.loads(o); k = ini(os.path.join(cfg, "kdeglobals"))
    assert e["police"] == "atkinson" and e["texte"] == "grand" and k["General"]["font"].startswith("Atkinson Hyperlegible Next,12.5,") and k["General"]["fixed"].startswith("Atkinson Hyperlegible Next,14,")
    assert json.loads(lancer("regler", "police", "defaut", env=env2)[1])["police"] == "defaut"

    # 8. Lecteur d'écran : lancé, arrêté
    assert ok("regler", "lecteur", "oui")["lecteur"]["actif"] is True and "orca" in journal().split()
    assert ok("regler", "lecteur", "non")["lecteur"]["actif"] is False and "orca --quit" in journal()
    ok("regler", "lecteur", "oui")

    # 9. Mauvaises demandes : refusées proprement, rien d'écrit
    for mauvais in (("regler", "inconnu", "x"), ("regler", "texte", "gigantesque"), ("regler", "texte"), ("n'importe quoi",), ()):
        c, o, err = lancer(*mauvais); assert c == 2 and o == "" and err.strip(), (mauvais, c)

    # 10. Tout remettre comme avant : les fichiers retrouvent EXACTEMENT leurs valeurs d'origine, orca est arrêté
    e = ok("defaut")
    assert e["modifie"] is False and e["lecteur"]["actif"] is False and e["texte"] == "normal" and e["curseur"] == "normal" and e["daltonisme"] == "aucun"
    for f in ("kdeglobals", "kwinrc", "kcminputrc"):
        apres = {g: v for g, v in ini(os.path.join(cfg, f)).items() if v}; assert apres == avant[f], (f, apres, avant[f])
    assert not os.path.exists(os.path.join(etat_d, "tippos", "confort.json")) and journal() == ""

    # 2. Taille du texte : toutes les polices grandissent, la famille ne change pas, KDE est prévenu
    e = ok("regler", "texte", "grand")
    assert e["texte"] == "grand" and e["modifie"] is True
    k = ini(os.path.join(cfg, "kdeglobals"))
    assert k["General"]["font"].startswith("Inter,12.5,") and k["General"]["smallestReadableFont"].startswith("Inter,10,") and k["General"]["fixed"].startswith("Hack,14,")
    assert k["WM"]["activeFont"].startswith("Inter,12.5,") and k["WM"]["activeFont"].split(",")[4] == "600"
    assert "dbus-send --session --type=signal /KDEPlatformTheme org.kde.KDEPlatformTheme.refreshFonts" in journal()
    assert "--notify" in journal()
    e = ok("regler", "texte", "enorme"); assert ini(os.path.join(cfg, "kdeglobals"))["General"]["font"].startswith("Inter,20,")
    e = ok("regler", "texte", "normal"); assert ini(os.path.join(cfg, "kdeglobals"))["General"]["font"].startswith("Inter,10,") and e["texte"] == "normal"

    # 3. Curseur
    e = ok("regler", "curseur", "tres-grand"); assert e["curseur"] == "tres-grand" and ini(os.path.join(cfg, "kcminputrc"))["Mouse"]["cursorSize"] == "48"
    assert "/KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:5 int32:0" in journal()

    # 4. Daltonisme : le mode, l'effet allumé, KWin prévenu ; puis éteint
    e = ok("regler", "daltonisme", "deuteranopie")
    w = ini(os.path.join(cfg, "kwinrc"))
    assert e["daltonisme"] == "deuteranopie" and w["Effect-colorblindnesscorrection"]["Mode"] == "1" and w["Plugins"]["colorblindnesscorrectionEnabled"] == "true"
    j = journal(); assert "qdbus org.kde.KWin /KWin reconfigure" in j and "qdbus org.kde.KWin /Effects loadEffect colorblindnesscorrection" in j
    assert ok("regler", "daltonisme", "tritanopie")["daltonisme"] == "tritanopie" and ini(os.path.join(cfg, "kwinrc"))["Effect-colorblindnesscorrection"]["Mode"] == "2"
    assert ok("regler", "daltonisme", "aucun")["daltonisme"] == "aucun" and "unloadEffect colorblindnesscorrection" in journal()

    # 5. Animations : réduites = instantanées ; le réglage d'origine (0.5) revient avec « defaut »
    e = ok("regler", "animations", "reduites"); assert ini(os.path.join(cfg, "kdeglobals"))["KDE"]["AnimationDurationFactor"] == "0"
    e = ok("regler", "animations", "normales"); assert e["animations"] == "normales"
    assert "notifyChange int32:3 int32:0" in journal()

    # 6. Loupe
    e = ok("regler", "loupe", "non"); assert e["loupe"] is False and ini(os.path.join(cfg, "kwinrc"))["Plugins"]["zoomEnabled"] == "false" and "unloadEffect zoom" in journal()
    e = ok("regler", "loupe", "oui"); assert e["loupe"] is True and "/Effects loadEffect zoom" in journal()

    # 7. Police d'aide : refusée si absente, acceptée si présente (et gardée avec la taille)
    c, _, err = lancer("regler", "police", "opendyslexic"); assert c == 4, (c, err)
    env2 = {**env, "POLICES_LISIBLES": "1"}
    e = json.loads(lancer("etat", env=env2)[1]); assert e["polices"] == {"atkinson": True, "opendyslexic": True}
    c, o, err = lancer("regler", "police", "atkinson", env=env2); assert c == 0, err
    c, o, err = lancer("regler", "texte", "grand", env=env2); assert c == 0, err
    e = json.loads(o); k = ini(os.path.join(cfg, "kdeglobals"))
    assert e["police"] == "atkinson" and e["texte"] == "grand" and k["General"]["font"].startswith("Atkinson Hyperlegible Next,12.5,") and k["General"]["fixed"].startswith("Atkinson Hyperlegible Next,14,")
    assert json.loads(lancer("regler", "police", "defaut", env=env2)[1])["police"] == "defaut"

    # 8. Lecteur d'écran : lancé, arrêté
    assert ok("regler", "lecteur", "oui")["lecteur"]["actif"] is True and "orca" in journal().split()
    assert ok("regler", "lecteur", "non")["lecteur"]["actif"] is False and "orca --quit" in journal()
    ok("regler", "lecteur", "oui")

    # 9. Mauvaises demandes : refusées proprement, rien d'écrit
    for mauvais in (("regler", "inconnu", "x"), ("regler", "texte", "gigantesque"), ("regler", "texte"), ("n'importe quoi",), ()):
        c, o, err = lancer(*mauvais); assert c == 2 and o == "" and err.strip(), (mauvais, c)

    # 10. Tout remettre comme avant : les fichiers retrouvent EXACTEMENT leurs valeurs d'origine, orca est arrêté
    e = ok("defaut")
    assert e["modifie"] is False and e["lecteur"]["actif"] is False and e["texte"] == "normal" and e["curseur"] == "normal" and e["daltonisme"] == "aucun"
    for f in ("kdeglobals", "kwinrc", "kcminputrc"):
        apres = ini(os.path.join(cfg, f)); assert apres == {g: v for g, v in avant[f].items()} or {g: v for g, v in apres.items() if v} == {g: v for g, v in avant[f].items() if v}, (f, apres, avant[f])
    assert not os.path.exists(os.path.join(etat_d, "tippos", "confort.json"))
    assert ok("etat")["modifie"] is False

    # 11. Polices changées ailleurs entre-temps : un vieux souvenir ne les écrase pas
    ok("regler", "texte", "grand")
    k = open(os.path.join(cfg, "kdeglobals"), encoding="utf-8").read().replace("font=Inter,12.5,", "font=Cantarell,12,")
    ecrire(os.path.join(cfg, "kdeglobals"), k)
    assert ok("etat")["texte"] == "normal"
    ok("regler", "texte", "grand"); assert ini(os.path.join(cfg, "kdeglobals"))["General"]["font"].startswith("Cantarell,15,")

    # 12. Écriture impossible : une phrase pour l'appli, code 3, et rien de faux dans l'état
    c, o, err = lancer("regler", "curseur", "grand", env={**env, "ECHEC_ECRITURE": "1"}); assert c == 3 and o == "" and err.strip()

print("Confort : tout est bon")

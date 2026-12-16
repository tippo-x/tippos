"""Lecture du texte de l'écran : images fabriquées avec du texte connu, lues par texte-ecran, comparées au texte attendu.
Lancé dans l'image TippOS (Tesseract, Pillow et polices installés). Affiche le taux de lecture de chaque cas."""
import difflib, glob, importlib.machinery, importlib.util, os, subprocess, sys, tempfile
from PIL import Image, ImageDraw, ImageFont
RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPT = f"{RACINE}/system_files/usr/libexec/tippos/texte-ecran"
spec = importlib.util.spec_from_loader("texte_ecran", importlib.machinery.SourceFileLoader("texte_ecran", SCRIPT)); te = importlib.util.module_from_spec(spec); spec.loader.exec_module(te)
def police(langue, taille):
    p = subprocess.run(["fc-match", "-f", "%{file}", f":lang={langue}"], capture_output=True, text=True).stdout
    f = ImageFont.truetype(p, taille)
    try: f.set_variation_by_name("Regular")                           # police variable : sans ça, Pillow prend la graisse la plus fine
    except (OSError, ValueError): pass
    return f
def image(lignes, langue, taille, fond=(255, 255, 255), encre=(20, 20, 20)):
    f = police(langue, taille); w = max(int(f.getlength(l)) for l in lignes) + 40; h = int(taille * 1.5) * len(lignes) + 30
    i = Image.new("RGB", (w, h), fond); d = ImageDraw.Draw(i)
    for n, l in enumerate(lignes): d.text((20, 15 + n * int(taille * 1.5)), l, font=f, fill=encre)
    return i
def vertical(colonnes, taille):
    f = police("ja", taille); h = max(len(c) for c in colonnes) * int(taille * 1.2) + 40; w = len(colonnes) * int(taille * 1.6) + 40
    i = Image.new("RGB", (w, h), (255, 255, 255)); d = ImageDraw.Draw(i)
    for n, c in enumerate(colonnes):                                  # colonnes de droite à gauche, caractères de haut en bas
        for k, ch in enumerate(c): d.text((w - 20 - (n + 1) * int(taille * 1.6) + 5, 20 + k * int(taille * 1.2)), ch, font=f, fill=(20, 20, 20))
    return i
CAS = [  # nom, image, texte attendu, taux minimal
    ("français", image(["Copier le texte de l'écran", "Très utile pour apprendre le japonais"], "fr", 40), "Copier le texte de l'écran\nTrès utile pour apprendre le japonais", 0.90),
    ("anglais", image(["Select an area and copy its text", "Nothing leaves this computer"], "en", 40), "Select an area and copy its text\nNothing leaves this computer", 0.90),
    ("japonais", image(["今日は天気がいいので散歩に行きます", "日本語を勉強しています"], "ja", 44), "今日は天気がいいので散歩に行きます\n日本語を勉強しています", 0.85),
    ("mixte", image(["Chapter 3 : 第三章 はじまり", "Le héros arrive à 東京"], "ja", 40), "Chapter 3 : 第三章 はじまり\nLe héros arrive à 東京", 0.80),
    ("sous-titre clair sur sombre", image(["Où est-ce que tu vas ?"], "fr", 36, (25, 25, 40), (240, 240, 240)), "Où est-ce que tu vas ?", 0.90),
    ("petit texte japonais", image(["日本語を勉強しています"], "ja", 18), "日本語を勉強しています", 0.80),
    ("menu de jeu", image(["ステータス画面を開く", "装備を変更する", "冒険を続けますか？"], "ja", 28, (20, 24, 40), (235, 235, 245)), "ステータス画面を開く\n装備を変更する\n冒険を続けますか？", 0.90),
    ("japonais serré", image(["漢字の読み方を調べるのは大変ですが、", "毎日少しずつ練習すれば必ず上達します。"], "ja", 22), "漢字の読み方を調べるのは大変ですが、\n毎日少しずつ練習すれば必ず上達します。", 0.90),
    ("japonais vertical", vertical(["吾輩は猫である", "名前はまだない"], 48), "吾輩は猫である\n名前はまだない", 0.70),
]
def taux(a, b): return difflib.SequenceMatcher(None, "".join(a.split()), "".join(b.split())).ratio()
def principal():
    echecs, d = [], tempfile.mkdtemp(); os.environ["TEXTE_ECRAN_DEBUG"] = "1"
    for nom, img, attendu, mini in CAS:
        p = f"{d}/c.png"; img.save(p); lu = te.lire(p); r = taux(lu, attendu)
        print(f"{'OK ' if r >= mini else 'ECHEC'} {r:5.0%} (min {mini:.0%})  {nom} : {lu!r}"); r >= mini or echecs.append(nom)
    i = f"{d}/c.png"; CAS[1][1].save(i); assert te.lire(i).count("\n") == 1, "les retours à la ligne doivent rester"
    # nettoyage des espaces entre caractères japonais, sans toucher aux mots latins
    assert te.nettoyer("日 本 語 を hello 世 界\n\n\nok  ") == "日本語を hello 世界\nok", te.nettoyer("日 本 語 を hello 世 界")
    # chaîne complète avec de faux spectacle / wl-copy / notify-send : copie, annulation silencieuse, aucune image qui traîne
    b = f"{d}/bin"; os.makedirs(b)
    for n, s in {"spectacle": 'cp "$FAUX_IMAGE" "${@: -1}"', "wl-copy": 'cat > "$FAUX_PRESSE"', "notify-send": 'echo "$@" >> "$FAUX_NOTIFS"'}.items():
        open(f"{b}/{n}", "w").write("#!/bin/bash\n" + s + "\n"); os.chmod(f"{b}/{n}", 0o755)
    run = f"{d}/run"; os.makedirs(run)
    env = {**os.environ, "PATH": f"{b}:{os.environ['PATH']}", "XDG_RUNTIME_DIR": run, "LANG": "fr_FR.UTF-8", "FAUX_PRESSE": f"{d}/presse", "FAUX_NOTIFS": f"{d}/notifs"}
    for contenu, attendu in ((CAS[0][1], True), (None, False)):
        if os.path.exists(f"{d}/presse"): os.remove(f"{d}/presse")
        if contenu: contenu.save(f"{d}/zone.png"); env["FAUX_IMAGE"] = f"{d}/zone.png"
        else: open(f"{d}/vide", "w").close(); env["FAUX_IMAGE"] = f"{d}/vide"          # zone annulée : fichier vide
        subprocess.run([sys.executable, SCRIPT], env=env, check=True)
        assert os.listdir(run) == [], os.listdir(run)
        assert os.path.exists(f"{d}/presse") == attendu
    assert open(f"{d}/notifs").read().count("Texte copié") == 1
    print("Chaîne complète : copie, annulation silencieuse, fichiers temporaires effacés : OK")
    if echecs: sys.exit("Lecture insuffisante : " + ", ".join(echecs))
principal()

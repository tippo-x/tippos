"""Planche récapitulative : toutes les captures d'une visite en une image, les manquées en rouge."""
import os
from PIL import Image, ImageDraw, ImageFont
POLICE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../system_files/usr/share/fonts/tippos-google-sans-flex/GoogleSansFlex.ttf")
COL, L, H, M, TITRE, NOM = 4, 600, 338, 24, 64, 34          # colonnes, vignette, marge, bandeau de série, ligne du nom

def ecrire(d, xy, texte, taille, couleur, gras=False, largeur=None):
    f = ImageFont.truetype(POLICE, taille)
    if gras: d.text(xy, texte, couleur, f, stroke_width=.4, stroke_fill=couleur); return
    if largeur:                                              # à la ligne aux espaces
        lignes = [""]
        for mot in texte.split():
            if d.textlength(f"{lignes[-1]} {mot}", f) > largeur and lignes[-1]: lignes.append("")
            lignes[-1] = f"{lignes[-1]} {mot}".strip()
        texte = "\n".join(lignes[:8])
    d.text(xy, texte, couleur, f)

def planche(dossier, vues, titre, sortie):
    """vues : [(série, nom, fichier ou None, raison de l'échec)], dans l'ordre."""
    series = list(dict.fromkeys(v[0] for v in vues)); rang = lambda n: (n + COL - 1) // COL
    hauteur = 80 + sum(TITRE + rang(sum(v[0] == s for v in vues)) * (H + NOM + M) for s in series) + M
    p = Image.new("RGB", (COL * (L + M) + M, hauteur), "#16161d"); d = ImageDraw.Draw(p); ecrire(d, (M, 26), titre, 30, "white", True); y = 80
    for s in series:
        ecrire(d, (M, y + 22), s, 24, "#9db2ff", True); y += TITRE
        for i, (_, nom, fichier, raison) in enumerate(v for v in vues if v[0] == s):
            x, yy = M + i % COL * (L + M), y + i // COL * (H + NOM + M)
            if fichier: p.paste(Image.open(f"{dossier}/{fichier}").convert("RGB").resize((L, H), Image.LANCZOS), (x, yy))
            else:
                d.rectangle((x, yy, x + L - 1, yy + H - 1), "#4a1520", "#ff5d6c", 4); ecrire(d, (x + 24, yy + 24), "CAPTURE MANQUÉE", 28, "#ffb3bb", True); ecrire(d, (x + 24, yy + 76), raison, 19, "#ffd9dd", largeur=L - 48)
            ecrire(d, (x, yy + H + 6), nom, 18, "#e8e8f0" if fichier else "#ff8d98")
        y += rang(sum(v[0] == s for v in vues)) * (H + NOM + M)
    p.save(sortie, quality=92)

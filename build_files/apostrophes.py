"""Apostrophes courbes dans les traductions françaises de KDE (« l’énergie », « Capture d’écran ») : les nôtres le sont déjà, celles de KDE sont droites.
  apostrophes.py [dossier des .mo français]        par défaut /usr/share/locale/fr/LC_MESSAGES
Seule une apostrophe entre deux lettres change, et seulement dans le texte traduit (jamais dans le texte anglais qui sert de clé).
Un catalogue illisible est laissé tel quel, avec un avertissement : le pire est une apostrophe droite, jamais une panne."""
import glob, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from textes_mo import catalogue, ecrire_mo, pluriels
DROITE = re.compile(r"(?<=[A-Za-zÀ-ÿ])'(?=[A-Za-zÀ-ÿ])")
dossier = sys.argv[1] if len(sys.argv) > 1 else "/usr/share/locale/fr/LC_MESSAGES"
changes = erreurs = 0
for p in sorted(glob.glob(f"{dossier}/*.mo")):
    try:
        c = catalogue(p); n = 0
        for k, v in c.items():
            if k == "" or "'" not in v: continue
            w = DROITE.sub("\u2019", v)
            if w != v: c[k] = w; n += 1
        if n: ecrire_mo(p, c, pluriels(p)); changes += 1
    except Exception as e:
        erreurs += 1; print(f"::warning title=TippOS::apostrophes : {os.path.basename(p)} laissé tel quel ({e})")
print(f"Apostrophes : {changes} catalogues retouchés, {erreurs} laissés tels quels")

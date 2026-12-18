"""Test de build_files/textes-kde.py : table bien formée, sans doublon, et le script tourne sur un faux catalogue."""
import importlib.util, os, subprocess, sys, tempfile
RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SCRIPT = os.path.join(RACINE, "build_files", "textes-kde.py")
sys.path.insert(0, os.path.join(RACINE, "build_files"))
from textes_mo import catalogue, ecrire_mo
spec = importlib.util.spec_from_file_location("textes_kde", SCRIPT); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
ok = True
def verifie(c, msg):
    global ok
    if not c: ok = False; print("ECHEC :", msg)
T = m.TABLE
verifie(len(T) >= 10, "table trop courte")
for l in T:
    verifie(len(l) == 4 and all(l[i] is None or (isinstance(l[i], str) and l[i].strip()) for i in range(4)) and l[1] and l[3], f"ligne mal formée {l}")
    verifie(l[3] != l[2], f"nouveau = ancien {l}")
    verifie(l[1] != l[3], f"le texte anglais n'est pas la clé d'un texte français {l}")
    verifie("'" not in l[3], f"apostrophe droite dans le nouveau texte {l}")
cles = [(l[0], l[1], l[2]) for l in T]
verifie(len(cles) == len(set(cles)), "doublon dans la table")
with tempfile.TemporaryDirectory() as d:
    ecrire_mo(f"{d}/dolphin.mo", {"": "Content-Type: text/plain; charset=UTF-8\n", "Focus Other View": "Donner le focus à une autre vue", "Intact": "Déjà Bien Écrit"})
    ecrire_mo(f"{d}/kwin.mo", {"": "Content-Type: text/plain; charset=UTF-8\n", "ctx\x04Window Menu": "Menu\u00a0« Fenêtre »", "Undo Fullscreen": "Déjà changé par KDE"})
    r = subprocess.run([sys.executable, "-B", SCRIPT, d], capture_output=True, text=True)
    verifie(r.returncode == 0, "le script a échoué : " + r.stderr)
    verifie("::warning" in r.stdout, "pas d'avertissement pour les textes introuvables")
    c = catalogue(f"{d}/dolphin.mo")
    verifie(c.get("Focus Other View") == "Aller à l’autre vue", "texte non remplacé")
    verifie(c.get("Intact") == "Déjà Bien Écrit", "texte hors table modifié")
    verifie(catalogue(f"{d}/kwin.mo").get("ctx\x04Window Menu") == "Menu de la fenêtre", "clé avec contexte non remplacée")
    verifie(catalogue(f"{d}/kwin.mo").get("Undo Fullscreen") == "Déjà changé par KDE", "la garde n'a pas protégé un texte déjà changé")
    r = subprocess.run([sys.executable, "-B", SCRIPT, d + "/absent"], capture_output=True, text=True)
    verifie(r.returncode == 0, "dossier absent : le script ne doit pas échouer")
print("OK" if ok else "ECHEC"); sys.exit(0 if ok else 1)

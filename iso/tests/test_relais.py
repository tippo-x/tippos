"""Le relais d'ostree : attend pendant une coupure, relance un téléchargement bloqué ou interrompu, abandonne après plusieurs vrais échecs."""
import importlib.machinery, importlib.util, os, tempfile, threading, time
ici = os.path.dirname(os.path.abspath(__file__)); f = f"{ici}/../produit/usr/libexec/tippos-outils/ostree"
s = importlib.util.spec_from_loader("relais", importlib.machinery.SourceFileLoader("relais", f)); r = importlib.util.module_from_spec(s); s.loader.exec_module(r)
r.PAS, r.MUET, r.BLOQUE, r.LENT = .05, .4, .8, 3; d = tempfile.mkdtemp(); temoin = f"{d}/coupure"; ligne = [True]
def lancer(script, recu=lambda: 0):
    open(f"{d}/n", "w").write("0"); p = f"{d}/faux"; open(p, "w").write('#!/bin/bash\nN=$(($(cat %s/n)+1)); echo $N > %s/n\n%s\n' % (d, d, script)); os.chmod(p, 0o755)
    t = time.monotonic(); c = r.telecharger([p], temoin, recu, lambda: ligne[0]); assert not os.path.exists(temoin), "le message de coupure reste affiché"
    return c, int(open(f"{d}/n").read()), time.monotonic() - t
def couper(duree):
    ligne[0] = False; vus = []
    def suite(): time.sleep(duree); vus.append(os.path.exists(temoin)); ligne[0] = True
    threading.Thread(target=suite).start(); return vus
assert lancer("exit 0")[:2] == (0, 1)
v = couper(1); c, n, t = lancer('[ $N = 1 ] && exit 1; exit 0'); assert (c, n, v) == (0, 2, [True]) and t >= 1, "coupure avec erreur : attendre, puis relancer"
v = couper(1.5); c, n, t = lancer('[ $N = 1 ] && sleep 60; exit 0'); assert (c, n, v) == (0, 2, [True]) and t < 20, "coupure muette : prévenir, puis relancer ce qui reste bloqué"
v = couper(1.2); c, n, t = lancer('sleep 1.6; exit 0'); assert (c, n, v) == (0, 1, [True]), "la connexion repart d'elle-même : ne rien relancer"
c, n, t = lancer('exit 3'); assert (c, n) == (3, r.ESSAIS), "vrais échecs : abandonner avec le code d'origine"
c, n, t = lancer('[ $N = 1 ] && sleep 60; exit 0'); assert (c, n) == (0, 2) and 3 <= t < 20, "bloqué sans coupure : patienter, puis relancer"
m = [0]
def recu(): m[0] += 300_000; return m[0]
assert lancer('sleep 2; exit 0', recu)[:2] == (0, 1), "lent mais vivant : ne pas toucher"
print("Relais d'ostree : tout est bon")

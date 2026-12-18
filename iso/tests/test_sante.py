"""Tests des décisions de la santé du démarrage et de la remise à zéro de l'apparence : python3 test_sante.py"""
import importlib.machinery, importlib.util, os, sys, tempfile
sys.dont_write_bytecode = True
if os.name == "nt": sys.modules.setdefault("pwd", type(sys)("pwd"))          # essai sur Windows : le module n'existe pas, la logique essayée ici n'en a pas besoin
ici = os.path.dirname(os.path.abspath(__file__)); L = os.path.join(ici, "../../system_files/usr/libexec/tippos")
def charger(nom):
    l = importlib.machinery.SourceFileLoader(nom, os.path.join(L, nom)); m = importlib.util.module_from_spec(importlib.util.spec_from_loader(nom, l)); l.exec_module(m); return m
S = charger("sante")

# Version nouvelle (n) sur une version bonne (b) : deux échecs rangent les réglages du compte, le troisième revient à la version d'avant
e = S.reussite({}, "b"); assert e["bon"] == "b" and e["echecs"] == 0
assert S.echec(e, "ana", "n", "b") is None
assert S.echec(e, "ana", "n", "b") == "reglages" and e["remis"] == ["ana"]
assert S.echec(e, "ana", "n", "b") == "retour"
# Une version déjà bonne ne revient jamais en arrière toute seule (autre cause : on ne change pas de version pour rien)
e = S.reussite({}, "b")
assert [S.echec(e, "ana", "b", "x") for _ in range(4)] == [None, "reglages", None, None]
# La version d'avant doit être celle qui a marché : sinon on ne bouge pas
e = S.reussite({}, "b"); assert [S.echec(e, "", "n", "autre") for _ in range(4)] == [None] * 4
# Pas de retour sans version bonne connue ; l'écran sans compte (partie graphique morte) compte aussi
e = {}; assert [S.echec(e, "", "n", "b") for _ in range(3)] == [None] * 3
e = S.reussite({}, "b"); assert [S.echec(e, "", "n", "b") for _ in range(3)] == [None, None, "retour"]
# Un bureau qui s'ouvre remet tout à zéro
e = S.reussite(e, "n"); assert e["echecs"] == 0 and e["comptes"] == {} and e["remis"] == [] and e["bon"] == "n"

# Sessions : seulement celles d'une personne, pas l'écran de connexion ni une session à distance
assert S.lire_session("UID=1000\nUSER=ana\nCLASS=user\nSERVICE=plasmalogin\n") == (1000, "ana")
assert S.lire_session("UID=961\nUSER=plasmalogin\nCLASS=greeter\n") is None and S.lire_session("UID=1000\nUSER=ana\nCLASS=user\nREMOTE=1\n") is None
assert S.graphique("CLASS=greeter\n") and S.graphique("CLASS=user\n") and not S.graphique("CLASS=background\n")

# Apparence : les réglages partent de côté (pas effacés), la langue reste, les fichiers de la personne ne bougent pas, et on peut tout reprendre
with tempfile.TemporaryDirectory() as h:
    for k in ("HOME", "XDG_CONFIG_HOME", "XDG_DATA_HOME", "XDG_STATE_HOME", "XDG_CACHE_HOME"): os.environ.pop(k, None)
    os.environ["HOME"] = os.environ["USERPROFILE"] = h
    R = charger("reparer")
    def ecrire(p, t):
        os.makedirs(os.path.dirname(f"{h}/{p}"), exist_ok=True); open(f"{h}/{p}", "w", encoding="utf-8").write(t)
    ecrire(".config/plasma-org.kde.plasma.desktop-appletsrc", "abîmé"); ecrire(".config/plasma-workspace/env/x.sh", "export QT_QPA_PLATFORM=rien"); ecrire(".config/kdeglobals", "k"); ecrire(".config/plasma-localerc", "fr")
    ecrire(".config/google-chrome/Default", "mes onglets"); ecrire("Documents/lettre.txt", "important"); ecrire(".local/state/tippos/migration", "x"); ecrire(".local/state/tippos/bienvenue", "")
    assert R.apparence() == 0
    assert not os.path.exists(f"{h}/.config/plasma-org.kde.plasma.desktop-appletsrc") and not os.path.exists(f"{h}/.config/plasma-workspace") and not os.path.exists(f"{h}/.config/kdeglobals")
    assert open(f"{h}/.config/plasma-localerc", encoding="utf-8").read() == "fr" and open(f"{h}/Documents/lettre.txt", encoding="utf-8").read() == "important" and open(f"{h}/.config/google-chrome/Default", encoding="utf-8").read() == "mes onglets"
    assert not os.path.exists(f"{h}/.local/state/tippos/migration") and os.path.exists(f"{h}/.local/state/tippos/bienvenue")
    assert len(os.listdir(f"{h}/.local/share/tippos/reglages-avant")) == 1
    assert R.annuler() == 0 and open(f"{h}/.config/kdeglobals", encoding="utf-8").read() == "k" and open(f"{h}/.config/plasma-org.kde.plasma.desktop-appletsrc", encoding="utf-8").read() == "abîmé"
    assert len(os.listdir(f"{h}/.local/share/tippos/reglages-avant")) == 0          # rien d aujourd hui à ranger ici : le dossier repris est vidé
import struct
b = struct.pack("iIII", 1, S.ARRIVE & 0x100, 0, 16) + b"3\0" * 0 + b"x" * 0
n = b"4\0" + b"\0" * 14; ev = struct.pack("iIII", 1, 0x80, 0, 16) + n + struct.pack("iIII", 1, 0x200, 0, 16) + b"c1\0" + b"\0" * 13
assert S.evenements(ev) == [(0x80, "4"), (0x200, "c1")]
assert S.valide("4") and not S.valide("4.ref") and not S.valide(".#4abc")
print("test_sante : ok")

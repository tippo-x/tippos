"""Tests de l'analyse de `bootc status --json` pour l'appli Versions : python3 test_versions.py"""
import importlib.machinery, importlib.util, json, os, sys
sys.dont_write_bytecode = True
f = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../system_files/usr/libexec/tippos/versions")
l = importlib.machinery.SourceFileLoader("versions", f); s = importlib.util.spec_from_loader("versions", l); V = importlib.util.module_from_spec(s); l.exec_module(V)

def entree(version, date, digest):
    return {"image": {"image": {"image": "ghcr.io/tippo-x/tippos-amd:latest", "transport": "registry"}, "version": version, "timestamp": date, "imageDigest": "sha256:" + digest},
            "cachedUpdate": None, "incompatible": False, "pinned": False, "store": "ostreeContainer", "ostree": {"checksum": digest, "deploySerial": 0}}
def hote(booted=None, staged=None, rollback=None, queued=False):
    return json.dumps({"apiVersion": "org.containers.bootc/v1", "kind": "BootcHost", "metadata": {"name": "host"},
        "spec": {"image": {"image": "ghcr.io/tippo-x/tippos-amd:latest", "transport": "registry"}, "bootOrder": "default"},
        "status": {"staged": staged, "booted": booted, "rollback": rollback, "rollbackQueued": queued, "type": "bootc"}})
A = entree("43.20261203.0", "2026-12-03T04:09:00Z", "aa" * 32); B = entree("43.20261210.0", "2026-12-10T04:12:00Z", "bb" * 32); C = entree("43.20261217.0", "2026-12-17T04:10:00Z", "cc" * 32)

r = V.analyser(hote(B, None, A))                         # cas courant : une version d'avant, rien en attente
assert r["en_cours"]["version"] == "43.20261210.0" and r["en_cours"]["date"] == "2026-12-10T04:12:00Z" and r["en_cours"]["empreinte"] == "bb" * 6
assert r["avant"]["version"] == "43.20261203.0" and r["attente"] is None and r["retour_prevu"] is False
r = V.analyser(hote(B, C, A))                            # mise à jour téléchargée, en attente
assert r["attente"]["version"] == "43.20261217.0" and r["avant"]["version"] == "43.20261203.0"
r = V.analyser(hote(B))                                  # première installation : ni version d'avant ni attente
assert r["en_cours"] and r["avant"] is None and r["attente"] is None
r = V.analyser(hote(B, None, A, queued=True)); assert r["retour_prevu"] is True
r = V.analyser(hote({"image": {"image": {"image": "x"}, "version": None, "timestamp": None, "imageDigest": "sha256:" + "dd" * 32}})) # image sans version
assert r["en_cours"]["version"] == "" and r["en_cours"]["date"] == ""
for mauvais in ("", "pas du json", "[]", "{}", '{"status": null}', hote(None, C, A), json.dumps({"status": {"booted": None}})):
    try: V.analyser(mauvais); raise SystemExit("aurait dû refuser : " + mauvais[:30])
    except ValueError: pass
assert V.RESEAU.search("error: Pulling: Could not resolve host") and V.RESEAU.search("dial tcp: connection refused") and not V.RESEAU.search("error: no space left on device")
import datetime, tempfile
V.MEMO = tempfile.mkdtemp() + "/retour-le"; J = datetime.date(2026, 12, 17)
assert V.pause(J) is None
open(V.MEMO, "w").write("2026-12-17"); assert V.pause(J) == "2026-12-31" and V.pause(datetime.date(2026, 12, 30)) and V.pause(datetime.date(2026, 12, 31)) is None
open(V.MEMO, "w").write("n'importe quoi"); assert V.pause(J) is None, "un fichier abîmé ne doit pas bloquer les mises à jour"
V.reprendre(); V.reprendre(); assert V.pause(J) is None
print("Versions : tout est bon")

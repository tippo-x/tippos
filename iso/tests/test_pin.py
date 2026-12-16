"""Tests du service du PIN, sans droits ni système : python3 test_pin.py"""
import importlib.machinery, importlib.util, os, sys, tempfile
sys.dont_write_bytecode = True
f = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../system_files/usr/libexec/tippos/pin-service")
l = importlib.machinery.SourceFileLoader("pin", f); s = importlib.util.spec_from_loader("pin", l); P = importlib.util.module_from_spec(s); l.exec_module(P)
assert P.chiffres("&é\"'".encode()) == b"1234" and P.chiffres("à_ç".encode()) == b"089" and P.chiffres("+ěš".encode()) == b"123" and P.chiffres(b"2580") == b"2580" and P.chiffres(b"secret") == b"secret" and P.chiffres(b"\xff") == b"\xff"
class U: pw_uid = 1000
with tempfile.TemporaryDirectory() as t:
    P.BASE = t; P.pwd.getpwnam = lambda n: U if n == "ok" else (_ for _ in ()).throw(KeyError(n)); P.mot_de_passe = lambda u: b"le-vrai"
    P.ecrire(1000, {"pin": P.derive(b"2580", "00" * 16), "sel": "00" * 16}); r = lambda *a, t=1e6: P.repondre(*a, maintenant=t)
    assert r("pin", "ok", b"2580", 0) == b"Mle-vrai" and r("pin", "ok", b"2580", 1000) == b"O", "bon PIN"
    assert r("pin", "ok", "é(_à".encode(), 1000) == b"O", "bon PIN, rangée AZERTY sans Maj"
    assert r("pin", "ok", b"2580", 1001) == b"N" and r("pin", "inconnu", b"2580", 0) == b"N" and r("auto", "ok", b"", 0) == b"N" and r("auto", "ok", b"", 1000) == b"N", "demandes refusées"
    for _ in range(9): assert r("pin", "ok", b"un mot de passe", 1000) == b"N"
    assert r("pin", "ok", b"2580", 1000) == b"O", "taper son mot de passe ne bloque pas le PIN"
    for _ in range(5): r("pin", "ok", b"0000", 1000)
    assert r("pin", "ok", b"2580", 1000) == b"N" and r("pin", "ok", b"2580", 1000, t=1e6 + 899) == b"N" and r("pin", "ok", b"2580", 1000, t=1e6 + 901) == b"O", "blocage de 15 minutes"
print("PIN : tout est bon")

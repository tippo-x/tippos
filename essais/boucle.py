"""Démarre l'ISO n fois et compte les démarrages figés. python3 boucle.py <iso> <n> <dossier>"""
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from vm import VM
iso, n, d = sys.argv[1], int(sys.argv[2]), sys.argv[3]; ratés = []; temps = []
for i in range(n):
    vm = VM(f"/tmp/b{i}", d); t = time.monotonic(); vm.demarrer([], iso=iso)
    if i == 0:
        for k in range(44): time.sleep(1); vm.capture(f"suite-{k + 1:02d}s")
    ok = False
    while time.monotonic() - t < 110:
        time.sleep(2)
        if vm.sh("ls /usr/share/tippos-installateur >/dev/null && pgrep -f tippos-installateur/interface.py; echo fini", 4): ok = True; break
    temps.append(round(time.monotonic() - t)); print(i, "ouvert" if ok else "FIGÉ", temps[-1], "s", flush=True)
    if not ok: ratés.append(i); vm.capture(f"fige-{i}")
    vm.p.kill(); vm.p.wait()
print(f"RESULTAT {len(ratés)} figés sur {n}, temps {sorted(temps)}")
sys.exit(1 if ratés else 0)

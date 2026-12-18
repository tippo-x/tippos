#!/usr/bin/env python3
"""Dans la machine virtuelle, après les ouvertures de Réglages lancées sous strace (OUV_ENV="strace -f -ttt -e trace=openat,execve -o /tmp/st-$(date +%s%N).txt") :
où va le temps de chaque ouverture ? Fichiers ouverts par tranche de 100 ms, répertoires les plus lus, plus longs trous."""
import collections, glob, re, subprocess
def sh(c): return subprocess.run(c, shell=True, capture_output=True, text=True).stdout
print("Qt :", sh("rpm -q qt6-qtdeclarative").strip(), "; qmlcache :", sh("find ~/.cache/systemsettings -name '*.qmlc' 2>/dev/null | wc -l").strip(), "fichiers ; marque :", sh("cat ~/.cache/tippos/reglages-chaud 2>&1").strip()[:90])
print("préchauffe :", sh("journalctl --user -u tippos-reglages-prechauffe --no-pager -o short-monotonic | cut -c1-160 | tail -5"))
for fich in sorted(glob.glob("/tmp/st-*.txt")):
    E = []
    for l in open(fich, errors="replace"):
        m = re.match(r"(\d+)\s+([\d.]+)\s+(\w+)\((?:AT_FDCWD, )?\"([^\"]*)\".*\)\s+=\s+(-?\d+)(.*)", l)
        if m: E.append((float(m[2]), int(m[1]), m[3], m[4], int(m[5])))
    if not E: continue
    t0 = E[0][0]; fin = E[-1][0] - t0
    print(f"\n=== {fich} : {len(E)} appels en {fin:.2f} s ; processus : {len({e[1] for e in E})}")
    B = collections.defaultdict(lambda: [0, 0, collections.Counter()])
    for t, p, c, ch, r in E:
        b = B[int((t - t0) * 10)]; b[0] += 1; b[1] += r < 0; b[2]["/".join(ch.split("/")[:6])] += 1
    for k in sorted(B): print(f"{k / 10:4.1f} s : {B[k][0]:4d} ouvertures ({B[k][1]} échecs) ; " + " ; ".join(f"{n}×{d[-48:]}" for d, n in B[k][2].most_common(3)))
    print("-- plus longs trous (durée, instant, appel suivant) :")
    for d, t, x in sorted(((b[0] - a[0], a[0] - t0, b[3]) for a, b in zip(E, E[1:])), reverse=True)[:12]: print(f"{d:5.2f} @{t:5.2f} {x[-110:]}")
    print("-- .so et .qml ouverts :", sum(e[3].endswith(".so") or ".so." in e[3] for e in E), "/", sum(e[3].endswith(".qml") for e in E), "; .desktop :", sum(e[3].endswith(".desktop") for e in E), "; .json :", sum(e[3].endswith(".json") for e in E))

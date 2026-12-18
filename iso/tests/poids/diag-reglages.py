#!/usr/bin/env python3
"""Dans la machine virtuelle, après les ouvertures de Réglages lancées avec QT_DEBUG_PLUGINS et qt.qml.diskcache : où va le temps (journal de l'unité ouv-reglages, une série par ouverture)."""
import glob, os, re, subprocess
def sh(c): return subprocess.run(c, shell=True, capture_output=True, text=True).stdout
print("outils :", sh("command -v perf strace ltrace gdb valgrind").split())
print("qmlc dans /usr :", sh("find /usr -name '*.qmlc' | wc -l").strip(), "; qml hors qrc (fichiers) :", sh("find /usr/share/kpackage /usr/share/plasma -name '*.qml' 2>/dev/null | wc -l").strip(), "; kcms en fichiers :", sh("ls /usr/share/kpackage/kcms 2>/dev/null | wc -l").strip())
print("caches :", sh("du -sk ~/.cache/systemsettings ~/.cache/qtshadercache* ~/.cache/QtShaderCache* ~/.cache/qt* 2>/dev/null").split())
print("qmlcache :", sh("find ~/.cache -path '*qmlcache*' -name '*.qmlc' | sed 's|.*/||' | wc -l").strip(), "fichiers ;", sh("find ~/.cache -path '*qmlcache*' | head -3").strip())
print("Qt :", sh("rpm -q qt6-qtdeclarative systemsettings").strip().replace("\n", " ; "))
L = []
for l in sh("journalctl --user -u ouv-reglages -o short-monotonic --no-pager").splitlines():
    m = re.match(r"\[\s*([\d.]+)\]\s+\S+\s+(.*)", l)
    if m: L.append((float(m[1]), m[2]))
S, cur = [], []
for t, x in L:
    if cur and t - cur[-1][0] > 15: S.append(cur); cur = []
    cur.append((t, x))
if cur: S.append(cur)
for i, s in enumerate(S):
    t0 = s[0][0]; print(f"\n=== ouverture {i + 1} : {len(s)} lignes, {s[-1][0] - t0:.2f} s de journal")
    dc = [(t - t0, x) for t, x in s if "diskcache" in x or "qmlc" in x or "cache" in x.lower() and "qml" in x.lower()]
    print(f"-- cache QML : {len(dc)} lignes")
    for t, x in dc[:40]: print(f"{t:6.2f} {x[:190]}")
    bib = [(t - t0, re.sub(r".*/", "", x.split("loaded library")[-1].strip())) for t, x in s if "loaded library" in x]
    print(f"-- bibliothèques chargées ({len(bib)}) : " + " ".join(f"{t:.2f}:{b}" for t, b in bib if not b.startswith(("libQt6", "libKF6")))[:3500])
    g = [(b[0] - a[0], a[0] - t0, b[1]) for a, b in zip(s, s[1:]) if b[0] - a[0] > .04]
    print("-- trous de plus de 40 ms (durée, instant, ligne qui suit) :")
    for d, t, x in sorted(g, reverse=True)[:25]: print(f"{d:5.2f} @{t:5.2f} {x[:170]}")
    print("-- scénegraphe :", " | ".join(x[:120] for t, x in s if re.search(r"QSG|scenegraph|renderer|Vulkan|OpenGL|software", x, re.I))[:700])

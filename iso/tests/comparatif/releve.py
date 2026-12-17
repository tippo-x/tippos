#!/usr/bin/python3
"""Relevé dans la machine mesurée (root). releve.py <secondes de fenêtre pour le processeur>. Rend un JSON."""
import json, os, re, subprocess, sys, time
def lire(p):
    try: return open(p, errors="replace").read()
    except OSError: return ""
def sh(c, d=40):
    try: return subprocess.run(["sh", "-c", c], capture_output=True, text=True, timeout=d, errors="replace").stdout.strip()
    except Exception: return ""
def champs(t): return {m[0]: int(m[1]) for m in re.findall(r"(?m)^(\w+):\s+(\d+)", t)}
def pere(p): s = lire(f"/proc/{p}/stat"); return int(s[s.rindex(")") + 2:].split()[1]) if s else 0
def outil(p, memo):
    """Vrai pour la console des essais et tout ce qu'elle lance : on ne se mesure pas soi-même."""
    q, chaine, r = p, [], False
    while q > 1:
        if q in memo: r = memo[q]; break
        chaine.append(q)
        try:
            if "vport" in os.readlink(f"/proc/{q}/fd/0"): r = True; break
        except OSError: pass
        q = pere(q)
    for c in chaine: memo[c] = r
    return r
def processus():
    memo, moi, L = {}, os.getpid(), []
    for p in (int(x) for x in os.listdir("/proc") if x.isdigit()):
        cmd = lire(f"/proc/{p}/cmdline")
        if not cmd or p == moi or outil(p, memo): continue
        c = champs(lire(f"/proc/{p}/smaps_rollup"))
        if c: L.append({"pid": p, "nom": lire(f"/proc/{p}/comm").strip(), "cmd": cmd.replace("\0", " ")[:110], "pss": c.get("Pss", 0), "rss": c.get("Rss", 0), "anon": c.get("Pss_Anon", 0)})
    return L
def stat(): return [int(x) for x in lire("/proc/stat").split("\n")[0].split()[1:]], int(re.search(r"ctxt (\d+)", lire("/proc/stat"))[1])
m = champs(lire("/proc/meminfo")); L = processus(); t = {}
for q in L: a = t.setdefault(q["nom"], [0, 0]); a[0] += 1; a[1] += q["pss"]
r = {"uptime": float(lire("/proc/uptime").split()[0]), "memoire": {"utilise": m["MemTotal"] - m["MemAvailable"], **{k: m[k] for k in ("MemTotal", "MemAvailable", "MemFree", "Cached", "Shmem", "AnonPages", "Slab", "SUnreclaim", "SwapTotal", "SwapFree") if k in m}},
     "pss_total": sum(q["pss"] for q in L), "programmes": len(L), "dix_plus_lourds": sorted(([n, v[0], v[1]] for n, v in t.items()), key=lambda x: -x[2])[:10], "tous": sorted(([n, v[0], v[1]] for n, v in t.items()), key=lambda x: -x[2])[:40],
     "services": len([1 for l in sh("systemctl list-units --type=service --state=running --no-legend --no-pager").splitlines() if l.strip()]),
     "analyse": sh("systemd-analyze time 2>&1 | head -3"), "noyau": sh("uname -r"), "os": sh("grep -E '^(PRETTY_NAME|VERSION_ID)=' /etc/os-release"),
     "montages": sh("findmnt -rbn -o TARGET,SOURCE,FSTYPE,SIZE,USED | grep -vE ' (tmpfs|devtmpfs|proc|sysfs|cgroup2|securityfs|debugfs|tracefs|configfs|fusectl|efivarfs|bpf|pstore|mqueue|hugetlbfs|autofs|binfmt_misc|devpts|selinuxfs|ramfs) '"),
     "sessions": sh("ps -eo comm= | grep -E '^(plasmashell|kwin_wayland|kwin_x11|lxqt-panel|xfce4-panel|icewm|fluxbox|jwm|openbox|pcmanfm-qt|xfdesktop|sddm|lightdm|plasma-login)' | sort | uniq -c | tr '\\n' ';'")}
a, c0 = stat(); time.sleep(float(sys.argv[1])); b, c1 = stat(); d = [y - x for x, y in zip(a, b)]
r["cpu_pct"] = round(100 * (sum(d[:8]) - d[3] - d[4]) / max(1, sum(d[:8])), 2); r["reveils_s"] = round((c1 - c0) / float(sys.argv[1])); r["coeurs"] = os.cpu_count()
print(json.dumps(r, ensure_ascii=False))

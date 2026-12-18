#!/usr/bin/python3
"""Lancé en root DANS la machine : mémoire, processeur et réveils de quelques programmes.   pese.py <attente> <durée> <programme>..."""
import glob, json, os, pwd, re, sys, time
UID = pwd.getpwnam("essai").pw_uid
def lire(p):
    try: return open(p, errors="replace").read()
    except OSError: return ""
def champs(t): return {m[0]: int(m[1]) for m in re.findall(r"(?m)^(\w+):\s+(\d+)", t)}
def trouver(noms): return {n: p for p in os.listdir("/proc") if p.isdigit() for n in [re.sub("^tippos-barre.*", "tippos-barre", lire(f"/proc/{p}/comm").strip())] if n in noms and os.stat(f"/proc/{p}").st_uid == UID}
def activite(p):
    s = lire(f"/proc/{p}/stat"); c = s[s.rindex(")") + 2:].split()
    fils = {}
    for t in glob.glob(f"/proc/{p}/task/*"): n = lire(f"{t}/comm").strip(); fils[n] = fils.get(n, 0) + champs(lire(f"{t}/status")).get("voluntary_ctxt_switches", 0)
    return (int(c[11]) + int(c[12])) / os.sysconf("SC_CLK_TCK"), sum(fils.values()), fils
attente, duree, noms = float(sys.argv[1]), float(sys.argv[2]), sys.argv[3:]
time.sleep(attente); p = trouver(noms); a = {n: activite(i) for n, i in p.items()}; time.sleep(duree); r = {}
for n, i in p.items():
    c = champs(lire(f"/proc/{i}/smaps_rollup")); b = activite(i)
    r[n] = {"pss": c["Pss"] / 1024, "prive": (c["Private_Clean"] + c["Private_Dirty"]) / 1024, "anon": c["Pss_Anon"] / 1024, "fichiers": c["Pss_File"] / 1024, "partage": c.get("Pss_Shmem", 0) / 1024, "rss": c["Rss"] / 1024, "calcul": b[0], "cpu": b[0] - a[n][0], "reveils": b[1] - a[n][1], "fils": len(os.listdir(f"/proc/{i}/task")), "reveils_par_fil": {k: b[2][k] - a[n][2].get(k, 0) for k in b[2] if b[2][k] - a[n][2].get(k, 0)}}
m = champs(lire("/proc/meminfo")); r["utilise"] = (m["MemTotal"] - m["MemAvailable"]) / 1024; print(json.dumps(r))

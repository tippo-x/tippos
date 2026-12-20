#!/usr/bin/python3
"""Relevé de poids, lancé en root DANS la machine mesurée.
  releve.py etat [secondes d'attente après le bureau]    tout : mémoire par programme, processeur, réveils, disque, services, ouverture de session (JSON)
  releve.py court <attente> <programme>...               mémoire de quelques programmes, après l'attente
  releve.py scripts                                      temps et mémoire de chaque script TippOS, à froid puis à chaud"""
import collections, glob, json, os, pwd, re, resource, subprocess, sys, time
COMPTE = "essai"
UID = pwd.getpwnam(COMPTE).pw_uid
ENV = {"XDG_RUNTIME_DIR": f"/run/user/{UID}", "DBUS_SESSION_BUS_ADDRESS": f"unix:path=/run/user/{UID}/bus", "WAYLAND_DISPLAY": "wayland-0", "HOME": f"/home/{COMPTE}", "USER": COMPTE, "PATH": "/usr/bin:/usr/sbin",
       "XDG_CURRENT_DESKTOP": "KDE", "QT_QPA_PLATFORM": "wayland", "LANG": "fr_FR.UTF-8"}
def lire(p):
    try: return open(p, errors="replace").read()
    except OSError: return ""
def sh(c, session=False, delai=60):
    a = ["runuser", "-u", COMPTE, "--", "env", *[f"{k}={v}" for k, v in ENV.items()], "bash", "-c", c] if session else ["bash", "-c", c]
    try: return subprocess.run(a, capture_output=True, text=True, timeout=delai, errors="replace").stdout.strip()
    except subprocess.TimeoutExpired: return ""
def pids(): return [int(p) for p in os.listdir("/proc") if p.isdigit()]
def champs(t): return {m[0]: int(m[1]) for m in re.findall(r"(?m)^(\w+):\s+(\d+)", t)}
def ident(p):
    a = lire(f"/proc/{p}/cmdline").replace("\0", " ").strip(); n = lire(f"/proc/{p}/comm").strip()
    if re.match(r"(/usr)?/bin/(python3?|bash|sh)\b|python3", a): n += " " + os.path.basename((a.split() + ["", ""])[1])
    return n, a[:140]
def memoire(p):
    c = champs(lire(f"/proc/{p}/smaps_rollup")); return {k: c.get(k, 0) for k in ("Pss", "Pss_Anon", "Pss_File", "Pss_Shmem", "Rss", "SwapPss")} if c else None
def activite():
    """Par processus : centièmes de seconde de calcul, réveils (tous les fils), octets lus."""
    r = {}
    for p in pids():
        s = lire(f"/proc/{p}/stat")
        if not s: continue
        c = s[s.rindex(")") + 2:].split(); v = 0
        for t in glob.glob(f"/proc/{p}/task/*/status"): v += champs(lire(t)).get("voluntary_ctxt_switches", 0)
        r[p] = (int(c[11]) + int(c[12]), v, champs(lire(f"/proc/{p}/io")).get("read_bytes", 0), int(c[19]))
    return r
def zones(p):
    """Où va la mémoire d'un programme : par fichier ou par genre, et les grands blocs (textures, tampons)."""
    z, gros = collections.Counter(), collections.Counter(); nom = None
    for l in lire(f"/proc/{p}/smaps").splitlines():
        if m := re.match(r"([0-9a-f]+)-([0-9a-f]+) \S+ \S+ \S+ \S+\s*(.*)", l): nom = re.sub(r"\[anon:.*", "[anon]", m[3]) or "[anon]"; taille = (int(m[2], 16) - int(m[1], 16)) // 1024
        elif l.startswith("Pss:"):
            k = int(l.split()[1]); z[nom] += k
            if k >= 1000 and (nom.startswith(("[", "/dev", "/memfd", "/SYSV", "/run")) or "(deleted)" in nom): gros[f"{nom} {taille} Ko"] += 1
    return {"zones": z.most_common(45), "gros": gros.most_common(60)}
def systeme():
    m = champs(lire("/proc/meminfo")); d = [l.split() for l in lire("/proc/diskstats").splitlines()]
    return {"utilise": m["MemTotal"] - m["MemAvailable"], **{k: m[k] for k in ("MemTotal", "MemFree", "MemAvailable", "Cached", "Shmem", "AnonPages", "Mapped", "Slab", "SUnreclaim", "KernelStack", "PageTables", "Percpu", "SwapTotal", "SwapFree") if k in m},
            "lus_Mo": sum(int(x[5]) for x in d if re.fullmatch(r"sd[a-z]|vd[a-z]", x[2])) // 2048, "lectures": sum(int(x[3]) for x in d if re.fullmatch(r"sd[a-z]|vd[a-z]", x[2]))}
def unites(session):
    u = "--user" if session else ""
    t = sh(f"systemctl {u} show '*.service' '*.target' '*.scope' -p Id,ActiveState,SubState,MainPID,MemoryCurrent,InactiveExitTimestampMonotonic,ExecMainStartTimestampMonotonic,ExecMainExitTimestampMonotonic,ActiveEnterTimestampMonotonic,InactiveEnterTimestampMonotonic", session)
    r = []
    for b in t.split("\n\n"):
        d = dict(l.split("=", 1) for l in b.splitlines() if "=" in l)
        if d.get("InactiveExitTimestampMonotonic", "0") != "0": r.append(d)
    return r
def fils():
    """Par fil : (programme, nom du fil, réveils) : sert à dire QUEL fil réveille un programme."""
    r = {}
    for p in pids():
        for t in glob.glob(f"/proc/{p}/task/*"):
            v = champs(lire(t + "/status")).get("voluntary_ctxt_switches")
            if v is not None: r[(p, os.path.basename(t))] = (lire(f"/proc/{p}/comm").strip(), lire(t + "/comm").strip(), v)
    return r
def etat(attente=120):
    pret = f"/run/user/{UID}/tippos-bureau-pret"
    while not os.path.exists(pret): time.sleep(1)
    while time.time() - os.path.getmtime(pret) < attente: time.sleep(1)
    moi, a, f0, t0, s0 = os.getpid(), activite(), fils(), time.monotonic(), lire("/proc/stat"); time.sleep(60); b, f1, t1, s1 = activite(), fils(), time.monotonic(), lire("/proc/stat")
    sysm = systeme(); hz = os.sysconf("SC_CLK_TCK"); l = []
    for p, v in b.items():
        if p == moi or not (m := memoire(p)): continue
        n, c = ident(p); x = a.get(p, (0, 0, 0, 0)); cg = lire(f"/proc/{p}/cgroup").strip().split("::")[-1]
        l.append({"pid": p, "nom": n, "cmd": c, "uid": os.stat(f"/proc/{p}").st_uid, "unite": cg.rsplit("/", 1)[-1], "session": "user@" in cg or "session-" in cg, **m, "cpu": round((v[0] - x[0]) * 100 / hz / (t1 - t0), 2), "cpu_total": round(v[0] / hz, 2), "reveils": round((v[1] - x[1]) / (t1 - t0), 1), "lu_Mo": round(v[2] / 1048576, 1), "depart": round(v[3] / hz, 2)})
    tot = lambda s: list(map(int, s.split("\n")[0].split()[1:])); d = [y - x for x, y in zip(tot(s0), tot(s1))]; ctx = lambda s: int(re.search(r"ctxt (\d+)", s)[1]); it = lambda s: int(re.search(r"(?m)^intr (\d+)", s)[1])
    dehors = {"systemd-analyze": sh("systemd-analyze time; systemd-analyze blame --no-pager | head -60"), "session-blame": sh("systemd-analyze --user time; systemd-analyze --user blame --no-pager | head -60", True),
              "minuteries": sh("systemctl list-timers --all --no-pager --no-legend"), "minuteries-session": sh("systemctl --user list-timers --all --no-pager --no-legend", True),
              "effets": sh("busctl --user get-property org.kde.KWin /Effects org.kde.kwin.Effects loadedEffects", True), "kded": sh("busctl --user call org.kde.kded6 /kded org.kde.kded6 loadedModules", True),
              "rendu": sh("qdbus-qt6 org.kde.KWin /KWin org.kde.KWin.supportInformation | grep -iE 'renderer|compositing|platform|geometry|scale'", True),
              "journal": sh(f"journalctl -b --no-pager -o short-monotonic | grep -E 'TippOS|New session|ksplash|Started plasma' | grep -v audit | tail -400"),
              "autostart": sh("grep -H '^Exec=' /etc/xdg/autostart/*.desktop ~/.config/autostart/*.desktop; systemctl --user list-unit-files --state=enabled --no-pager --no-legend", True), "actives": sh("systemctl list-unit-files --state=enabled --no-pager --no-legend"),
              "sessions": sh("loginctl list-sessions --no-legend"), "free": sh("free -m"), "zram": sh("zramctl --noheadings --raw; cat /proc/pressure/memory"), "modules": sh("lsmod | sort -k2 -n -r | head -50"),
              "demande": sh("busctl --user list --no-pager --no-legend | awk '$2 ~ /^[0-9]+$/ {print $1, $3, $8}' | grep -v '^:'", True)}
    for q in l:                                     # les fils qui réveillent le plus, pour les programmes à plus de 1,5 réveil par seconde
        if q["reveils"] >= 1.5: q["fils"] = sorted(([k[1], v[1], round((v[2] - f0[k][2]) / (t1 - t0), 1)] for k, v in f1.items() if k[0] == q["pid"] and k in f0), key=lambda x: -x[2])[:6]
    gros = {}
    for q in l:
        if q["nom"] in ("plasmashell", "kwin_wayland"): gros[f"{q['nom']}-{q['uid']}"] = zones(q["pid"])
    return {"systeme": sysm, "cpu_pct": round(100 * (sum(d[:8]) - d[3] - d[4]) / max(1, sum(d[:8])), 2), "contextes_s": round((ctx(s1) - ctx(s0)) / (t1 - t0)), "interruptions_s": round((it(s1) - it(s0)) / (t1 - t0)), "coeurs": os.cpu_count(),
            "processus": sorted(l, key=lambda x: -x["Pss"]), "pss_total": sum(x["Pss"] for x in l), "detail": gros, "unites": unites(False), "unites_session": unites(True), "dehors": dehors}
def court(attente, noms, fenetre=30):
    """Mémoire de quelques programmes après l'attente, puis leurs réveils et leur calcul pendant `fenetre` secondes (au repos), avec les fils qui réveillent le plus."""
    time.sleep(float(attente)); r = {}; a, f0, t0 = activite(), fils(), time.monotonic(); time.sleep(fenetre); b, f1, t1 = activite(), fils(), time.monotonic()
    for p in pids():
        n = lire(f"/proc/{p}/comm").strip()
        if n in noms and p in a and p in b and os.stat(f"/proc/{p}").st_uid == UID:
            r[n] = {**memoire(p), "cpu_total": b[p][0] / 100, "reveils": round((b[p][1] - a[p][1]) / (t1 - t0), 2), "cpu_repos": round((b[p][0] - a[p][0]) / (t1 - t0), 2),
                    "fils": sorted(([v[1], round((v[2] - f0[k][2]) / (t1 - t0), 2)] for k, v in f1.items() if k[0] == p and k in f0), key=lambda x: -x[1])[:5]}
    return {**r, "utilise": systeme()["utilise"]}
LANCER = """import json,os,resource,subprocess,sys,time
t=time.monotonic(); c=subprocess.run(sys.argv[1:],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=60).returncode; d=time.monotonic()-t; r=resource.getrusage(resource.RUSAGE_CHILDREN)
print(json.dumps([c,round(d*1000),round((r.ru_utime+r.ru_stime)*1000),r.ru_maxrss]))"""
def scripts():
    r = {}; T = "/usr/libexec/tippos"
    for n, c in {"preparer-session": f"{T}/preparer-session", "dont gtk": f"{T}/gtk", "affichage (dont 1 s d'attente)": f"{T}/affichage", "navigateur": f"{T}/navigateur", "premiere-connexion": f"{T}/premiere-connexion", "tippos-clavier preparer": "/usr/bin/tippos-clavier preparer",
                 "maj-notif": f"{T}/maj-notif", "sauvegarde auto": f"{T}/sauvegarde auto", "python3 vide": "/usr/bin/python3 -c pass", "python3 vide isolé": "/usr/bin/python3 -I -S -c pass"}.items():
        m = []
        for i in range(6):
            if i == 0: sh("sync; echo 3 > /proc/sys/vm/drop_caches; sleep 1")
            try: m.append(json.loads(sh(f"/usr/bin/python3 -c '{LANCER}' {c}", True, 90)))
            except ValueError: m.append(None)
        b = [x for x in m[1:] if x]; med = lambda k: sorted(x[k] for x in b)[len(b) // 2] if b else None
        r[n] = {"code": m[0] and m[0][0], "froid_ms": m[0] and m[0][1], "chaud_ms": med(1), "calcul_ms": med(2), "memoire_Ko": med(3)}
    return r
m = sys.argv[1]
print(json.dumps(etat(*map(int, sys.argv[2:3])) if m == "etat" else court(sys.argv[2], sys.argv[3:]) if m == "court" else scripts(), ensure_ascii=False))

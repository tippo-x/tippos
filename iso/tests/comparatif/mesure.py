#!/usr/bin/env python3
"""Banc comparatif : une distribution, trois démarrages, même machine (4 cœurs, 8 Go, virtio, sans carte graphique, 1920×1080), même relevé.
  mesure.py --nom X --sortie dossier (--iso fichier | --disque fichier --dm plasmalogin|sddm) [--tty] [--tours 3]
Le bureau est « prêt » à la dernière image qui change de plus de 2 % (images toutes les secondes) ; on relève 2 minutes plus tard."""
import argparse, base64, json, os, re, secrets, statistics, sys, time, traceback
import numpy as np
ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, f"{ICI}/../../../essais")
from vm import VM, Echec, attendre
p = argparse.ArgumentParser(); p.add_argument("--nom", required=True); p.add_argument("--sortie", required=True); p.add_argument("--iso"); p.add_argument("--disque"); p.add_argument("--dm", default="sddm"); p.add_argument("--tty", action="store_true"); p.add_argument("--clic"); p.add_argument("--tours", type=int, default=3); p.add_argument("--fin", type=float, default=time.time() + 6000); o = p.parse_args()
os.makedirs(o.sortie, exist_ok=True); ATTENTE = 120; R = []
PASSE = "".join(secrets.choice("bcdefghijklnoprstuvxy") for _ in range(10)); COMPTE = "essai"
AUTO = {"plasmalogin": "/etc/plasmalogin.conf.d/60-comparatif.conf", "sddm": "/etc/sddm.conf.d/60-comparatif.conf"}[o.dm] if o.disque else ""
PREPARER = f"""systemctl disable --now uupd.timer 2>/dev/null; mkdir -p {os.path.dirname(AUTO)} /etc/tippos /var/tmp/cmp; useradd -m -G wheel -c 'Compte essai' {COMPTE}; echo '{COMPTE}:{PASSE}' | chpasswd
install -d -o {COMPTE} -g {COMPTE} /home/{COMPTE}/.local /home/{COMPTE}/.local/state /home/{COMPTE}/.local/state/tippos; install -o {COMPTE} -g {COMPTE} /dev/null /home/{COMPTE}/.local/state/tippos/bienvenue
""" + ("echo fr:oss > /etc/tippos/clavier; ln -sf ../usr/share/zoneinfo/Europe/Paris /etc/localtime; localectl set-locale LANG=fr_FR.UTF-8\n" if o.nom == "tippos" else "") + f"""printf '[Autologin]\\nUser={COMPTE}\\nSession=plasma.desktop\\n' > {AUTO}; restorecon -R {os.path.dirname(AUTO)} /etc/tippos /home/{COMPTE} 2>/dev/null; id {COMPTE}""" if o.disque else ""
TOUCHES = {**{c: c for c in "abcdefghijklmnopqrstuvwxyz0123456789"}, " ": "spc", "/": "slash", "-": "minus", ".": "dot", ";": "semicolon", "'": "apostrophe", ",": "comma", "=": "equal"}
MAJ = {"<": "comma", ">": "dot", "&": "7", "_": "minus", ":": "semicolon"}
def taper(vm, t):
    for c in t: vm.touche(*(("shift", MAJ[c]) if c in MAJ else (TOUCHES[c],)))
def par_tty(vm):
    """Pour un système sans systemd (antiX) : ouvre une console texte, se connecte et branche un shell root sur le port virtuel."""
    vm.touche("ctrl", "alt", "f2"); time.sleep(4); taper(vm, "root"); vm.touche("ret"); time.sleep(2); taper(vm, "root"); vm.touche("ret"); time.sleep(4)
    taper(vm, "setsid sh -c 'exec 0<>/dev/vport0p1 1>&0 2>&0; exec bash' &"); vm.touche("ret"); time.sleep(2); taper(vm, "exit"); vm.touche("ret"); time.sleep(1)
def image(vm): l, a, b = vm.pixels(); return (l, a), np.frombuffer(b, np.uint8).reshape(a, l, 3)[::6, ::6].astype(np.int16)

def tour(n):
    vm = VM(f"/tmp/cmp-{n}", o.sortie); vm.demarrer([(o.disque, "Disque")] if o.disque else [], iso=o.iso, ram="8G")
    t0 = time.monotonic(); since = 0.0; prev = None; sync = None; tty = False; taille = None; clique = False
    try:
        while True:
            ti = time.monotonic(); now = ti - t0
            if vm.eteinte(): raise Echec("QEMU s'est arrêté tout seul")
            taille, img = image(vm)
            if not tty and prev is not None and prev.shape == img.shape and float((np.abs(img - prev).max(2) > 24).mean()) > .02: since = now
            prev = img
            if sync is None and now > 8 and int(now) % 3 == 0:
                u = vm.sh("cut -d' ' -f1 /proc/uptime", 2)
                if u and re.fullmatch(r"[\d.]+", u): sync = (now, float(u)); print(f"  tour {n} : console à {now:.0f} s (uptime {u})", flush=True)
            if sync is None and now < 40 and int(now) % 3 == 1: vm.touche("ret")                    # menu de démarrage : entrée par défaut
            if sync is None and o.tty and not tty and now - since > 45: tty = True; vm.capture(f"tty-{n}-avant"); par_tty(vm); vm.touche("ctrl", "alt", "f7"); time.sleep(2); vm.capture(f"tty-{n}-apres")
            if o.clic and sync is not None and not clique and now - since > 25: clique = True; vm.clic(*map(int, o.clic.split(","))); print("  clic sur", o.clic, flush=True)
            if sync is not None and now - since >= ATTENTE + 3 and (clique or not o.clic): break
            if now > 780: raise Echec(f"pas de bureau stable après {now:.0f} s (console {'oui' if sync else 'non'}, dernier changement à {since:.0f} s)")
            time.sleep(max(.05, 1 - (time.monotonic() - ti)))
        vm.capture(f"bureau-{n}")
        r = json.loads((lambda s: s[s.index("{"):])(vm.sh(f"{{ echo {base64.b64encode(open(f'{ICI}/releve.py', encoding='utf-8').read().encode()).decode()} | base64 -d > /var/tmp/rel.py; python3 /var/tmp/rel.py 60; }}", 150) or ""))
        r.update({"noyau_bureau": round(since - (sync[0] - sync[1]), 1), "console_s": round(sync[0] - sync[1], 1), "ecran": list(taille), "tour": n, "tty": tty}); print(f"  tour {n} : {r['memoire']['utilise'] // 1024} Mo, PSS {r['pss_total'] // 1024} Mo, {r['programmes']} programmes, {r['cpu_pct']} %, noyau→bureau {r['noyau_bureau']} s, écran {taille}", flush=True)
        return r
    finally:
        if o.disque: vm.arreter()
        elif not vm.eteinte(): vm.p.kill(); vm.p.wait()

def preparer():
    vm = VM("/tmp/cmp-prep", o.sortie); vm.demarrer([(o.disque, "Disque")], ram="8G"); attendre(lambda: vm.sh("echo oui", 5) == "oui", 400, "démarrage du système", 3)
    print(vm.sh(PREPARER, 90), flush=True); vm.sh(f"systemctl restart {o.dm}", 60); t = time.time()
    try:
        if o.nom == "tippos": attendre(lambda: vm.sh("cat /var/lib/tippos/applis", 5) in ("1", "2", "3"), 700, "applis de base", 5)
        else:
            time.sleep(90); attendre(lambda: not vm.sh("pgrep -x flatpak; pgrep -f 'flatpak-manager|yafti|ujust'", 8), 800, "premières installations", 10)
    except Echec as e: print("préparation :", e, flush=True)
    time.sleep(20); print(f"préparation finie après {time.time() - t:.0f} s", flush=True); vm.sh("sync", 30); vm.arreter()

code = 0
try:
    if o.disque: preparer()
    for n in range(1, o.tours + 1):
        if time.time() > o.fin: print("temps écoulé"); break
        try: R.append(tour(n))
        except Echec as e: print(f"::error::tour {n} : {e}", flush=True); code = 1
        json.dump(R, open(f"{o.sortie}/tours.json", "w"), ensure_ascii=False, indent=1)
except Exception: traceback.print_exc(); code = 1
def bilan():
    med = statistics.median; mo = lambda k: k / 1024
    def ligne(nom, f):
        v = [f(r) for r in R]; return f"| {nom} | " + " | ".join(str(x) for x in v) + f" | {med(v) if v else '-'} |"
    L = [f"## {o.nom}", "", "| Quoi | " + " | ".join(f"n° {r['tour']}" for r in R) + " | médiane |", "|---" * (len(R) + 2) + "|"]
    L += [ligne("Mémoire utilisée (Mo)", lambda r: round(mo(r["memoire"]["utilise"]))), ligne("Somme des PSS (Mo)", lambda r: round(mo(r["pss_total"]))), ligne("Programmes", lambda r: r["programmes"]), ligne("Services en cours", lambda r: r["services"]),
          ligne("Processeur au repos (%)", lambda r: r["cpu_pct"]), ligne("Réveils/s", lambda r: r["reveils_s"]), ligne("Noyau → bureau prêt (s)", lambda r: r["noyau_bureau"]), ligne("Écran", lambda r: "x".join(map(str, r["ecran"])))]
    if R:
        g = {}
        for r in R:
            for n, k, v in r["tous"]: g.setdefault(n, []).append((k, v))
        top = sorted(g.items(), key=lambda x: -med(v for _, v in x[1]))[:10]
        L += ["", "| Dix plus lourds | Nombre | PSS (Mo) |", "|---|---|---|"] + [f"| {n} | {med(k for k, _ in v)} | {mo(med(x for _, x in v)):.0f} |" for n, v in top]
        L += ["", "Système : " + R[0]["os"].replace("\n", " ") + " ; noyau " + R[0]["noyau"], "Session : " + R[0]["sessions"], "Montages (cible, source, type, taille, utilisé) :", "```", R[0]["montages"], "```", "```", R[0]["analyse"], "```"]
    t = "\n".join(L) + "\n"; open(f"{o.sortie}/bilan-{o.nom}.md", "w").write(t); print(t)
    if (f := os.environ.get("GITHUB_STEP_SUMMARY")): open(f, "a").write(t)
try: bilan()
except Exception: traceback.print_exc(); code = 1
sys.exit(0 if R else 1)

"""Mesure du démarrage, de l'allumage au bureau, dans une machine où TippOS est déjà installé.
  mesurer(vm, disque, compte, tours, sortie)
Chaque variante (essais/variantes/*.sh, lancée en root) part du même disque ; « 0 » ne change rien et sert de témoin.
Les variantes passent chacune leur tour, cache du disque vidé, pour que les humeurs du serveur touchent tout le monde pareil."""
import base64, glob, io, json, os, re, statistics, subprocess, tarfile, time
from vm import attendre, Echec

# Un nom et une heure (secondes depuis le noyau) par ligne
ETAPES = r"""
u=$(id -u COMPTE); U() { runuser -u COMPTE -- env XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus systemctl --user "$@"; }
h() { awk -v n="$1" -v t="$2" 'BEGIN { if (t > 0) printf "%s=%.2f\n", n, t / 1e6 }'; }
h initrd "$(systemctl show -P InitRDTimestampMonotonic)"; h systeme "$(systemctl show -P UserspaceTimestampMonotonic)"
for i in sysinit.target basic.target systemd-user-sessions.service plasmalogin.service; do h "$i" "$(systemctl show -P ActiveEnterTimestampMonotonic "$i")"; done
h session "$(systemctl show -P ActiveEnterTimestampMonotonic user@$u.service)"
for i in plasma-kwin_wayland.service plasma-ksplash.service plasma-plasmashell.service plasma-workspace.target; do h "$i" "$(U show -P ActiveEnterTimestampMonotonic $i)"; done
journalctl -b --no-pager -o short-monotonic | sed -nE "s/^\[ *([0-9.]+)\].*TippOS : bureau prêt, ([0-9]+) ms.*/bureau=\1\nattente=\2/p" | head -2
"""
RELEVE = "systemd-analyze; systemd-analyze critical-chain --no-pager; systemd-analyze blame --no-pager | grep -v '\\.device$' | head -n 45"
def etapes(compte): return ETAPES.replace("COMPTE", compte)
def releve(compte): return RELEVE + "; echo; echo '── session ──'; " + etapes(compte) + f"""
U show-environment >/dev/null; runuser -u {compte} -- env XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus sh -c 'systemd-analyze --user critical-chain --no-pager; systemd-analyze --user blame --no-pager | grep -v "\\.device$" | head -n 30'"""

def mesurer(vm, disque, compte, tours, sortie):
    ici = os.path.join(os.path.dirname(os.path.abspath(__file__)), "variantes"); z = io.BytesIO()
    with tarfile.open(fileobj=z, mode="w:gz") as a: a.add(ici, "variantes")
    colis = base64.b64encode(z.getvalue()).decode(); noms = ["0"] + sorted(os.path.basename(f)[:-3] for f in glob.glob(f"{ici}/[1-9]*.sh"))
    def couche(fond, f):
        if os.path.exists(f): os.remove(f)
        subprocess.run(["qemu-img", "create", "-q", "-f", "qcow2", "-b", fond, "-F", "qcow2" if fond.endswith("qcow2") else "raw", f], check=True); return f
    def ouvrir(f):
        """Allume et attend que le bureau soit prêt ; rend les heures de chaque étape."""
        subprocess.run(["sudo", "sh", "-c", "sync; echo 3 > /proc/sys/vm/drop_caches"], check=True)
        t = time.time(); vm.demarrer([(f, "DisqueVide")]); debut = attendre(lambda: vm.sh("cat /proc/uptime", 3), 120, "shell de contrôle", .5); noyau = time.time() - float(debut.split()[0]) - t
        if vm.sh("i=0; while [ $i -lt 120 ] && ! journalctl -b --no-pager -q -n1 --grep 'TippOS : bureau pr' | grep -q .; do sleep 1; i=$((i+1)); done; [ $i -lt 120 ] && echo oui", 140) != "oui": vm.capture("pas-de-bureau"); raise Echec("le bureau ne s'est pas annoncé")
        r = {k: float(v) for k, v in re.findall(r"^(\S+)=([0-9.]+)$", vm.sh(etapes(compte), 30) or "", re.M)}; r["allumage"] = noyau
        if "bureau" in r: r["total"] = noyau + r["bureau"]
        return r
    def ecrire(f, t): open(f"{sortie}/{f}", "a").write((t or "(pas de réponse)") + "\n")
    # Base commune : connexion automatique, pour mesurer d'un trait
    base = couche(disque, f"{vm.d}/base.qcow2"); vm.demarrer([(base, "DisqueVide")]); attendre(lambda: vm.sh("echo oui", 5), 180, "shell de contrôle")
    vm.sh(f"printf '[Autologin]\\nUser={compte}\\nSession=plasma.desktop\\n' > /etc/plasmalogin.conf.d/60-essai.conf 2>/dev/null || {{ mkdir -p /etc/plasmalogin.conf.d; printf '[Autologin]\\nUser={compte}\\nSession=plasma.desktop\\n' > /etc/plasmalogin.conf.d/60-essai.conf; }}; echo {colis} | base64 -d | tar xz -C /root; echo 1; [ -e /root/variantes/base.sh ] && bash -x /root/variantes/base.sh", 120); time.sleep(20); vm.arreter()
    disques, mesures = {}, {n: [] for n in noms}
    for n in noms:
        disques[n] = couche(base, f"{vm.d}/v-{n}.qcow2")
        try:
            if n != "0":
                vm.demarrer([(disques[n], "DisqueVide")]); attendre(lambda: vm.sh("echo oui", 5), 180, "shell de contrôle"); time.sleep(25); ecrire(f"variante-{n}.txt", vm.sh(f"bash -x /root/variantes/{n}.sh; echo code $?", 600)); vm.arreter()
            ouvrir(disques[n]); time.sleep(40); vm.arreter()      # premier démarrage après un changement : ne compte pas
        except Echec as e: print(f"   variante {n} abandonnée : {e}", flush=True); vm.p.kill(); vm.p.wait(); del mesures[n]
    for t in range(tours):
        for n in list(mesures):
            try:
                r = ouvrir(couche(disques[n], f"{vm.d}/essai.qcow2")); mesures[n].append(r); print(f"   tour {t + 1}, variante {n} : {r}", flush=True)
                if t == 0:
                    time.sleep(15); vm.capture(f"bureau-{n}"); ecrire(f"variante-{n}.txt", vm.sh(releve(compte), 60)); ecrire(f"unites-{n}.json", vm.sh("systemd-analyze plot --json=short", 60))
                    if n == "0" and os.path.exists(f"{ici}/inventaire.sh"): ecrire("inventaire.txt", vm.sh("bash /root/variantes/inventaire.sh", 400))
            except Echec as e: print(f"   tour {t + 1}, variante {n} : {e}", flush=True)
            vm.p.kill(); vm.p.wait()
    json.dump(mesures, open(f"{sortie}/mesures.json", "w"), indent=1)
    cles = ["allumage", "systeme", "sysinit.target", "basic.target", "systemd-user-sessions.service", "plasmalogin.service", "session", "plasma-kwin_wayland.service", "plasma-ksplash.service", "plasma-plasmashell.service", "plasma-workspace.target", "bureau", "attente", "total"]
    l = [f"## Démarrage : médiane de {tours} (écart), en secondes", "", "« allumage » : micrologiciel et GRUB ; le reste compte depuis le noyau ; « attente » en ms ; « total » = allumage + bureau.", "", "| Étape | " + " | ".join(mesures) + " |", "|---" * (len(mesures) + 1) + "|"]
    for c in cles:
        cases = []
        for n in mesures: v = [r[c] for r in mesures[n] if c in r]; cases.append(f"{statistics.median(v):.1f} ({min(v):.1f} à {max(v):.1f})" if v else "-")
        l.append(f"| {c} | " + " | ".join(cases) + " |")
    ecrire("demarrage.md", "\n".join(l)); print("\n".join(l))
    if (r := os.environ.get("GITHUB_STEP_SUMMARY")): open(r, "a").write("\n".join(l) + "\n\n")

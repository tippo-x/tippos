#!/usr/bin/env python3
"""TippOS léger : leger.sh sur une fausse racine, et le clavier à l'écran gardé sur les seuls écrans tactiles."""
import json, os, re, subprocess, tempfile
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."); n = 0
def sur(x, quoi):
    global n; n += 1; assert x, quoi
with tempfile.TemporaryDirectory() as t:
    S, U, B = f"{t}/r/usr/lib/systemd/system", f"{t}/r/usr/lib/systemd/user", f"{t}/bin"
    for d in (S, U, B, f"{t}/r/usr/share/tippos", f"{t}/r/etc/xdg", f"{t}/r/usr/share/plasma/plasmoids/org.kde.kdeconnect"): os.makedirs(d)
    for f in (f"{S}/cardwired.service", f"{S}/ds-inhibit.service", f"{U}/plasma-kaccess.service", f"{U}/kde-baloo.service", f"{U}/tippos-kdeconnect.timer"): open(f, "w").close()
    M = f"{t}/r/usr/share/plasma/plasmoids/org.kde.kdeconnect/metadata.json"; json.dump({"KPlugin": {"Id": "org.kde.kdeconnect"}}, open(M, "w"))
    L = f"{t}/r/usr/share/tippos/apres-bureau"; open(L, "w").write(" tuned.service tuned-ppd.service smartd.service cardwired.service\n")
    K = f"{t}/r/etc/xdg/kwinrc"; open(K, "w").write(open(f"{R}/system_files/etc/xdg/kwinrc", encoding="utf-8").read())
    open(f"{B}/systemctl", "w").write(f'#!/bin/sh\necho "$@" >> {t}/appels\n'); os.chmod(f"{B}/systemctl", 0o755)
    for _ in range(2): subprocess.run(["bash", f"{R}/build_files/leger.sh", f"{t}/r"], check=True, env={**os.environ, "PATH": f"{B}:{os.environ['PATH']}"}, stdout=subprocess.DEVNULL)
    a = open(f"{t}/appels").read()
    sur(open(L).read().split() == ["smartd.service", "cardwired.service"], "liste d'après le bureau"); sur("enable tuned.service tuned-ppd.service" in a, "profils d'énergie"); sur("disable systemd-nsresourced.socket" in a, "nsresourced")
    for mot in ("firewalld", "auditd", "greenboot", "bazzite-hardware-setup"): sur(mot not in a, f"{mot} touché")
    sur(json.load(open(M))["X-Plasma-DBusActivationService"] == "org.kde.kdeconnect", "icône du téléphone"); sur("trusted_devices" in open(f"{U}/tippos-kdeconnect.timer.d/20-tippos-leger.conf").read(), "téléphone associé")
    c = re.search(r"(?m)^DecorWindowClasses=(.*)$", open(K, encoding="utf-8").read())[1].split("\\n"); sur(c.count("ksplashqml") == 1 and "krunner" in c, "verre de l'écran d'attente")
    # clavier à l'écran : fausses entrées du noyau, vrai programme
    s = open(f"{R}/system_files/usr/bin/tippos-clavier", encoding="utf-8").read().replace("/sys/class/input/input*", f"{t}/entrees/input*"); P = f"{t}/clavier.py"; open(P, "w", encoding="utf-8").write(s)
    open(f"{B}/kreadconfig6", "w").write(f"#!/bin/sh\ncat {t}/valeur 2>/dev/null\n"); open(f"{B}/kwriteconfig6", "w").write(f'#!/bin/sh\nfor x; do :; done; echo "ecrit:$x" > {t}/ecrit\n'); [os.chmod(f"{B}/{x}", 0o755) for x in ("kreadconfig6", "kwriteconfig6")]
    def alleger(valeur, entrees):
        subprocess.run(["rm", "-rf", f"{t}/entrees", f"{t}/ecrit"]); open(f"{t}/valeur", "w").write(valeur)
        for i, (p, m) in enumerate(entrees): d = f"{t}/entrees/input{i}/capabilities"; os.makedirs(d); open(f"{d}/../properties", "w").write(p); open(f"{d}/abs", "w").write(m)
        subprocess.run(["python3", "-B", P, "alleger"], check=True, env={**os.environ, "HOME": t, "PATH": f"{B}:{os.environ['PATH']}"}); return open(f"{t}/ecrit").read().strip() if os.path.exists(f"{t}/ecrit") else None
    KDE, FCITX = "/usr/share/applications/org.kde.plasma.keyboard.desktop", "/usr/share/applications/org.fcitx.Fcitx5.desktop"
    tactile, pave, souris = ("2", "273800000000003"), ("5", "2e0800000000003"), ("0", "0")
    sur(alleger("", [souris, pave]) == "ecrit:", "PC sans écran tactile : retiré"); sur(alleger(KDE, [pave]) == "ecrit:", "ancien compte : retiré"); sur(alleger("", [souris, tactile]) == f"ecrit:{KDE}", "écran tactile : gardé")
    sur(alleger(FCITX, [souris]) is None, "japonais : intact"); sur(alleger("", []) == "ecrit:", "aucune entrée")
print(f"leger : {n} vérifications réussies")

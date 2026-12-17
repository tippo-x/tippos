#!/bin/bash
# Temporaire : sort les ressources de la boutique de l'image
cd /captures; exec > sonde2.txt 2>&1
python3 - <<'P'
import gi, struct, os
gi.require_version("Gio", "2.0"); from gi.repository import Gio, GLib
def section(f):
    d = open(f, "rb").read(); o, = struct.unpack_from("<Q", d, 40); s, n, x = struct.unpack_from("<HHH", d, 58)
    S = [struct.unpack_from("<IIQQQQIIQQ", d, o + i*s) for i in range(n)]
    for e in S:
        nom = d[S[x][4] + e[0]:].split(b"\0", 1)[0]
        if b"gresource" in nom: yield nom, d[e[4]:e[4]+e[5]]
for f in ("/usr/bin/bazaar", "/usr/lib64/bazaar/libbazaar-login-page.so", "/usr/lib64/libbge.so.0.10.0", "/usr/lib64/libadwaita-1.so.0"):
    if not os.path.exists(f): print("absent", f); continue
    r = list(section(f)); print(f, [(a, len(b)) for a, b in r])
    for nom, b in r:
        R = Gio.Resource.new_from_data(GLib.Bytes.new(b))
        def marche(p):
            for c in R.enumerate_children(p, 0):
                if c.endswith("/"): marche(p + c)
                else:
                    t = R.lookup_data(p + c, 0).get_data() or b""; print(p + c, len(t))
                    if c.endswith((".ui", ".css", ".yaml", ".xml", ".json", ".wdgt")) or "symbolic" in c and "Bazaar" in p: os.makedirs("res" + p, exist_ok=True); open("res" + p + c, "wb").write(t)
        marche("/")
P
rpm -qi bazaar | head -30; rpm -q --changelog bazaar | head
gsettings list-recursively io.github.kolunmi.Bazaar; cat /usr/share/glib-2.0/schemas/io.github.kolunmi.Bazaar.gschema.xml
for l in fr ja; do python3 - $l <<'P'
import gettext, sys
t = gettext.GNUTranslations(open(f"/usr/share/locale/{sys.argv[1]}/LC_MESSAGES/bazaar.mo", "rb"))
open(f"/captures/{sys.argv[1]}.txt", "w").write("\n".join(f"{k!r} => {v!r}" for k, v in t._catalog.items()))
P
done
cat /etc/profile.d/bash-color-prompt.sh /etc/skel/.bashrc /etc/skel/.bash_profile; find /etc/skel -type f
ls /usr/bin/{cage,labwc,kwin_wayland,spectacle,grim,xdotool,wtype,weston,gdbus,ydotool}
cat /usr/share/config.kcfg/konsole.kcfg

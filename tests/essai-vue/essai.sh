#!/bin/bash
rpm -q bazaar kwin kf6-krunner gtk4 libadwaita plasma-milou qt6-qtbase; rpm -q --provides bazaar | head -3
ls /usr/lib64/qt6/plugins/kwin/effects/plugins/ /usr/lib64/qt6/qml/org/kde/kwin/private/effects /usr/lib64/qt6/qml/org/kde/milou
find / -xdev -name '*kolunmi.Bazaar*' -not -path '/proc/*' 2>/dev/null | head -30
cat > /tmp/l.py <<'P'
import struct,sys,gi
gi.require_version("Gio","2.0")
from gi.repository import Gio,GLib
d=open("/usr/bin/bazaar","rb").read(); deb,=struct.unpack_from("<Q",d,40); pas,nb,n=struct.unpack_from("<HHH",d,58)
S=[struct.unpack_from("<IIQQQQIIQQ",d,deb+i*pas) for i in range(nb)]
for e in S:
    if d[S[n][4]+e[0]:].split(b"\0",1)[0]==b".gresource.bz":
        r=Gio.Resource.new_from_data(GLib.Bytes.new(d[e[4]:e[4]+e[5]])); t=r.lookup_data("/io/github/kolunmi/Bazaar/bz-window.ui",0).get_data().decode()
        i=t.find("loading"); print(t[i-200:i+2200]); print(r.enumerate_children("/io/github/kolunmi/Bazaar",0)[:400])
sys.path.insert(0,"/src/build_files")
from textes_mo import catalogue
c=catalogue("/usr/share/locale/fr/LC_MESSAGES/bazaar.mo")
for k,v in c.items():
    if isinstance(k,tuple) or any(m in str(k) for m in ("Bazaar","etup","efresh","cache","Loading")): print(repr(k)[:90],"=>",repr(v)[:90])
P
python3 /tmp/l.py; ls -la /etc/skel/.cache 2>/dev/null; cat /usr/lib/systemd/user/io.github.kolunmi.Bazaar.service; cat /usr/share/icons/TippOS/index.theme | head -12
find / -xdev \( -iname '*bazaar*' \) -path '*autostart*' 2>/dev/null

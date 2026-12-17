set -u
S=/sortie; mkdir -p $S; export HOME=/tmp/h QT_QPA_PLATFORM=offscreen LANG=C.UTF-8; mkdir -p $HOME
dnf5 -y --setopt=install_weak_deps=False install gcc-c++ cmake ninja-build qt6-qtbase-devel kf6-kiconthemes-devel binutils > /tmp/dnf.txt 2>&1 || tail -20 /tmp/dnf.txt
cmake -S /src/.github/essai-icones -B /tmp/p -G Ninja > /tmp/c.txt 2>&1 && cmake --build /tmp/p 2>&1 | tail -20 || tail -20 /tmp/c.txt
python3 /src/.github/essai-icones/inventaire.py $S
for t in Colloid Colloid-Dark Colloid-Light breeze; do (cd /usr/share/icons/$t && find . -name '*.svg' -printf '%P\t%l\n' | sort > $S/liste-$t.txt); done
cp /usr/share/icons/Colloid/index.theme $S/colloid-index.theme
P=/tmp/p/planche
planches() { for j in applis fichiers; do $P TippOS sombre $S/$j.json $S/$1-sombre-$j 48,22 12; $P TippOS-Clair clair $S/$j.json $S/$1-clair-$j 48,22 12; done
  for j in actions preferences; do $P TippOS sombre $S/$j.json $S/$1-sombre-$j 32,16 15; $P TippOS-Clair clair $S/$j.json $S/$1-clair-$j 32,16 15; done; }
[ "${AVANT:-}" = 1 ] && planches avant
for t in TippOS TippOS-Clair; do rm -rf /usr/share/icons/$t; cp -r /src/system_files/usr/share/icons/$t /usr/share/icons/; done
git clone -q https://github.com/vinceliuice/Colloid-icon-theme.git /tmp/col && (cd /tmp/col && git checkout -q ceac6608) && python3 /src/build_files/icones-lumiere.py /tmp/col/src && cp -a /tmp/col/src/apps/scalable/. /usr/share/icons/Colloid/apps/scalable/
rm -rf $HOME/.cache; planches apres
[ -f /src/.github/essai-icones/tailles.json ] && for c in "TippOS sombre" "TippOS-Clair clair"; do $P $c /src/.github/essai-icones/tailles.json $S/tailles-${c#* } 64,48,32,24,22,16 8; done
ECH=1.5 $P TippOS sombre /src/.github/essai-icones/tailles.json $S/ech15 64,48,32,24,22,16 8
ECH=2 $P TippOS sombre /src/.github/essai-icones/tailles.json $S/ech2 64,48,32,24,22,16 8
python3 - <<'PY' || echo "pas de GTK3"
import gi; gi.require_version("Gtk", "3.0"); from gi.repository import Gtk, Gdk, GdkPixbuf
t = Gtk.IconTheme.new(); t.set_custom_theme("TippOS"); c = Gdk.RGBA(.95, .95, .97, 1)
N = "edit-copy edit-paste edit-delete go-previous go-next window-close open-menu view-refresh edit-find folder user-home emblem-system audio-volume-low battery-060 battery-010-charging network-wireless-60 utilities-terminal system-shutdown starred dialog-warning".split()
p = GdkPixbuf.Pixbuf.new(GdkPixbuf.Colorspace.RGB, True, 8, len(N) * 40, 80); p.fill(0x1d1d33ff)
for i, n in enumerate(N):
    for y, z in ((0, 32), (44, 16)):
        x, _ = t.lookup_icon(n + "-symbolic", z, 0).load_symbolic(c); x.composite(p, i * 40, y, x.get_width(), x.get_height(), i * 40, y, 1, 1, 2, 255)
p.savev("/sortie/gtk3.png", "png", [], [])
PY
ls $S | wc -l

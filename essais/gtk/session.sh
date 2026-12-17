#!/bin/bash
N=$1; cd ~
export LANG=fr_FR.UTF-8 LC_ALL=fr_FR.UTF-8 LANGUAGE=fr XDG_RUNTIME_DIR=/run/user/essai LIBGL_ALWAYS_SOFTWARE=1 XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_SESSION_TYPE=wayland QT_QPA_PLATFORMTHEME=kde XDG_MENU_PREFIX=plasma- XDG_CONFIG_DIRS=/etc/xdg XDG_DATA_DIRS=/var/lib/flatpak/exports/share:/usr/local/share:/usr/share XDG_SESSION_DESKTOP=KDE
set -a; for f in /usr/lib/environment.d/6?-tippos-*.conf; do . $f; done; set +a
rm -rf ~/.config.avant; [ -d ~/.config ] && mv ~/.config ~/.config.avant; mkdir -p ~/.config
[ $N = apres ] && /usr/libexec/tippos/gtk
kwriteconfig6 --file kwinrc --group Plugins --key sondeEnabled true; kbuildsycoca6 > /dev/null 2>&1
QT_LOGGING_RULES="kwin_scripting*=true;js*=true" QT_FORCE_STDERR_LOGGING=1 kwin_wayland --virtual --no-lockscreen --xwayland --width 1920 --height 1080 --socket essai > /captures/kwin-$N.log 2>&1 &
sleep 8; export WAYLAND_DISPLAY=essai QT_QPA_PLATFORM=wayland DISPLAY=:0
export GSK_RENDERER=cairo QT_QUICK_BACKEND=software
dbus-update-activation-environment --all 2>/dev/null
$(ls /usr/libexec/kf6/kconf_update /usr/lib64/libexec/kf6/kconf_update 2>/dev/null | head -1) > /dev/null 2>&1; kded6 > /captures/kded-$N.log 2>&1 & sleep 5
cat > /tmp/fond.py <<Q
import gi; gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GdkPixbuf
w = Gtk.Window(title="fond", decorated=False); w.add(Gtk.Image.new_from_pixbuf(GdkPixbuf.Pixbuf.new_from_file_at_scale("$(ls /usr/share/wallpapers/TippOS/contents/images_dark/* | head -1)", 1920, 1080, False))); w.show_all(); Gtk.main()
Q
python3 /tmp/fond.py > /captures/fond-$N.txt 2>&1 & sleep 3
photo() { spectacle -b -n -f -o "/captures/$N-$1.png" > /tmp/spectacle.log 2>&1; sleep 1; }
mode() { plasma-apply-lookandfeel -a org.tippos.$1 > /captures/lnf-$N-$1.log 2>&1; sleep 4; [ $N = apres ] && /usr/libexec/tippos/gtk; sleep 3; etat $1; }   # ici tippos-gtk.path est remplacé par un appel direct (pas de systemd dans le conteneur)
etat() { echo "--- $N $1"; for k in gtk-theme font-name cursor-theme icon-theme color-scheme font-hinting; do echo -n "$k=$(gsettings get org.gnome.desktop.interface $k) "; done; gsettings get org.gnome.desktop.wm.preferences button-layout
  gdbus call --session --dest org.freedesktop.portal.Desktop --object-path /org/freedesktop/portal/desktop --method org.freedesktop.portal.Settings.ReadAll "['org.freedesktop.appearance','org.gnome.desktop.interface']" | tr ',' '\n' | grep -E 'accent|color-scheme|gtk-theme|hinting|font-name' | tr '\n' ' '; echo; }
etat depart; tail -n 30 ~/.config/gtk-3.0/settings.ini ~/.config/gtk-4.0/gtk.css ~/.config/gtk-3.0/gtk.css > /captures/config-$N.txt 2>&1; ls ~/.config/gtk-3.0 >> /captures/config-$N.txt
L() { "$@" > /captures/log-$N-$(basename "$1")$RANDOM.txt 2>&1 & }
L adwaita-1-demo; L python3 /depot/essais/gtk/gtk3.py; sleep 9; photo 1-sombre
mode light; photo 1-clair; mode dark; photo 1-retour
python3 /depot/essais/gtk/gtk3.py ouvrir > /dev/null 2>&1 & sleep 7; photo 2-gtk3-fichiers; pkill -f 'gtk3.py ouvrir'
zenity --file-selection --title "Ouvrir un fichier" > /captures/log-$N-zenity.txt 2>&1 & sleep 7; photo 2-fichiers; pkill zenity
gnome-disks > /captures/log-$N-disks.txt 2>&1 & sleep 7; photo 3-disques
pkill gnome-disks; pkill adwaita-1-demo; pkill -f gtk3.py; sleep 1
if [ $N = apres ]; then
  L flatpak run org.gnome.Calculator; L flatpak run com.github.xournalpp.xournalpp; sleep 14; photo 4-flatpak-sombre
  flatpak run --command=sh com.github.xournalpp.xournalpp -c 'echo $XDG_CONFIG_HOME; ls -la $XDG_CONFIG_HOME/gtk-3.0/ ; ls /usr/share/runtime/share/themes; fc-match "Google Sans Flex"; fc-match "Google Sans Flex:weight=200" family weight embolden hintstyle' > /captures/flatpak-dedans.txt 2>&1
  mode light; photo 4-flatpak-clair; mode dark; photo 4-flatpak-retour
  flatpak kill org.gnome.Calculator; flatpak kill com.github.xournalpp.xournalpp
  L flatpak run com.google.Chrome --no-first-run --ozone-platform=wayland; sleep 16; photo 5-chrome-sombre; mode light; photo 5-chrome-clair; flatpak kill com.google.Chrome
  L flatpak run org.gnome.Calculator; L adwaita-1-demo; L python3 /depot/essais/gtk/gtk3.py; sleep 10; photo 6-ouvertes-en-clair; tail -5 ~/.config/gtk-3.0/settings.ini
fi
grep -h SONDE /captures/kwin-$N.log | cut -c1-220 | head -14
pkill kwin_wayland; pkill kded6; pkill -f flatpak; pkill -f qml; sleep 2; true

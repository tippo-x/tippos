#!/bin/bash
# TEMPORAIRE
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 DESKTOP_SESSION=plasma XDG_CONFIG_DIRS=/etc/xdg XDG_DATA_DIRS=/usr/local/share:/usr/share
export KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 LIBGL_ALWAYS_SOFTWARE=1 QT_FORCE_STDERR_LOGGING=1 QT_NO_SYNTHESIZED_BOLD=1
mkdir -p ~/.config ~/Documents ~/Images ~/Musique ~/Projets; C=/captures; M=$MODE
if [ "$MODE" = clair ]; then
  kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage org.tippos.light; kwriteconfig6 --file kdeglobals --group Icons --key Theme TippOS-Clair; kwriteconfig6 --file plasmarc --group Theme --key name tippos-clair
fi
kwin_wayland --virtual --width 1920 --height 1080 --output-count $NB --no-lockscreen --socket wayland-9 & sleep 5
export WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland
[ "$MODE" = clair ] && plasma-apply-colorscheme TippOSLight
dbus-update-activation-environment --all >/dev/null 2>&1; kbuildsycoca6 >/dev/null 2>&1; kded6 & plasmashell & sleep 18
photo() { timeout 25 spectacle -b -n -f -o "$C/$M-$1.png" >/dev/null 2>&1; [ -s "$C/$M-$1.png" ] && echo "== $M-$1" || echo "!! pas de capture $M-$1"; pidof kwin_wayland >/dev/null || echo "!! KWin arrêté à $1"; }
t() { souris touches "$@"; }; vue() { t 125+ 17+ 17- 125-; sleep ${1:-3}; }
konsole --workdir ~/Projets >/dev/null 2>&1 & sleep 3; dolphin ~ >/dev/null 2>&1 & systemsettings >/dev/null 2>&1 & tippos-jeux >/dev/null 2>&1 & sleep 8
[ $M = panne ] || { env $(grep -o 'G_RESOURCE_OVERLAYS=[^ ]*' /usr/share/applications/io.github.kolunmi.Bazaar.desktop | head -1) GDK_BACKEND=wayland GSK_RENDERER=cairo bazaar > $C/$M-bazaar.log 2>&1 & sleep 9; photo boutique; }
souris 960 700; vue 4; photo vue
[ $M = panne ] && { t 1+ 1-; sleep 1; exit 0; }
souris 1000 400; sleep 1; photo survol
t 106+ 106- 106+ 106-; sleep 1; photo clavier
souris 1010 65 clic; sleep 2; photo bureau2
qdbus-qt6 org.kde.KWin /VirtualDesktopManager org.freedesktop.DBus.Properties.Get org.kde.KWin.VirtualDesktopManager count
souris glisser 480 420 1020 70 400 & sleep 2.2; photo glisse; wait $!; sleep 1.5; photo apres-glisse
t 48+ 48- 24+ 24- 22+ 22-; sleep 3; photo recherche; t 1+ 1-; sleep 1; t 1+ 1-; sleep 2; photo ferme
t 125+ 34+ 34- 125-; sleep 3; photo grille; t 1+ 1-; sleep 2
t 56+ 300 15+ 15- 5000 56- & sleep 3; photo alttab; wait $!; sleep 1; photo fin

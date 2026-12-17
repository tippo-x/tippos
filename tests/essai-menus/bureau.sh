#!/bin/bash
# TEMPORAIRE : une session Plasma sans écran, puis les captures des menus.
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 DESKTOP_SESSION=plasma XDG_CONFIG_DIRS=/etc/xdg XDG_DATA_DIRS=/usr/local/share:/usr/share
export KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 LIBGL_ALWAYS_SOFTWARE=1 QT_FORCE_STDERR_LOGGING=1 QT_NO_SYNTHESIZED_BOLD=1
mkdir -p ~/.config; C=/captures; E=$ECHELLE
if [ "$MODE" = clair ]; then
  kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage org.tippos.light; kwriteconfig6 --file kdeglobals --group Icons --key Theme TippOS-Clair; kwriteconfig6 --file plasmarc --group Theme --key name tippos-clair
fi
L=$(python3 -c "print(int(1920*$E))"); H=$(python3 -c "print(int(1080*$E))")
kwin_wayland --virtual --width "$L" --height "$H" --scale "$E" --no-lockscreen --socket wayland-9 & sleep 5
export WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland
[ "$MODE" = clair ] && plasma-apply-colorscheme TippOSLight
dbus-update-activation-environment WAYLAND_DISPLAY QT_QPA_PLATFORM XDG_CURRENT_DESKTOP HOME LANG LC_ALL LANGUAGE
(pipewire & sleep 1; wireplumber & pipewire-pulse & sleep 1; pactl load-module module-null-sink sink_name=essai) >/dev/null 2>&1
kbuildsycoca6 >/dev/null 2>&1; kded6 & /usr/libexec/org_kde_powerdevil >/dev/null 2>&1 &
plasmashell & sleep 22
photo() { timeout 25 spectacle -b -n -f -o "$C/$NOM-$1.png" >/dev/null 2>&1; [ -s "$C/$NOM-$1.png" ] || echo "!! pas de capture $1"; }
ferme() { souris 300 800 clic; sleep 1; }
photo bureau
souris 26 17 clic; sleep 2; souris 150 116; sleep 1; photo menuT; ferme
souris 900 400 droit; sleep 2; souris 960 491; sleep .1; photo bureau-droit; sleep 1.5; photo bureau-sous-menu; ferme
[ "$E" = 1 ] || exit 0
souris 824 1040 droit; sleep 2; souris 900 900; sleep 1; photo dock-T; ferme
souris 892 1040 droit; sleep 2; photo dock-appli; ferme
souris 892 1040; sleep 3; photo bulle-dock; souris 900 420; sleep 1
dolphin /usr/share & sleep 7; photo dolphin
souris 892 1040 droit; sleep 2; souris 930 900; sleep 1; photo dock-fenetre; ferme
souris 1096 1040; sleep 3; photo bulle-dock2; souris 900 420; sleep 1
for x in 1600 1640 1674; do souris $x 17; sleep 2; photo bulle-barre-$x; souris 900 420; sleep 1; done
souris 900 17 droit; sleep 2; photo barre-droit; ferme
souris 960 560 droit; sleep 2; photo dolphin-droit; ferme

#!/bin/bash
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 DESKTOP_SESSION=plasma XDG_CONFIG_DIRS=/etc/xdg XDG_DATA_DIRS=/usr/local/share:/usr/share
export KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 LIBGL_ALWAYS_SOFTWARE=1 QT_FORCE_STDERR_LOGGING=1 QT_NO_SYNTHESIZED_BOLD=1
mkdir -p ~/.config; kwriteconfig6 --file kwalletrc --group Wallet --key Enabled false; C=/captures; M=$MODE
if [ "$M" = clair ]; then
  kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage org.tippos.light; kwriteconfig6 --file kdeglobals --group Icons --key Theme TippOS-Clair; kwriteconfig6 --file plasmarc --group Theme --key name tippos-clair
fi
kwin_wayland --virtual --width 1920 --height 1080 --scale "$ECHELLE" --no-lockscreen --socket wayland-9 2>/dev/null & sleep 5
export WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland
[ "$M" = clair ] && plasma-apply-colorscheme TippOSLight
dbus-update-activation-environment WAYLAND_DISPLAY QT_QPA_PLATFORM XDG_CURRENT_DESKTOP HOME LANG LC_ALL
kbuildsycoca6 >/dev/null 2>&1; kded6 >/dev/null 2>&1 & plasmashell >/dev/null 2>&1 & sleep 18
photo() { timeout 25 spectacle -b -n ${2:--a} -o "$C/$M-$1.png" >/dev/null 2>&1; [ -s "$C/$M-$1.png" ] || echo "!! pas de capture $1"; }
page() { systemsettings $1 & sleep ${2:-4}; }
systemsettings & sleep 9; photo accueil; photo accueil-ecran -f
L=$(python3 -c "print(int(1920/$ECHELLE))"); H=$(python3 -c "print(int(1080/$ECHELLE))"); X0=$(( (L-1000)/2 )); Y0=$(( (H-700)/2 ))
if [ $M = sombre ]; then
  souris 1393 544 clic; sleep 1.5; photo clic -f; grep -i singleclick ~/.config/kdeglobals; souris 1393 544 clic; sleep 1
  souris 1300 608 clic; sleep 1.5; photo menu-vitesse -f; souris 600 950 clic; sleep 1
  souris 838 367; sleep .5; souris 838 367 droit; sleep 2.5; photo choix-theme -f; souris 1100 660 clic; sleep 1
  souris 580 600 bas; souris 580 600 bas; sleep .5; souris 530 842 clic; sleep 1.5; photo options -f; souris 1100 660 clic; sleep 1
  souris 1100 719 clic; sleep 5; photo fond -f
  page kcm_landingpage 3; souris 838 367 clic; sleep 7; photo theme-clair -f; grep -i lookandfeel ~/.config/kdeglobals
else
  page kcm_notifications 4; photo notifs; page kcm_wallpaper 5; photo fond
fi

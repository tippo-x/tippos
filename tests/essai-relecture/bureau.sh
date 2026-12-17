#!/bin/bash
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 DESKTOP_SESSION=plasma XDG_CONFIG_DIRS=/etc/xdg XDG_DATA_DIRS=/usr/local/share:/usr/share
export KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 LIBGL_ALWAYS_SOFTWARE=1 QT_FORCE_STDERR_LOGGING=1
mkdir -p ~/.config; C=/captures; M=$ETAPE
/usr/libexec/tippos/preparer-session; echo "préparer-session : $?"
ecran() { # nombre d'écrans, échelle ; écrans de 1920 x 1080 réels
  kwin_wayland --virtual --output-count $1 --width $((192000/$2)) --height $((108000/$2)) --scale $(awk "BEGIN{print $2/100}") --no-lockscreen --socket wayland-$3 >/tmp/kwin.log 2>&1 & K=$!; sleep 5
  export WAYLAND_DISPLAY=wayland-$3 QT_QPA_PLATFORM=wayland; dbus-update-activation-environment WAYLAND_DISPLAY QT_QPA_PLATFORM XDG_CURRENT_DESKTOP HOME LANG LC_ALL; }
photo() { timeout 25 spectacle -b -n -f -o "$C/$M-$1.png" >/dev/null 2>&1; [ -s "$C/$M-$1.png" ] || echo "!! pas de capture $1"; }
js() { gdbus call --session -d org.kde.plasmashell -o /PlasmaShell -m org.kde.PlasmaShell.evaluateScript "$1"; }
# Fenêtres du bureau vues par KWin : la place exacte des panneaux
places() { cat > /tmp/p.js <<'J'
workspace.windowList().forEach(w => console.warn("PLACE", w.resourceClass, w.layer, w.popupWindow, Math.round(w.frameGeometry.x), Math.round(w.frameGeometry.y), Math.round(w.frameGeometry.width), Math.round(w.frameGeometry.height)));
J
  N=$(gdbus call --session -d org.kde.KWin -o /Scripting -m org.kde.kwin.Scripting.loadScript /tmp/p.js p$RANDOM | tr -dc 0-9); : > /tmp/m; gdbus call --session -d org.kde.KWin -o /Scripting/Script$N -m org.kde.kwin.Script.run >/dev/null; sleep 1; echo "-- $1"; grep PLACE /tmp/kwin.log | sed 's/.*PLACE/PLACE/' | tail -n ${2:-8}; }
kbuildsycoca6 >/dev/null 2>&1; kded6 >/dev/null 2>&1 &
ecran 2 100 9
plasmashell >/tmp/shell.log 2>&1 & sleep 25
photo bureau; places bureau 6
if [ "$M" = un-15 ]; then :
else
  souris 1860 16 clic; sleep 2; photo horloge; places horloge 6; W=$(grep -c . /tmp/shell.log); souris 900 500 clic; sleep 1; souris 1799 16 clic; sleep 2; photo centre; places centre 6; souris 900 500 clic; sleep 1
  js 'panels().forEach(p => { p.screen = 1; })'; sleep 6; photo bureau-2e
  souris 3780 16 clic; sleep 2; photo horloge-2e; places horloge-2e 6; souris 900 500 clic; sleep 1; souris 3719 16 clic; sleep 2; photo centre-2e; places centre-2e 6; souris 900 500 clic; sleep 1
  js 'panels().forEach(p => { p.screen = 0; })'; sleep 4
fi
if [[ "$M" = neuf* ]]; then       # grand texte, échelle 150 %
  kquitapp6 plasmashell; sleep 3; kill $K; sleep 2; pkill -u essai kwin_wayland; sleep 1
  for k in font menuFont toolBarFont; do kwriteconfig6 --file kdeglobals --group General --key $k "Google Sans Flex,15,-1,5,500,0,0,0,0,0,0,0,0,0,0,1"; done
  ecran 1 100 8; plasmashell >>/tmp/shell.log 2>&1 & sleep 25
  souris 1840 16 clic; sleep 2; photo grand-horloge; places grand-horloge 5; souris 900 500 clic; sleep 1; souris 1740 16 clic; sleep 2; photo grand-centre; souris 900 500 clic; sleep 1
  kscreen-doctor output.1.scale.1.5 2>&1 | tail -2; sleep 6; souris 1200 16 clic; sleep 2; photo grand150-horloge; places grand150-horloge 5; souris 300 400 clic; sleep 1
  for k in font menuFont toolBarFont; do kwriteconfig6 --file kdeglobals --group General --key $k "Google Sans Flex,10,-1,5,500,0,0,0,0,0,0,0,0,0,0,1"; done
  kquitapp6 plasmashell; sleep 3; plasmashell >>/tmp/shell.log 2>&1 & sleep 20; souris 1200 16 clic; sleep 2; photo 150-horloge; places 150-horloge 5
fi
echo "## journal Plasma"; grep -iE "tippos|error|cannot|undefined|TypeError" /tmp/shell.log | sort | uniq -c | sort -rn | head -40

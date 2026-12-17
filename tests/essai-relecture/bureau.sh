#!/bin/bash
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 DESKTOP_SESSION=plasma XDG_CONFIG_DIRS=/etc/xdg XDG_DATA_DIRS=/usr/local/share:/usr/share
export KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 LIBGL_ALWAYS_SOFTWARE=1 QT_FORCE_STDERR_LOGGING=1
mkdir -p ~/.config; C=/captures; M=$ETAPE
/usr/libexec/tippos/preparer-session; echo "préparer-session : $?"
ecran() { # nombre d'écrans, échelle
  kwin_wayland --virtual --output-count $1 --width $((1920*$2/100)) --height $((1080*$2/100)) --scale $(awk "BEGIN{print $2/100}") --no-lockscreen --socket wayland-$3 >/tmp/kwin.log 2>&1 & K=$!; sleep 5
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
js 'print(panels().map(p => p.id + ":" + p.location + ":" + p.screen + ":" + p.height + ":[" + p.widgets().map(w => w.type + "#" + w.id) + "]").join("\n"))'
if [ "$M" = un-15 ]; then :
else
  souris 1850 16 clic; sleep 2; photo horloge; places horloge 6; souris 900 500 clic; sleep 1
  js 'panels().forEach(p => { p.screen = 1; })'; sleep 6; photo bureau-2e
  souris 3770 16 clic; sleep 2; photo horloge-2e; places horloge-2e 6; souris 900 500 clic; sleep 1
  js 'panels().forEach(p => { p.screen = 0; })'; sleep 4
fi
# Ce que fait Plasma du fichier si on le change pendant qu'il tourne (retour à la version d'avant)
if [ "$M" = deux-16 ]; then
  sed -i 's/^plugin=org.tippos.horloge$/plugin=org.kde.plasma.digitalclock/' ~/.config/plasma-org.kde.plasma.desktop-appletsrc
  souris 1850 16 clic; sleep 2; souris 900 500 clic; sleep 1; js 'panels()[0].hiding = "none"'; sleep 2; kquitapp6 plasmashell; sleep 4
  echo "après la fermeture de Plasma :"; grep -n "plugin=org.*\(clock\|horloge\)" ~/.config/plasma-org.kde.plasma.desktop-appletsrc
  sed -i 's/^plugin=org.kde.plasma.digitalclock$/plugin=org.tippos.horloge/' ~/.config/plasma-org.kde.plasma.desktop-appletsrc
fi
if [[ "$M" = neuf* ]]; then       # grand texte, échelle 150 %
  kquitapp6 plasmashell; sleep 3; kill $K; sleep 2; pkill -u essai kwin_wayland; sleep 1
  for k in font menuFont toolBarFont; do kwriteconfig6 --file kdeglobals --group General --key $k "Google Sans Flex,15,-1,5,500,0,0,0,0,0,0,0,0,0,0,1"; done
  ecran 1 150 8; plasmashell >>/tmp/shell.log 2>&1 & sleep 25; photo grand; places grand 5
  souris 1830 16 clic; sleep 2; photo grand-horloge; places grand-horloge 5; souris 900 500 clic; sleep 1
fi
echo "## journal Plasma"; grep -iE "tippos|error|cannot|undefined|TypeError" /tmp/shell.log | sort | uniq -c | sort -rn | head -40

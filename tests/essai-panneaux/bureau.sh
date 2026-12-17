#!/bin/bash
# TEMPORAIRE : une session Plasma sans écran, puis les captures.
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 DESKTOP_SESSION=plasma XDG_CONFIG_DIRS=/etc/xdg XDG_DATA_DIRS=/usr/local/share:/usr/share
export KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 LIBGL_ALWAYS_SOFTWARE=1 QT_FORCE_STDERR_LOGGING=1 QT_NO_SYNTHESIZED_BOLD=1
mkdir -p ~/.config ~/Documents ~/Téléchargements; C=/captures; M=$NOM
if [ "$MODE" = clair ]; then
  kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage org.tippos.light; kwriteconfig6 --file kdeglobals --group Icons --key Theme TippOS-Clair; kwriteconfig6 --file plasmarc --group Theme --key name tippos-clair
fi
L=$(python3 -c "print(int(1920*$ECHELLE), int(1080*$ECHELLE))"); kwin_wayland --virtual --width ${L% *} --height ${L#* } --scale "$ECHELLE" --no-lockscreen --socket wayland-9 & sleep 5
export WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland
[ "$MODE" = clair ] && plasma-apply-colorscheme TippOSLight
dbus-update-activation-environment --all >/dev/null 2>&1
(pipewire & sleep 1; wireplumber & pipewire-pulse & sleep 2
 for s in "haut|Haut-parleurs" "casque|Casque_USB"; do pactl load-module module-null-sink sink_name=${s%|*} sink_properties="device.description=${s#*|} node.virtual=false device.class=sound"; done
 pactl load-module module-null-sink media.class=Audio/Source/Virtual sink_name=micro sink_properties="device.description=Microphone_interne node.virtual=false device.class=sound"
 pactl set-sink-volume haut 64%; pactl set-sink-volume casque 40%) >/dev/null 2>&1
kbuildsycoca6 >/dev/null 2>&1; kded6 & /usr/libexec/org_kde_powerdevil >/dev/null 2>&1 &
plasmashell & sleep 22
photo() { timeout 25 spectacle -b -n -f ${2:-} -o "$C/$M-$1.png" >/dev/null 2>&1; [ -s "$C/$M-$1.png" ] || echo "!! pas de capture $1"; }
presse() { gdbus call --session -d org.kde.klipper -o /klipper -m org.kde.klipper.klipper.setClipboardContents "$1" >/dev/null; sleep .4; }
presse "sudo rpm-ostree status"; presse "明日の打ち合わせは午後六時十五分からです。"; presse "Rendez-vous jeudi à 14 h devant la gare, quai numéro 3. Pense à prendre les billets et le chargeur."; presse "https://tippo-x.github.io/tippos"
souris 900 500; photo bureau; souris 900 400 droit; sleep 2; photo preuve-clic; souris 300 800 clic; sleep 1
XZ=${ZONE:-"1607 1640 1674 1705"}; GRILLE="1705,1529,138 1705,1613,138 1705,1697,138 1705,1781,138 1705,1529,236"
(pacat --client-name="Lecteur de musique" /dev/zero >/dev/null 2>&1 &)
for x in $XZ; do souris $x 16 clic; sleep 2.5; souris $x 300; sleep .7; photo zone-$x; souris 600 600 clic; sleep 1; done
souris 1640 16 clic; sleep 2.5; souris 1640 330; sleep .8; photo reseau-survol -p; souris 1799 258 clic; sleep 2.5; photo reseau-ouvert; souris 600 600 clic; sleep 1
souris 1674 16 clic; sleep 2; souris 1735 112 clic; sleep 1.5; photo son-applis; souris 1580 112 clic; sleep 1; souris 600 600 clic; sleep 1
for p in $GRILLE; do IFS=, read -r x c l <<< "$p"; souris $x 16 clic; sleep 1.5; souris $c $l clic; sleep 2.5; photo grille-$c-$l; souris 600 600 clic; sleep 1; done
souris touches 125+ 47+ 47- 125-; sleep 3; photo win-v; souris touches 1+ 1-; sleep 1
dolphin ~/Documents >/dev/null 2>&1 & sleep 3; dolphin ~/Téléchargements --new-window >/dev/null 2>&1 & systemsettings >/dev/null 2>&1 & tippos-versions >/dev/null 2>&1 & sleep 12
souris touches 56+ 300 15+ 15- 3500 56- & sleep 2.5; photo alttab; wait $!; sleep 1
for x in ${DOCK:-"858"}; do souris $x 1030; sleep 3; photo apercu-$x; souris 900 500; sleep 1.5; done
gdbus call --session -d org.kde.kglobalaccel -o /component/kwin -m org.kde.kglobalaccel.Component.invokeShortcut "Overview" >/dev/null; sleep 3; photo vue

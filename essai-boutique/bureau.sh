#!/bin/bash
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 DESKTOP_SESSION=plasma XDG_CONFIG_DIRS=/etc/xdg XDG_DATA_DIRS=/usr/local/share:/usr/share:/var/lib/flatpak/exports/share
export SHELL=/bin/bash KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 LIBGL_ALWAYS_SOFTWARE=1 QT_FORCE_STDERR_LOGGING=1
mkdir -p ~/.config ~/Projets/lune/src ~/Projets/lune/images; cd ~/Projets/lune; git init -qb main . 2>/dev/null; touch LISEZMOI.md package.json src/accueil.ts images/croissant.svg; cd
kwriteconfig6 --file kwalletrc --group Wallet --key Enabled false
cat > ~/.bashrc <<'B'
. /etc/bashrc
cd ~/Projets/lune; d() { true; printf '%s%s\n' "${PS1@P}" "$1"; }
d ls; ls --color=always; d 'git status --short'; printf '\e[33m M\e[0m src/accueil.ts\n\e[32m??\e[0m images/croissant.svg\n'; d 'npm test'; printf '\e[32m✓\e[0m 24 essais réussis \e[90m(1,2 s)\e[0m\n'; d 'echo こんにちは'; echo こんにちは; d 'cat absent'; LANG=fr_FR.UTF-8 cat absent; false; printf '%s%s\n' "${PS1@P}" 'printf couleurs'
for c in 1 2 3 4 5 6 7; do printf "\e[3${c}m couleur $c \e[9${c}m vive $c \e[0m"; done; echo
B
if [ "$CLAIR" = oui ]; then kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage org.tippos.light; kwriteconfig6 --file plasmarc --group Theme --key name tippos-clair; kwriteconfig6 --file kdeglobals --group Icons --key Theme TippOS-Clair; fi
kwin_wayland --virtual --width 1920 --height 1080 --scale "$ECHELLE" --no-lockscreen --socket wayland-9 & sleep 5
export WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland
[ "$CLAIR" = oui ] && plasma-apply-colorscheme TippOSLight
dbus-update-activation-environment WAYLAND_DISPLAY QT_QPA_PLATFORM XDG_CURRENT_DESKTOP HOME LANG LC_ALL XDG_DATA_DIRS XDG_CONFIG_DIRS
kbuildsycoca6 >/dev/null 2>&1; kded6 & /usr/libexec/xdg-desktop-portal-kde & sleep 1; /usr/libexec/xdg-desktop-portal & plasmashell & sleep 16
photo() { timeout 25 spectacle -b -n -f -o "/captures/$MODE-$1.png" >/dev/null 2>&1; [ -s "/captures/$MODE-$1.png" ] || echo "!! pas de capture $1"; }
konsole & K=$!; sleep 5; photo terminal
if [ "$MODE" = anglais ]; then                                         # comment Konsole retient ses barres cachées
  gdbus call --session -d org.kde.konsole-$K -o /konsole/MainWindow_1 -m org.kde.KMainWindow.actions | tr ',' '\n' | grep -i bar
  for a in mainToolBar sessionToolbar; do gdbus call --session -d org.kde.konsole-$K -o /konsole/MainWindow_1 -m org.kde.KMainWindow.activateAction $a; sleep 1; done; photo terminal-sans-barre
  souris 960 400; gdbus call --session -d org.kde.konsole-$K -o /konsole/MainWindow_1 -m org.kde.KMainWindow.activateAction close-window; sleep 2; echo == konsolerc; cat ~/.config/konsolerc; find ~/.local/state ~/.config ~/.local/share -iname '*konsole*' -type f -exec sh -c 'echo "== $1"; cat "$1"' _ {} \;
  konsole & K=$!; sleep 4; photo terminal-relance; fi
gdbus call --session -d org.kde.konsole-$K -o /Windows/1 -m org.kde.konsole.Window.newSession; sleep 3; photo terminal-onglets; kill $K; sleep 2
LANCE=$(sed -n 's/^Exec=//p' /usr/share/applications/io.github.kolunmi.Bazaar.desktop | head -1 | sed 's/ %U//'); echo "lance : $LANCE"
if [ "$MODE" = anglais ]; then for r in gl cairo; do echo "== gdb $r"; GSK_RENDERER=$r timeout 60 gdb -batch -ex 'set follow-fork-mode child' -ex 'set detach-on-fork on' -ex run -ex 'bt 25' --args $(command -v bazaar-daemon) 2>&1 | grep -vE '^\[(New|Thread|Detach|Attach)' | tail -45; pkill -x bazaar; done; fi
[ "$MODE" = clair ] && export GSK_RENDERER=cairo; [ "$MODE" = japonais ] && export GSK_RENDERER=gl; [ "$MODE" = sombre ] && export LIBGL_ALWAYS_SOFTWARE=0 GSK_RENDERER=vulkan
$LANCE & sleep 45; photo boutique-1; sleep 25; photo boutique-accueil
gdbus call --session -d org.freedesktop.portal.Desktop -o /org/freedesktop/portal/desktop -m org.freedesktop.portal.Settings.ReadAll "['org.freedesktop.appearance','org.gnome.desktop.interface','org.gnome.desktop.wm.preferences']" | cut -c1-900
[ "$MODE" = avant ] && exit
E=$(awk "BEGIN{print 1920/$ECHELLE}"); X=$(awk "BEGIN{print ($E-1180)/2}")      # fenêtre au centre de l'espace libre
souris 900 700
Y=${HAUT:-150}; n=1; for p in selection bibliotheque recherche; do souris $(awk "BEGIN{print int($X+90)}") $((Y + n*34)) clic; sleep 5; photo boutique-$p; n=$((n+1)); done
exit

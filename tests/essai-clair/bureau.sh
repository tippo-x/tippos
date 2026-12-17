#!/bin/bash
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 DESKTOP_SESSION=plasma XDG_CONFIG_DIRS=$HOME/.config/kdedefaults:/etc/xdg XDG_DATA_DIRS=/usr/local/share:/usr/share
export QT_NO_SYNTHESIZED_BOLD=1 KWIN_EFFECTS_FORCE_ANIMATIONS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 LIBGL_ALWAYS_SOFTWARE=1 QT_FORCE_STDERR_LOGGING=1
mkdir -p ~/.config; C=/captures
/usr/libexec/tippos/preparer-session
(pipewire & wireplumber & pipewire-pulse &) >/dev/null 2>&1
kwin_wayland --virtual --width 1920 --height 1080 --no-lockscreen --socket wayland-9 >/tmp/kwin.log 2>&1 & sleep 5
export WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland; dbus-update-activation-environment WAYLAND_DISPLAY QT_QPA_PLATFORM XDG_CURRENT_DESKTOP XDG_CONFIG_DIRS HOME LANG LC_ALL
photo() { timeout 25 spectacle -b -n -f -o "$C/$1.png" >/dev/null 2>&1; [ -s "$C/$1.png" ] || echo "!! pas de capture $1"; }
js() { gdbus call --session -d org.kde.plasmashell -o /PlasmaShell -m org.kde.PlasmaShell.evaluateScript "$1"; }
place() { cat > /tmp/p.js <<'J'
workspace.windowList().forEach(w => console.warn("PLACE", w.resourceClass, w.dock, Math.round(w.frameGeometry.x), Math.round(w.frameGeometry.y), Math.round(w.frameGeometry.width), Math.round(w.frameGeometry.height)));
J
  N=$(gdbus call --session -d org.kde.KWin -o /Scripting -m org.kde.kwin.Scripting.loadScript /tmp/p.js p$RANDOM | tr -dc 0-9); gdbus call --session -d org.kde.KWin -o /Scripting/Script$N -m org.kde.kwin.Script.run >/dev/null; sleep 1; grep PLACE /tmp/kwin.log | sed 's/.*PLACE/PLACE/' | tail -n ${1:-8}; }
fond() { js "desktops().forEach(d => { d.currentConfigGroup = ['Wallpaper', 'org.kde.image', 'General']; d.writeConfig('Image', 'file://$1'); })" >/dev/null; sleep 4; }
bulle() { gdbus call --session -d org.freedesktop.Notifications -o /org/freedesktop/Notifications -m org.freedesktop.Notifications.Notify "Versions" 0 "tippos-versions" "Mise à jour prête" "La nouvelle version démarrera au prochain redémarrage." "['a', 'Redémarrer', 'b', 'Plus tard']" "{}" 9000; }
tout() { # nom : tous les panneaux
  souris 900 600; sleep 1; photo $1-bureau
  souris 1840 17 clic; sleep 2; souris 1700 300; sleep 1; photo $1-horloge; souris 600 600 clic; sleep 1
  souris $XC 17 clic; sleep 2.5; souris $((XC-60)) 220; sleep 1; photo $1-controle; souris 600 600 clic; sleep 1
  souris $XM $YM clic; sleep 3; souris 960 500; sleep 1; photo $1-menu; souris 900 300 clic; sleep .5; souris 100 600 clic; sleep 1
  bulle >/dev/null; sleep 2; photo $1-bulle; gdbus call --session -d org.kde.plasmashell -o /org/kde/osdService -m org.kde.osdService.volumeChanged 40 >/dev/null; sleep .5; photo $1-volume; sleep 9
  souris $((XM+68)) $YM; sleep 2; photo $1-dock; souris 900 600; sleep 1; }
kbuildsycoca6 >/dev/null 2>&1; kded6 >/dev/null 2>&1 &
plasmashell >/tmp/shell.log 2>&1 & sleep 25
photo depart; place 6; D=$(grep PLACE /tmp/kwin.log | awk '$(NF-2)>900 && $NF<120 {print $(NF-3), $(NF-2), $(NF-1), $NF}' | tail -1); set -- $D; echo "Dock : $D"
XM=$(( ${1:-700} + 44 )); YM=$(( ${2:-1000} + ${4:-60} / 2 )); XC=${XC:-1736}
if [ "$ETAT" = fondu ]; then
  export QT_NO_SYNTHESIZED_BOLD=1
  actifs() { busctl --user get-property org.kde.KWin /Effects org.kde.kwin.Effects activeEffects; }
  lent() { busctl --user call org.kde.KWin /org/kde/KWin/BlendChanges org.kde.KWin.BlendChanges start i $1; }
  souris 1840 17 clic; sleep 2; souris 600 600 2>/dev/null; souris 1700 300; sleep 1; photo f-avant
  lent 6000; echo "lent : $?"; sleep .2; actifs; plasma-apply-lookandfeel -a org.tippos.light >/dev/null 2>&1; for i in 1 2 3; do photo f-fige-$i; done; sleep 5; photo f-apres
  for k in 1 2 3 4 5 6; do lent 300; plasma-apply-lookandfeel -a org.tippos.$([ $((k%2)) = 1 ] && echo dark || echo light) >/dev/null 2>&1; sleep .0$k; photo f-court-$k; sleep 2; done
  time /usr/libexec/tippos/apparence clair; actifs; /usr/libexec/tippos/apparence sombre; actifs; photo f-script; sleep 3; photo f-fin
  kwriteconfig6 --file kdeglobals --group KDE --key AnimationDurationFactor 0; /usr/libexec/tippos/apparence clair; actifs; sleep 2; photo f-sans-animation; exit; fi
tout sombre
etat() { echo "== $1"; for k in "kdeglobals General ColorScheme" "kdeglobals Icons Theme" "plasmarc Theme name" "kdeglobals KDE LookAndFeelPackage" "kdeglobals KDE AutomaticLookAndFeel" "kdeglobals Colors:Window BackgroundNormal" "ksplashrc KSplash Theme"; do set -- $k; echo "$1/$2/$3 = $(kreadconfig6 --file $1 --group $2 --key $3)"; done; echo "gtk : $(gsettings get org.gnome.desktop.interface color-scheme 2>&1) $(gsettings get org.gnome.desktop.interface gtk-theme 2>&1)"; ls ~/.config ~/.config/kdedefaults | tr '\n' ' '; echo; }
etat sombre; busctl --user introspect org.kde.KWin /org/kde/KWin/BlendChanges; busctl --user get-property org.kde.KWin /Effects org.kde.kwin.Effects loadedEffects; busctl --user get-property org.kde.KWin /Effects org.kde.kwin.Effects listOfEffects | tr " " "\n" | grep blend; date +%s.%N; /usr/libexec/tippos/apparence clair; echo "fin : $?"; date +%s.%N; for i in 1 2 3 4; do photo bascule-$i; date +%s.%N; done; sleep 2; etat clair
tout clair
fond /usr/share/wallpapers/TippOS/contents/images_dark/3840x2160.jpg; tout clairfondsombre
fond /usr/share/wallpapers/TippOS/; /usr/libexec/tippos/apparence sombre; photo retour-1; photo retour-2; sleep 3; etat retour; tout retour
echo "## journal Plasma"; grep -iE "tippos|error|cannot|undefined|TypeError" /tmp/shell.log | sort | uniq -c | sort -rn | head -30

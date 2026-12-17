#!/bin/bash
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 DESKTOP_SESSION=plasma XDG_CONFIG_DIRS=/etc/xdg XDG_DATA_DIRS=/usr/local/share:/usr/share
export KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 LIBGL_ALWAYS_SOFTWARE=1 QT_FORCE_STDERR_LOGGING=1 QT_NO_SYNTHESIZED_BOLD=1
mkdir -p ~/.config; T=/src/tests/essai-dialogues
[ $MODE = clair ] && { kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage org.tippos.light; kwriteconfig6 --file kdeglobals --group Icons --key Theme TippOS-Clair; kwriteconfig6 --file plasmarc --group Theme --key name tippos-clair; }
G="--width 1920 --height 1080"
kwin_wayland --virtual $G --scale $ECHELLE --no-lockscreen --socket wayland-9 & sleep 5; export WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland
[ $MODE = clair ] && plasma-apply-colorscheme TippOSLight
dbus-update-activation-environment --all >/dev/null 2>&1; (pipewire & sleep 1; wireplumber & pipewire-pulse &) >/dev/null 2>&1
kbuildsycoca6 >/dev/null 2>&1; kded6 >/dev/null 2>&1 & plasmashell >/dev/null 2>&1 & sleep 22
photo() { timeout 25 python3 $T/photo.py /captures/$NOM-$1.png || echo "!! pas de capture $1"; }
echo "=== motdepasse"; M="Authentication is required to update the system"; [ ${LANG%_*} = fr ] && M="Il est nécessaire de s'authentifier pour mettre à jour le système"; [ ${LANG%_*} = ja ] && M="システムを更新するには認証が必要です"
dolphin --daemon >/dev/null 2>&1 & D=$!; sleep 3; essai-motdepasse org.projectatomic.rpmostree1.upgrade "$M" $D $(id -u) & sleep 5; photo motdepasse-seul; pkill -f essai-motdepasse; kill $D; sleep 1
dolphin >/dev/null 2>&1 & D=$!; sleep 3
essai-motdepasse org.projectatomic.rpmostree1.upgrade "$M" $D $(id -u) & sleep 5; photo motdepasse
souris 1100 696 clic; sleep 2; photo motdepasse-erreur; souris 800 701 clic; sleep 1.5; photo motdepasse-details; pkill -f essai-motdepasse; sleep 1; kill $D
essai-motdepasse org.freedesktop.policykit.exec "$M (/home/tippo/un/chemin/vraiment/long/installeur.sh --tout)" $$ $(id -u) $(id -u camille) & sleep 4; photo motdepasse-inconnu; pkill -f essai-motdepasse
echo "=== portail"; /usr/libexec/xdg-desktop-portal-kde & sleep 4
acces() { gdbus call --timeout 60 --session -d org.freedesktop.impl.portal.desktop.kde -o /org/freedesktop/portal/desktop -m org.freedesktop.impl.portal.Access.AccessDialog /org/freedesktop/portal/desktop/request/1/a$RANDOM com.discordapp.Discord "" "$@" & }
if [ ${LANG%_*} = ja ]; then acces "Discord にカメラの使用を許可しますか?" "Discord がカメラデバイスにアクセスしようとしています。" "この権限はプライバシー設定からいつでも変更できます。" "{'icon':<'camera-web-symbolic'>}"
else acces "Autoriser Discord à utiliser la caméra ?" "Discord veut accéder à ta caméra." "Cette autorisation peut être changée à tout moment dans les réglages de confidentialité." "{'icon':<'camera-web-symbolic'>}"; fi
sleep 4; photo autorisation; souris 978 608 clic; sleep 2; photo apres-refus
P="--timeout 60 --session -d org.freedesktop.impl.portal.desktop.kde -o /org/freedesktop/portal/desktop -m org.freedesktop.impl.portal.ScreenCast"
R=/org/freedesktop/portal/desktop/request/1; S=/org/freedesktop/portal/desktop/session/1/s1; konsole >/dev/null 2>&1 & sleep 3
for multi in true false; do gdbus call $P.CreateSession $R/c$multi $S$multi com.google.Chrome "{}"; gdbus call $P.SelectSources $R/d$multi $S$multi com.google.Chrome "{'types':<uint32 7>,'multiple':<$multi>,'persist_mode':<uint32 2>}"
  gdbus call $P.Start $R/e$multi $S$multi com.google.Chrome "" "{}" & sleep 7; photo partage-$multi; souris 900 700; gdbus call --session -d org.freedesktop.impl.portal.desktop.kde -o $R/e$multi -m org.freedesktop.impl.portal.Request.Close; sleep 1; done
pkill -f libexec/xdg-desktop-portal-kde; pkill konsole
echo "=== executer"; krunner --daemon & sleep 4; gdbus call --session -d org.kde.krunner -o /App -m org.kde.krunner.App.display; sleep 2; photo executer-vide
gdbus call --session -d org.kde.krunner -o /App -m org.kde.krunner.App.query "con"; sleep 5; photo executer; pkill krunner
echo "=== capture"; spectacle -r & sleep 6; photo capture-vide; souris 480 240 tirer 1380 760; sleep 2; photo capture; pkill spectacle; sleep 1
spectacle -f & sleep 7; photo apercu; pkill spectacle

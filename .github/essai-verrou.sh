#!/bin/bash
# Essai temporaire : essai-verrou.sh <verrou|connexion>, dans l'image TippOS. Captures dans /captures.
set -uo pipefail
PART=$1; cd /depot
DNF="dnf5 -y -q --setopt=install_weak_deps=False --setopt=keepcache=False"
$DNF install sway swaybg grim wtype libfaketime ImageMagick glibc-langpack-{fr,ja,de,en} 2>&1 | tail -3
if [ "$PART" = connexion ]; then
  { echo "set -uo pipefail"; sed -n '/^mkdir -p \/out/,/^DEVEL=/p' build_files/composants.sh; } > /tmp/prep.sh
  mkdir -p /ctx; cp -r build_files/* /ctx/; DNF="dnf5 -y --setopt=install_weak_deps=False" bash /tmp/prep.sh > /captures/preparation.txt 2>&1; tail -2 /captures/preparation.txt
  sed -i 's|^cmake -B build|sed -i "s/s_testMode ? Qt::darkGray : Qt::transparent/Qt::transparent/" src/frontend/greeter/main.cpp\n&|' /ctx/verrou.sh
  bash /ctx/verrou.sh > /captures/compilation.txt 2>&1; echo "compilation : $?"; tail -25 /captures/compilation.txt
  cp -a /out/verrou/. / ; ls -l /usr/libexec/tippos/plasma-login*
fi
cp -rf --no-preserve=mode,ownership system_files/. /; chmod 0755 /usr/bin/tippos-* /usr/libexec/tippos/*
useradd -m -c "Tippo" tippo; echo 'tippo:essai123' | chpasswd; useradd -m -c "Marie Dupont" marie; echo 'marie:x1' | chpasswd
U=$(id -u tippo); mkdir -p /run/user/$U; chown tippo /run/user/$U; chmod 700 /run/user/$U; chmod 777 /captures
magick /usr/share/wallpapers/TippOS/contents/images_dark/3840x2160.jpg -resize 1920x1080 -blur 0x40 /tmp/flou.png
magick /usr/share/wallpapers/TippOS/contents/images/3840x2160.jpg -resize 1920x1080 -blur 0x40 /tmp/flou-clair.png
cat > /tmp/sway.conf <<'S'
output HEADLESS-1 mode 1920x1080 scale 1
default_border none
for_window [app_id=".*"] fullscreen enable
seat * hide_cursor 1
S
cat > /tmp/session.sh <<'S'
#!/bin/bash
export XDG_RUNTIME_DIR=/run/user/$(id -u) WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman LIBGL_ALWAYS_SOFTWARE=1 QT_NO_SYNTHESIZED_BOLD=1
export QT_QPA_PLATFORM=wayland QT_QPA_PLATFORMTHEME=kde XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 FAKETIME_DONT_FAKE_MONOTONIC=1 QT_FORCE_STDERR_LOGGING=1
cat > /tmp/logind.py <<'L'
import dbus, dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib
DBusGMainLoop(set_as_default=True); b = dbus.SystemBus(); n = dbus.service.BusName("org.freedesktop.login1", b)
I = "org.freedesktop.login1.Manager"
class M(dbus.service.Object):
    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="ss", out_signature="v")
    def Get(self, i, p): return dbus.UInt64(2**64 - 1, variant_level=1) if p == 'RebootToBootLoaderMenu' else '' if p == 'RebootToBootLoaderEntry' else False
def f(nom, v):
    def g(self): return v
    g.__name__ = nom; return dbus.service.method(I, in_signature="", out_signature="s")(g)
M = type("M", (M,), {k: f(k, v) for k, v in dict(CanPowerOff="yes", CanReboot="yes", CanSuspend="yes", CanHybridSleep="na", CanHibernate="na", CanSuspendThenHibernate="na").items()})
M(b, "/org/freedesktop/login1"); GLib.MainLoop().run()
L
A=unix:path=$XDG_RUNTIME_DIR/faux-systeme; dbus-daemon --session --nofork --address=$A > /dev/null 2>&1 &
sleep 1; export DBUS_SYSTEM_BUS_ADDRESS=$A; python3 /tmp/logind.py > /captures/logind.txt 2>&1 &
sleep 1
cd /tmp; sway -c /tmp/sway.conf > /captures/sway.txt 2>&1 & sleep 3
export WAYLAND_DISPLAY=$(basename $(ls $XDG_RUNTIME_DIR/wayland-? | head -1)); export SWAYSOCK=$(ls $XDG_RUNTIME_DIR/sway-ipc* | head -1)
wtype -s 900000 x > /dev/null 2>&1 &
sleep 1
langue() { export LANG=$1.UTF-8 LC_ALL=$1.UTF-8 LANGUAGE=${1%_*}; }
photo() { grim /captures/$1.png; }
fin() { for q in kscreenlocker_greet ksmserver-logout-greeter plasma-login-greeter; do pkill -9 -f $q; done; sleep 1; }
F=$(ls /usr/lib64/faketime/libfaketime.so.1); export FAKETIME='@2026-12-17 16:09:05'
verrou() { faketime -f '@2026-12-17 16:09:05' /usr/libexec/kscreenlocker_greet --testing "$@" > /captures/verrou-$N.txt 2>&1 & P=$!; sleep 6; }
quitter() { /usr/libexec/ksmserver-logout-greeter > /captures/quitter-$N.txt 2>&1 & P=$!; sleep 2; busctl --user call org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt $1; sleep 3; }
theme() { QT_QPA_PLATFORM=offscreen plasma-apply-colorscheme $1 >/dev/null 2>&1; }
. /tmp/cas.sh
S
if [ "$PART" = verrou ]; then cat > /tmp/cas.sh <<'S'
langue fr_FR; N=fr; verrou; photo verrou-veille; wtype -k Shift_L; sleep 2; photo verrou-fr; wtype abcdefgh; sleep .8; photo verrou-points; wtype -k Return; sleep 3; photo verrou-refus
sleep 3; wtype -M ctrl a -m ctrl -k BackSpace; wtype essai123; sleep .5; wtype -k Return; sleep 4; if kill -0 $P 2>/dev/null; then echo "BON MOT DE PASSE : PAS OUVERT"; photo verrou-pasouvert; else echo "BON MOT DE PASSE : OUVERT"; fi; fin
langue ja_JP; N=ja; verrou; wtype -k Shift_L; sleep 2; photo verrou-ja; fin
langue de_DE; N=de; verrou; wtype -k Shift_L; sleep 2; photo verrou-de; fin
langue en_US; N=en; verrou; wtype -k Shift_L; sleep 2; photo verrou-en; fin
langue fr_FR; theme TippOSLight; N=clair; verrou; photo verrou-clair-veille; wtype -k Shift_L; sleep 2; photo verrou-clair; fin; theme TippOSDark
swaymsg output HEADLESS-1 scale 1.5; N=150; verrou; wtype -k Shift_L; sleep 2; photo verrou-150; fin; swaymsg output HEADLESS-1 scale 1
swaymsg create_output; sleep 1; N=deux; verrou; wtype -k Shift_L; sleep 2; photo verrou-deux-ecrans; fin; swaymsg output HEADLESS-2 unplug; sleep 1
swaymsg output HEADLESS-1 bg /tmp/flou.png fill; sleep 1
N=fr; quitter promptShutDown; photo quitter-fr; wtype -k Left; sleep .6; photo quitter-fr-gauche; wtype -k Escape; sleep 1; kill -0 $P 2>/dev/null && echo "ÉCHAP : RESTE" || echo "ÉCHAP : FERMÉ"; fin
N=tout; quitter promptAll; photo quitter-fr-tout; fin
langue ja_JP; N=ja; quitter promptReboot; photo quitter-ja; fin
langue de_DE; N=de; quitter promptLogout; photo quitter-de; fin
langue fr_FR; theme TippOSLight; swaymsg output HEADLESS-1 bg /tmp/flou-clair.png fill; N=clair; quitter promptShutDown; photo quitter-clair; fin; theme TippOSDark
S
cat > /tmp/cas2.sh <<'S'
langue fr_FR; N=secours1; verrou; wtype -k Shift_L; sleep 2; photo secours-verrou; fin; N=secours1; quitter promptAll; photo secours-quitter; fin
S
cat > /tmp/cas3.sh <<'S'
langue fr_FR; N=secours2; verrou; wtype -k Shift_L; sleep 2; photo secours-verrou2; fin
S
else cat > /tmp/cas.sh <<'S'
conn() { faketime -f '@2026-12-17 16:09:05' /usr/libexec/tippos/ecran-connexion greeter --test > /captures/connexion-$N.txt 2>&1 & P=$!; sleep 6; }
langue fr_FR; /usr/libexec/tippos/ecran-connexion wallpaper > /captures/fond.txt 2>&1 & sleep 4; photo connexion-fond
N=fr; conn; photo connexion-veille; wtype -k Shift_L; sleep 2; photo connexion-fr; wtype abcdef; sleep 1; photo connexion-points; wtype -k Return; sleep 2; photo connexion-envoi; fin
langue ja_JP; N=ja; conn; wtype -k Shift_L; sleep 2; photo connexion-ja; fin
S
cat > /tmp/cas2.sh <<'S'
conn() { faketime -f '@2026-12-17 16:09:05' /usr/libexec/tippos/ecran-connexion greeter --test > /captures/connexion-$N.txt 2>&1 & P=$!; sleep 6; }
langue fr_FR; /usr/libexec/tippos/ecran-connexion wallpaper > /captures/fond2.txt 2>&1 & N=secours; conn; wtype -k Shift_L; sleep 2; photo secours-connexion; fin
S
echo > /tmp/cas3.sh
sed -i 's/"\$t" &/"$t" $2 \&/; s/exec "\$k"/exec "$k" $2/' /usr/libexec/tippos/ecran-connexion     # « --test », pour l'essai seulement
fi
chmod +x /tmp/*.sh
jouer() { timeout 420 runuser -u tippo -- env HOME=/home/tippo dbus-run-session bash /tmp/session.sh > /tmp/j.txt 2>&1; grep 'MOT DE\|CHAP' /tmp/j.txt; tail -8 /tmp/j.txt | tee -a /captures/journal.txt; pkill -u tippo; sleep 1; pkill -9 -u tippo; rm -f /run/user/$U/wayland-* /run/user/$U/sway* /run/user/$U/faux-systeme; }
jouer
Q=/usr/lib64/qt6/qml/org/tippos/seance; echo 'Item { pasfini' > $Q/Verre.qml; echo 'Rien {' > $Q/Fond.qml; cp /tmp/cas2.sh /tmp/cas.sh; jouer
[ "$PART" = verrou ] && { echo 'Rien {' > /usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/LockScreenUi.qml; cp /tmp/cas3.sh /tmp/cas.sh; jouer; }
grep -h "qml\|TippOS" /captures/{verrou,quitter,connexion,fond}*.txt 2>/dev/null | sort | uniq -c | sort -rn | head -50; ls /captures

#!/bin/bash
# TEMPORAIRE : relecture de la 1.6. Un compte de la 1.5 passe en 1.6, puis revient ; panneaux sur un deuxième écran.
E=$ETAPE
case $E in faits*)
  cat /etc/os-release | grep -E "^(PRETTY_NAME|VERSION|OSTREE)"; rpm -q plasma-workspace kwin greenboot plymouth
  echo "## zone"; ls -R /usr/share/plasma/plasmoids/org.kde.plasma.systemtray /usr/share/plasma/plasmoids/org.kde.plasma.private.systemtray 2>&1 | head -30; ls /usr/lib64/qt6/plugins/plasma/applets | grep -i "tray\|clock"
  for u in plasma-ksplash plasma-plasmashell; do echo "## $u"; systemctl --global cat $u.service 2>&1 || cat /usr/lib/systemd/user/$u.service; done
  for u in plasmalogin plymouth-quit plymouth-quit-wait tippos-apres-bureau tippos-logo-fin systemd-user-sessions input-remapper cups.socket; do echo "## $u"; cat /usr/lib/systemd/system/$u.service /usr/lib/systemd/system/$u /usr/lib/systemd/system/$u.service.d/*.conf 2>/dev/null | grep -v '^#'; done
  echo "## apres"; cat /usr/share/tippos/apres-bureau; echo "## actifs"; systemctl list-unit-files --state=enabled --no-legend | awk '{print $1}' | tr '\n' ' '
  echo "## actifs user"; systemctl --global list-unit-files --state=enabled --no-legend | awk '{print $1}' | tr '\n' ' '
  echo "## verify"; systemd-analyze verify tippos-apres-bureau.service tippos-logo-fin.service plasmalogin.service plymouth-quit.service 2>&1 | head -20
  echo "## user verify"; systemd-analyze --user verify tippos-kdeconnect.timer tippos-bureau-pret.service plasma-ksplash.service 2>&1 | head
  echo "## plymouth"; ls /usr/share/plymouth/themes/tippos; KV=$(ls /usr/lib/modules | tail -1); lsinitrd /usr/lib/modules/$KV/initramfs.img 2>/dev/null | grep -iE "plymouth.*(tippos|label|two-step)|fonts/" | awk '{print $NF}' | head -40
  echo "## dbus"; grep -l "tuned-ppd\|ModemManager\|cups\|Avahi" /usr/share/dbus-1/system-services/* | xargs tail -n 4
  echo "## polices"; fc-match "Google Sans Flex"; fc-match "Inter"; fc-match "sans"; for l in ru el ja; do fc-match "Google Sans Flex:lang=$l"; done
  echo "## usr/local, tmp"; grep -rlE '/tmp/' /usr/libexec/tippos /usr/bin/tippos-* 2>/dev/null
  echo "## desktop"; for a in input-remapper-gtk org.fedoraproject.welcome; do grep -H NoDisplay /usr/share/applications/$a.desktop; done; ls /etc/xdg/autostart
  exit 0;; esac
cd /tmp; dnf5 -y install gcc wayland-devel plasma-wayland-protocols-devel > /tmp/dnf.log 2>&1 || dnf5 -y install gcc wayland-devel plasma-wayland-protocols >> /tmp/dnf.log 2>&1 || tail -5 /tmp/dnf.log
X=$(find /usr/share -name fake-input.xml | head -1); wayland-scanner client-header "$X" fi.h; wayland-scanner private-code "$X" fi.c; gcc -I/tmp -o /usr/bin/souris /src/tests/essai-relecture/souris.c fi.c -lwayland-client -lm || echo "souris non compilée"
[ -n "$BRANCHE" ] && cp -a /src/system_files/usr/share/plasma/plasmoids/. /usr/share/plasma/plasmoids/ && cp -a /src/system_files/usr/libexec/tippos/. /usr/libexec/tippos/
useradd -u 1500 -M -d /maison essai; chown 1500 /maison; chmod -R a+rw /dev/dri 2>/dev/null
mkdir -p /run/dbus /run/user/1500; dbus-daemon --system --fork 2>/dev/null; (NetworkManager >/dev/null 2>&1 &); chown 1500 /run/user/1500; chmod 700 /run/user/1500
runuser -u essai -- env HOME=/maison XDG_RUNTIME_DIR=/run/user/1500 LANG=fr_FR.UTF-8 LC_ALL=fr_FR.UTF-8 ETAPE=$E timeout 420 dbus-run-session bash /src/tests/essai-relecture/bureau.sh 2>&1
[ $E = deux-16 ] && python3 -c '
import importlib.machinery as m, importlib.util as u
l = m.SourceFileLoader("v", "/usr/libexec/tippos/versions"); v = u.module_from_spec(u.spec_from_loader("v", l)); l.exec_module(v); v.comptes()' && grep -n "clock\|horloge" /maison/.config/plasma-org*appletsrc && ls /maison/.local/state/tippos
cp /maison/.config/plasma-org.kde.plasma.desktop-appletsrc /captures/$E-applets.txt; cp /maison/.config/plasmashellrc /captures/$E-plasmashellrc.txt; chmod -R a+rwX /captures
# 2

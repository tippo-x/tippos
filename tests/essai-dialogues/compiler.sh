#!/bin/bash
# TEMPORAIRE (retiré avant la fusion) : dans l'image d'essai, compile les fenêtres du système, ouvre un vrai bureau et photographie.
set -uo pipefail; cd /src
{ echo "set -uo pipefail"; sed -n '/^mkdir -p \/out \/tmp/,/^DEVEL=/p' build_files/composants.sh; } > /tmp/prep.sh
cp -r build_files /ctx; chmod +x tests/essai-dialogues/*.sh; bash /tmp/prep.sh > /captures/prep.log 2>&1
dnf5 -y install ccache plasma-wayland-protocols-devel wayland-devel google-noto-sans-cjk-fonts > /captures/dnf2.log 2>&1
export CCACHE_DIR=/sortie/ccache CMAKE_CXX_COMPILER_LAUNCHER=ccache ESSAI_DIALOGUES=/src/tests/essai-dialogues/essai.sh
bash /ctx/dialogues.sh > /captures/compilation.log 2>&1; grep -nE "^== |::warning|rror:|rror at|a changé|introuvable" /captures/compilation.log | head -40
cp -a /out/dialogues/. /; cp /tmp/src/dialogues-motdepasse/build/bin/essai-motdepasse /usr/bin/
cp -a system_files/usr/share/. /usr/share/; cp -a system_files/etc/. /etc/
cd /tmp; X=$(find /usr/share/plasma-wayland-protocols -name fake-input.xml | head -1); wayland-scanner client-header "$X" fi.h; wayland-scanner private-code "$X" fi.c; gcc -I/tmp -o /usr/bin/souris /src/tests/essai-dialogues/souris.c fi.c -lwayland-client -lm || exit 1
sed -i 's/^BlurDecorations=true/&\nDecorWindowClasses=polkit-kde-authentication-agent-1\\norg.kde.polkit-kde-authentication-agent-1\\nxdg-desktop-portal-kde\\norg.freedesktop.impl.portal.desktop.kde\\nkrunner\\norg.kde.krunner\\nessai-motdepasse\\norg.kde.essai-motdepasse/' /etc/xdg/kwinrc; grep DecorW /etc/xdg/kwinrc
useradd -m -c Tippo tippo; useradd -m -c Camille camille; chmod -R a+rw /dev/dri 2>/dev/null; chmod 777 /captures; U=$(id -u tippo)
mkdir -p /run/dbus /run/user/$U; chown tippo /run/user/$U; chmod 700 /run/user/$U; dbus-daemon --system --fork 2>/dev/null; (/usr/lib/polkit-1/polkitd --no-debug >/dev/null 2>&1 &)
for v in ${VARIANTES:-sombre,fr_FR,1 clair,fr_FR,1 sombre,ja_JP,1 clair,de_DE,1.5}; do IFS=, read -r MODE LG ECHELLE <<< "$v"
  runuser -u tippo -- env -i PATH="$PATH" USER=tippo HOME=/home/tippo XDG_RUNTIME_DIR=/run/user/$U LANG=$LG.UTF-8 LC_ALL=$LG.UTF-8 LANGUAGE=${LG%_*} MODE=$MODE NOM=$MODE-${LG%_*} ECHELLE=$ECHELLE timeout 400 dbus-run-session bash /src/tests/essai-dialogues/bureau.sh > /captures/bureau-$MODE-$LG.log 2>&1
  pkill -u tippo; sleep 2; rm -r /home/tippo/.config /home/tippo/.local /home/tippo/.cache
done; ls /captures
grep -hE "(Syntax|Reference|Type)Error|is not a type|Cannot assign|unavailable|non-existent|Binding loop" /captures/bureau-*.log | sort | uniq -c | sort -rn | head -40

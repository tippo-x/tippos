#!/bin/bash
# Fenêtres que le système ouvre tout seul : mot de passe administrateur, autorisations et partage d'écran, capture d'écran, « Exécuter ».
# Appelé par composants.sh (en-têtes déjà installés) ; résultat dans /out/dialogues. Les programmes de KDE, aux versions exactes de l'image,
# avec le dessin TippOS (dialogues.py). Chacun est indépendant : s'il ne se compile pas, ou si KDE a changé ce qu'on redessine, l'image garde
# la fenêtre d'origine, avec un avertissement.   dialogues.sh [une seule fenêtre]
set -euo pipefail
ICI=$(dirname "$(readlink -f "$0")"); read -ra DNF <<< "${DNF:-dnf5 -y --setopt=install_weak_deps=False}"
if [ $# = 0 ]; then
  for nom in motdepasse portail capture executer; do bash "$0" $nom && continue
    echo "::warning title=TippOS::Fenêtre « $nom » non redessinée : celle de KDE"; echo "!! Fenêtre « $nom » non redessinée : celle de KDE" >> /out/alertes.txt
  done; [ -d /out/dialogues ]; exit
fi
entete() { # paquet -devel, paquet de l'image dont il doit suivre la version exacte (sinon, archives de Fedora, comme composants.sh)
  local base=${2:-${1%-devel}} vr src; rpm -q "$1" >/dev/null 2>&1 && return
  vr=$(rpm -q --qf '%{VERSION}-%{RELEASE}\n' "$base" 2>/dev/null | head -1) || vr=
  "${DNF[@]}" install "$1${vr:+-$vr}" >/dev/null 2>&1 && return
  if [ -n "$vr" ]; then
    src=$(rpm -q --qf '%{SOURCERPM}\n' "$base" | head -1 | sed -E 's/-[^-]+-[^-]+$//')
    curl -fsSL -o /tmp/e.rpm "https://kojipkgs.fedoraproject.org/packages/$src/${vr%%-*}/${vr#*-}/x86_64/$1-$vr.x86_64.rpm" && rpm -i --nodeps /tmp/e.rpm && return
  fi
  "${DNF[@]}" install "$1" >/dev/null 2>&1 || echo "$1 introuvable"
}
NOM=$1; case $NOM in
  motdepasse) PAQUET=polkit-kde; DEPOT=polkit-kde-agent-1; PROG=/usr/libexec/kf6/polkit-kde-authentication-agent-1; E="polkit-qt6-1" ;;
  portail)    PAQUET=xdg-desktop-portal-kde; DEPOT=$PAQUET; PROG=/usr/libexec/xdg-desktop-portal-kde; E="kpipewire kf6-kstatusnotifieritem pipewire libxkbcommon" ;;
  capture)    PAQUET=spectacle; DEPOT=$PAQUET; PROG=/usr/bin/spectacle; E="kpipewire kf6-kstatusnotifieritem kf6-prison kf6-purpose kquickimageeditor-qt6 qt6-qtmultimedia libxcb xcb-util xcb-util-image xcb-util-cursor" ;;
  executer)   PAQUET=plasma-workspace; DEPOT=$PAQUET; PROG=/usr/bin/krunner; E="kf6-krunner" ;;
esac
[ -x "$PROG" ]; V=$(rpm -q --qf '%{VERSION}' $PAQUET); S=/tmp/src/dialogues-$NOM; mkdir -p "$S"
for p in $E; do entete "$p-devel"; done; [ $NOM = capture ] && { entete leptonica-devel leptonica; entete tesseract-devel tesseract-libs; }
curl -fsSL "https://github.com/KDE/$DEPOT/archive/refs/tags/v$V.tar.gz" | tar xz -C "$S" --strip-components=1
python3 "$ICI/dialogues.py" $NOM "$S"
[ -z "${ESSAI_DIALOGUES:-}" ] || "$ESSAI_DIALOGUES" $NOM "$S"                       # banc d'essai seulement
cmake -S "$S" -B "$S/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DKDE_INSTALL_LIBEXECDIR=libexec -DBUILD_TESTING=OFF
cmake --build "$S/build" -j"$(nproc)"
F=$(find "$S/build" -type f -name "$(basename "$PROG")" -perm -u+x | head -1); [ -n "$F" ]
DESTDIR="$S/pose" cmake --install "$S/build" --strip >/dev/null                      # le programme seul : le reste vient du paquet de l'image
F=$(find "$S/pose" -type f -name "$(basename "$PROG")" -perm -u+x | head -1)
if ldd "$F" | grep -E 'not found|no version information'; then exit 1; fi
if [ $NOM = executer ]; then                                                         # une faute dans l'interface ne se voit pas à la compilation : elle l'arrêterait au démarrage
  R=0; mkdir -p /tmp/essai-executer; HOME=/tmp/essai-executer XDG_RUNTIME_DIR=/tmp/essai-executer LANG=C.UTF-8 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_FORCE_STDERR_LOGGING=1 timeout 10 dbus-run-session -- "$F" --daemon > /tmp/essai-executer/journal 2>&1 || R=$?
  if [ $R != 124 ] || grep -E 'Component is not ready|(Syntax|Reference|Type)Error|is not a type' /tmp/essai-executer/journal; then echo "« Exécuter » ne s'ouvre pas (code $R)"; tail -20 /tmp/essai-executer/journal; exit 1; fi
fi
install -D -m755 "$F" "/out/dialogues$PROG"; echo "== fenêtre « $NOM » redessinée"

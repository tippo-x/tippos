# Fenêtres que le système ouvre tout seul : mot de passe administrateur, autorisations et partage d'écran, capture d'écran, « Exécuter ».
# Les programmes de KDE, aux versions exactes de l'image, avec le dessin TippOS (dialogues.py). Chacun est indépendant : s'il ne se compile pas
# ou si KDE a changé ce qu'on redessine, l'image garde la fenêtre d'origine. Lu par composants.sh (« . /ctx/dialogues.sh »), après les bulles.
OUTILS_DIALOGUES=${OUTILS_DIALOGUES:-/ctx}
entete() { # paquet -devel, paquet présent dans l'image dont il doit suivre la version
  rpm -q "$1" >/dev/null 2>&1 && return
  local vr; vr=$(rpm -q --qf '%{VERSION}-%{RELEASE}\n' "${2:-${1%-devel}}" 2>/dev/null | head -1); [[ "$vr" == *"not installed"* ]] && vr=
  $DNF install "$1${vr:+-$vr}" >/dev/null 2>&1 && return
  if [ -n "$vr" ]; then
    local src; src=$(rpm -q --qf '%{SOURCERPM}' "${2:-${1%-devel}}" | sed -E 's/-[^-]+-[^-]+$//')
    curl -fsSL -o /tmp/e.rpm "https://kojipkgs.fedoraproject.org/packages/$src/${vr%%-*}/${vr#*-}/x86_64/$1-$vr.x86_64.rpm" && rpm -i --nodeps /tmp/e.rpm && return
  fi
  $DNF install "$1" >/dev/null 2>&1 || alerte "$1 introuvable"
}
for p in polkit-qt6-1 kpipewire kf6-kstatusnotifieritem kf6-prison kf6-purpose kf6-krunner kquickimageeditor-qt6 qt6-qtmultimedia pipewire libxkbcommon libxcb xcb-util xcb-util-image xcb-util-cursor; do entete "$p-devel"; done
entete tesseract-devel tesseract-libs; entete leptonica-devel leptonica

dialogue() { # nom, paquet, dépôt, fichier attendu, options de cmake…
  local nom=$1 paquet=$2 depot=$3 attendu=$4; shift 4; local v; v=$(rpm -q --qf '%{VERSION}' "$paquet")
  ( set -e; mkdir -p "/tmp/src/$nom" "/tmp/dialogues/$nom"; curl -fsSL "https://github.com/KDE/$depot/archive/refs/tags/v$v.tar.gz" | tar xz -C "/tmp/src/$nom" --strip-components=1
    python3 "$OUTILS_DIALOGUES/dialogues.py" "$nom" "/tmp/src/$nom"; [ -z "${ESSAI_DIALOGUES:-}" ] || "$ESSAI_DIALOGUES" "$nom" "/tmp/src/$nom"
    cmake -S "/tmp/src/$nom" -B "/tmp/src/$nom/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF "$@"
    cible=all; dossier=build; [ "$nom" = executer ] && { cible=krunner/all; dossier=build/krunner; }
    cmake --build "/tmp/src/$nom/build" -j"$(nproc)" --target "$cible"
    DESTDIR="/tmp/dialogues/$nom" cmake --install "/tmp/src/$nom/$dossier" --strip
    [ -x "/tmp/dialogues/$nom/$attendu" ]
    mkdir -p "/out/dialogues/$(dirname "$attendu")"; cp "/tmp/dialogues/$nom/$attendu" "/out/dialogues/$attendu"     # le programme seul : le reste vient du paquet
  ) && echo "== $nom redessiné" || { rm -f "/out/dialogues/$attendu"; alerte "Fenêtre « $nom » non redessinée ($paquet $v) : celle de KDE"; }
}
dialogue motdepasse polkit-kde polkit-kde-agent-1 usr/libexec/kf6/polkit-kde-authentication-agent-1
dialogue portail xdg-desktop-portal-kde xdg-desktop-portal-kde usr/libexec/xdg-desktop-portal-kde
dialogue capture spectacle spectacle usr/bin/spectacle
dialogue executer plasma-workspace plasma-workspace usr/bin/krunner

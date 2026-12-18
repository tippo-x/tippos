#!/bin/bash
# Recette TippOS : ce qu'on retire, ajoute et règle par-dessus Bazzite.
# Principe : moins de choses installées, mais tout ce qui est là est réglé d'avance.
set -euxo pipefail
# Téléchargements : une coupure du réseau ne doit pas faire rater toute l'image
export CURL_HOME=/tmp/curl; mkdir -p $CURL_HOME; printf -- '--retry 6\n--retry-delay 5\n--retry-all-errors\n--connect-timeout 30\n' > $CURL_HOME/.curlrc

VERSION_TIPPOS=1.6
export NOM=${NOM:-tippos}; NOM=${NOM##*/}
DNF="dnf5 -y --setopt=install_weak_deps=False"

### 1. MÉNAGE ###############################################################
# Retirer ce qui ne sert pas à un PC de bureau. --no-autoremove : ne jamais emporter une dépendance partagée.
RETIRER=(
  # Doublons de saisie : IBus et ses moteurs, remplacés par Fcitx5 + Mozc
  ibus-anthy ibus-anthy-python ibus-hangul ibus-libpinyin ibus-m17n ibus-chewing ibus-typing-booster ibus-setup ibus-panel python3-ibus ibus
  # Serveurs et outils de développeur qui tournent ou encombrent pour rien
  akonadi-server akonadi-server-mysql mariadb-server mariadb-backup
  gcc gcc-c++ kernel-devel kernel-devel-matched edk2-ovmf python3-botocore python3-boto3 python3-s3transfer cosign tailscale
  # Applications en double ou très spécialisées (toutes disponibles en un clic dans la boutique)
  waydroid-nvidia waydroid-nvidia-selinux lutris webapp-manager btrfs-assistant rom-properties rom-properties-kf6 rom-properties-utils
  krdc krdc-libs krfb krfb-libs kdebugsettings kjournald khelpcenter plasma-vault btop nvtop kate kate-krunner-plugin kate-plugins
  # Thèmes et fonds d'écran des autres
  plasma-workspace-wallpapers plasma-oxygen oxygen-icon-theme oxygen-cursor-themes steamdeck-kde-presets-desktop
)
PRESENTS=(); for p in "${RETIRER[@]}"; do rpm -q "$p" >/dev/null 2>&1 && PRESENTS+=("$p"); done
# Un paquet nécessaire au bureau ne doit jamais partir avec le ménage.
$DNF --assumeno remove --no-autoremove "${PRESENTS[@]}" > /tmp/menage.txt 2>&1 || true
if grep -qE '^ (plasma-desktop|plasma-workspace|kwin|plasma-login-manager|dolphin|bazaar|steam|NetworkManager|pipewire) ' /tmp/menage.txt; then
  echo "::error::Le ménage emporterait un composant essentiel"; cat /tmp/menage.txt; exit 1
fi
$DNF remove --no-autoremove "${PRESENTS[@]}"

# Fichiers ajoutés par Bazzite hors paquets
rm -rf /usr/share/wallpapers/{Air,Elarun,Grey,Horos,Altai,Autumn,Fedora,F45,VGUI2.jpg,Troll.jpg,bazzite*,convergence*,giants.jxl,penguins.jxl,ublue.png} /usr/share/wallpapers/Steam\ Deck* \
       /usr/share/plasma/look-and-feel/{com.valve.*,org.kde.air,org.kde.oxygen*} /usr/share/plasma/desktoptheme/{air,oxygen,Vapor} \
       /usr/share/icons/{Bluecurve,KDE_Classic,Oxygen_*} /usr/share/homebrew.tar.zst /etc/profile.d/{brew,brew-bash-completion,user-motd,bazzite-neofetch}.sh \
       /etc/xdg/autostart/{bazzite-announcement,geoclue-demo-agent,orca-autostart}.desktop /etc/xdg/menus/applications-merged/waydroid.menu /etc/xdg/Xwayland-session.d/10-ibus-x11 \
       /etc/skel/.config/autostart /etc/skel/.var/app/org.virt_manager.virt-manager
rm -rf /usr/share/applications/{Waydroid,Waydroid.desktop,waydroid*.desktop,discourse.desktop,bazzite-documentation.desktop,bazzite-steam-bpm.desktop,bbrew.desktop,io.github.ublue_os.yafti_gtk.desktop,net.lutris*.desktop,geoclue-demo-agent.desktop,ibus-*.desktop,org.freedesktop.IBus*.desktop}
systemctl disable brew-setup.service brew-update.timer brew-upgrade.timer 2>/dev/null || true
# Services d'entreprise ou de serveur : inutiles sur un PC personnel (rien n'est supprimé, un « enable » les réactive)
systemctl disable mdmonitor.service raid-check.timer NetworkManager-wait-online.service dnf-makecache.timer rpm-ostree-countme.timer 2>/dev/null || true

### 2. AJOUTS ###############################################################
cp /ctx/repos/tippos-build.repo /etc/yum.repos.d/
$DNF install rsms-inter-fonts atkinson-hyperlegible-next-fonts google-carlito-fonts google-crosextra-caladea-fonts fcitx5 fcitx5-gtk3 fcitx5-gtk4 fcitx5-hangul ifuse NetworkManager-l2tp unrar-free tesseract tesseract-langpack-fra tesseract-langpack-eng tesseract-langpack-jpn tesseract-langpack-jpn_vert python3-pillow wl-clipboard
# Mozc (japonais) : ses outils Qt5 entraîneraient 70 paquets Qt5/KF5 ; on ne prend que la base Qt5.
mkdir -p /tmp/mozc && dnf5 -y download --arch=x86_64 --arch=noarch --destdir=/tmp/mozc fcitx5-mozc qt5-qtbase qt5-qtbase-common qt5-qtbase-gui
rpm -Uvh --nodeps --oldpackage /tmp/mozc/*.rpm
# Visage (Biopass) : version et empreinte figées ; le module n'est branché sur la connexion que si l'utilisateur l'active (connexion-pam)
BIOPASS=2.1.1; curl -fsSL --retry 3 -o /tmp/biopass.rpm "https://github.com/phucvinh57/biopass/releases/download/$BIOPASS/biopass-$BIOPASS-1.x86_64.rpm"
if echo "5273d4ba106a5d12e446e0f5cdf93dfaf7e70df1b21fa6df1402464e8dbbaa5a  /tmp/biopass.rpm" | sha256sum -c - && $DNF install /tmp/biopass.rpm; then
  rm -f /etc/yum.repos.d/biopass.repo; sed -i '0,/^\[Desktop Entry\]/s//[Desktop Entry]\nNoDisplay=true/' /usr/share/applications/biopass.desktop
else echo "::warning title=TippOS::Biopass absent : pas de reconnaissance du visage dans cette image"; fi
rm -f /etc/yum.repos.d/tippos-build.repo
# Fcitx n'est relié au clavier que si KWin le lance : empêcher son réveil par D-Bus ou par un lanceur
rm -f /usr/share/dbus-1/services/org.fcitx.Fcitx5.service /etc/xdg/autostart/org.fcitx.Fcitx5.desktop

# Composants compilés dans l'étape précédente : verre liquide, style d'applis, icônes, assistant de bienvenue
# Un composant compilé pour d'autres bibliothèques que celles de cette image ne se chargerait pas : il est écarté, bruyamment.
for c in glass darkly dock attente bulles menus panneaux vue reglages verrou dialogues connexion bienvenue applis; do
  [ -d "/composants/$c" ] || continue
  M=$(find "/composants/$c" -type f \( -name '*.so*' -o -path '*/bin/*' -o -path '*/libexec/*' \) -exec ldd {} \; 2>&1 | grep -E 'not found|no version information' | sort -u | head -5 || true)
  [ -z "$M" ] && continue
  echo "::warning title=TippOS::$c incompatible avec cette image, écarté : $(tr '\n' ' ' <<< "$M")"; ECARTES="${ECARTES:-} $c"
  [ "$c" = bienvenue ] || [ "$c" = applis ] || [ "$c" = connexion ] && { echo "::error::$c est indispensable"; exit 1; }
done
for c in glass darkly dock attente bulles menus panneaux vue reglages verrou dialogues connexion icones bienvenue applis; do case " ${ECARTES:-} " in *" $c "*) continue ;; esac; [ -d "/composants/$c" ] && cp -a "/composants/$c/." /; done
[ -f /composants/alertes.txt ] && { echo "::warning::$(tr '\n' ' ' < /composants/alertes.txt)"; }
rm -rf /usr/share/plasma/desktoptheme/darkly /usr/share/color-schemes/Darkly.colors /usr/lib64/cmake/Darkly /usr/share/applications/{darklystyleconfig,kcm_darklydecoration}.desktop

# Index des pages de manuel : ralentit le premier démarrage, inutile ici
systemctl disable fedora-atomic-desktop-mandb-update.service 2>/dev/null || true
# Ce service NVIDIA boucle en erreur quand il n'y a pas de carte NVIDIA
if [ -f /usr/lib/systemd/system/nvidia-cdi-refresh.service ]; then
  mkdir -p /usr/lib/systemd/system/nvidia-cdi-refresh.service.d && printf '[Unit]\nConditionPathExists=/proc/driver/nvidia/version\n' > /usr/lib/systemd/system/nvidia-cdi-refresh.service.d/10-tippos.conf
fi

# Nom affiché dans les réglages du PC (menu de démarrage UEFI) : bootupd le lit dans system-release
for f in /usr/lib/system-release /usr/lib/fedora-release /etc/system-release /etc/fedora-release; do [ -f "$f" ] && [ ! -L "$f" ] && sed -i 's/^Bazzite/TippOS/' "$f"; done; cat /etc/system-release

# Outils de contributeur Fedora : rien à faire dans le menu d'un utilisateur
{ grep -rlE '^Name(\[[a-z_A-Z]+\])?=.*(Fedora Account|compte Fedora)' /usr/share/applications || true; } | while read -r d; do echo "masqué : $d"; sed -i '0,/^\[Desktop Entry\]/s//[Desktop Entry]\nNoDisplay=true/' "$d"; done
# Garder dans le menu Démarrer uniquement ce qu'un utilisateur ouvre vraiment
for f in cardwire-gui firewall-config gkbd-keyboard-display gnome-disk-image-mounter gnome-disk-image-writer nvidia-settings kdesystemsettings signon-ui yad-icon-browser \
         org.kde.kinfocenter org.kde.kwalletmanager org.kde.klipper org.kde.plasma.emojier org.kde.knewstuff-dialog6 org.gnupg.pinentry-qt org.kde.kdeconnect.sms org.kde.kdeconnect.app \
         org.kde.kfind org.kde.kcolorschemeeditor darklystyleconfig kcm_darklydecoration io.github.rfrench3.bazzite-updater org.kde.filelight com.gerbilsoft.rom-properties.rp-config fcitx5-configtool org.kde.kdeconnect.nonplasma org.kde.krdpserver org.kde.kmenuedit orca; do
  d=/usr/share/applications/$f.desktop; [ -f "$d" ] || continue
  grep -q '^NoDisplay=' "$d" && sed -i 's/^NoDisplay=.*/NoDisplay=true/' "$d" || sed -i '0,/^\[Desktop Entry\]/s//[Desktop Entry]\nNoDisplay=true/' "$d"
done

### 3. RÉGLAGES #############################################################
# Premier démarrage : le message de Bazzite, dans la langue de l'utilisateur
H=/usr/libexec/bazzite-hardware-setup
if grep -q 'Preparing System - Please wait, this may take a while' $H; then
  sed -i 's|--text="Preparing System - Please wait, this may take a while"|--text="$(grep -q "^LANG=.\\?fr" /etc/locale.conf 2>/dev/null \&\& echo "TippOS prépare ton matériel. Cela n'"'"'arrive qu'"'"'une fois, et le PC peut redémarrer." \|\| echo "TippOS is getting your hardware ready. This only happens once, and the PC may restart.")"|' $H; bash -n $H; grep -n 'getting your hardware' $H | cut -c1-220
else echo "::warning title=TippOS::Message du premier démarrage introuvable"; fi
cp -rf --no-preserve=mode,ownership /ctx/system_files/. /
(cd /ctx/system_files && find . -type f -print0) | (cd / && xargs -0 chmod 0644)
# Sans metadata.json, Plasma refuse de remettre un fond d'écran une fois qu'on en a changé
for f in /usr/share/wallpapers/TippOS*; do python3 -c 'import json,sys; assert json.load(open(sys.argv[1]))["KPlugin"]["Id"] == sys.argv[2]' "$f/metadata.json" "$(basename "$f")"; done
chmod 0755 /usr/bin/tippos-* /usr/libexec/tippos/*
rm -f /etc/xdg/kglobalshortcutsrc
chmod 0644 /etc/polkit-1/rules.d/49-tippos-clavier.rules

# Si le verre liquide n'a pas compilé contre cette version de KWin, revenir au flou standard.
if [ ! -f /usr/lib64/qt6/plugins/kwin/effects/plugins/glass.so ]; then
  sed -i 's/^glassEnabled=true/glassEnabled=false/; s/^blurEnabled=false/blurEnabled=true/' /etc/xdg/kwinrc
fi
# Vue d'ensemble TippOS : activée seulement si elle est là ; sinon celle de KWin reste
if [ -f /usr/lib64/qt6/plugins/kwin/effects/plugins/tippos_vue.so ]; then sed -i 's/^\[Plugins\]$/[Plugins]\ntippos_vueEnabled=true\noverviewEnabled=false/' /etc/xdg/kwinrc; fi
if [ ! -f /usr/lib64/qt6/plugins/styles/darkly6.so ]; then
  sed -i 's/^widgetStyle=Darkly/widgetStyle=Breeze/' /etc/xdg/kdeglobals /usr/share/plasma/look-and-feel/org.tippos.*/contents/defaults
  sed -i 's/org.kde.darkly/org.kde.breeze/; s/theme=Darkly/theme=Breeze/' /etc/xdg/kwinrc /usr/share/plasma/look-and-feel/org.tippos.*/contents/defaults
fi

# Applis par défaut : programme Windows → Faugus (Proton), pages web → Chrome
python3 - <<'PY'
p = "/etc/xdg/mimeapps.list"
try: lignes = open(p).read().splitlines()
except FileNotFoundError: lignes = []
if "[Default Applications]" not in lignes: lignes.append("[Default Applications]")
i = lignes.index("[Default Applications]") + 1
types = ["application/x-ms-dos-executable", "application/vnd.microsoft.portable-executable", "application/x-msdownload", "application/x-msi", "application/x-ms-shortcut", "application/x-bat"]
lignes = [l for l in lignes if not any(l.startswith(t + "=") for t in types)]
web = ["x-scheme-handler/http", "x-scheme-handler/https", "text/html", "application/xhtml+xml"]          # Chrome s'il est là, sinon Firefox
lignes = [l for l in lignes if not any(l.startswith(t + "=") for t in web)]
lignes[i:i] = [t + "=io.github.Faugus.faugus-launcher.desktop" for t in types] + [t + "=com.google.Chrome.desktop;org.mozilla.firefox.desktop;" for t in web]
open(p, "w").write("\n".join(lignes) + "\n")
PY

# Confiance : seule la clé TippOS peut signer une mise à jour de TippOS
python3 - <<'PY'
import json, os
nom = os.environ["NOM"].split("/")[-1]
p = "/etc/containers/policy.json"; d = json.load(open(p))
d["transports"]["docker"]["ghcr.io/tippo-x"] = [{"type": "sigstoreSigned", "keyPath": "/etc/pki/containers/tippos.pub", "signedIdentity": {"type": "matchRepository"}}]
json.dump(d, open(p, "w"), indent=4)
p = "/usr/share/ublue-os/image-info.json"; d = json.load(open(p))
d.update({"image-vendor": "tippo-x", "image-ref": f"ostree-image-signed:docker://ghcr.io/tippo-x/{nom}", "image-tag": "latest"})
json.dump(d, open(p, "w"), indent=2)
PY

### 4. IDENTITÉ #############################################################
F=$(rpm -E %fedora); JOUR=$(date -u +%Y%m%d)
sed -i -e 's/^NAME=.*/NAME="TippOS"/' -e "s/^VERSION=.*/VERSION=\"$VERSION_TIPPOS ($JOUR)\"/" -e "s/^PRETTY_NAME=.*/PRETTY_NAME=\"TippOS $VERSION_TIPPOS\"/" \
  -e 's/^DEFAULT_HOSTNAME=.*/DEFAULT_HOSTNAME="tippos"/' -e 's#^HOME_URL=.*#HOME_URL="https://github.com/tippo-x/tippos"#' -e 's#^DOCUMENTATION_URL=.*#DOCUMENTATION_URL="https://github.com/tippo-x/tippos"#' \
  -e 's#^SUPPORT_URL=.*#SUPPORT_URL="https://github.com/tippo-x/tippos/issues"#' -e 's#^BUG_REPORT_URL=.*#BUG_REPORT_URL="https://github.com/tippo-x/tippos/issues"#' -e 's/^LOGO=.*/LOGO=tippos/' \
  -e "s/^BOOTLOADER_NAME=.*/BOOTLOADER_NAME=\"TippOS $VERSION_TIPPOS\"/" -e "s/^BUILD_ID=.*/BUILD_ID=\"$JOUR (Fedora $F)\"/" /usr/lib/os-release
sed -i "s/^VERSION=.*/VERSION=\"$VERSION_TIPPOS\"/; s/^DESCRIPTION=.*/DESCRIPTION=\"Bazzite NVIDIA, verre liquide, réflexes Windows, saisie japonaise\"/" /usr/share/tippos/tippos-release
for t in 24 32 48 256; do d=/usr/share/icons/hicolor/${t}x${t}/places; [ -f $d/start-here.png ] && rm -f $d/start-here.png; done
install -Dm644 /usr/share/icons/hicolor/scalable/apps/tippos.svg /usr/share/icons/hicolor/scalable/places/start-here.svg
[ -f /usr/share/tippos/logo-demarrage.png ] && cp /usr/share/tippos/logo-demarrage.png /usr/share/plymouth/themes/spinner/watermark.png

# « preferences-system » sert aussi de secours aux icônes de tous les réglages : l'appli Réglages a la sienne.
sed -i 's/^Icon=preferences-system$/Icon=systemsettings/' /usr/share/applications/systemsettings.desktop

# Des noms que tout le monde comprend. L'ancien nom reste cherchable (Keywords).
python3 - <<'PY'
import re
NOMS = {  # fichier : (anglais, français, japonais, coréen, allemand, espagnol)
 "org.kde.dolphin": ("Files", "Fichiers", "ファイル", "파일", "Dateien", "Archivos"),
 "org.kde.konsole": ("Terminal", "Terminal", "ターミナル", "터미널", "Terminal", "Terminal"),
 "org.kde.spectacle": ("Screenshot", "Capture d'écran", "スクリーンショット", "스크린샷", "Bildschirmfoto", "Captura de pantalla"),
 "org.kde.kwrite": ("Notepad", "Bloc-notes", "メモ帳", "메모장", "Editor", "Bloc de notas"),
 "org.kde.ark": ("Archives", "Archives", "アーカイブ", "압축 파일", "Archive", "Archivos comprimidos"),
 "systemsettings": ("Settings", "Réglages", "設定", "설정", "Einstellungen", "Configuración"),
 "org.kde.plasma-systemmonitor": ("Task Manager", "Gestionnaire des tâches", "タスクマネージャー", "작업 관리자", "Task-Manager", "Administrador de tareas"),
 "io.github.kolunmi.Bazaar": ("Software", "Boutique", "ストア", "스토어", "Software", "Tienda"),
}
for f, noms in NOMS.items():
    p = f"/usr/share/applications/{f}.desktop"
    try: t = open(p).read()
    except FileNotFoundError: continue
    tete, sep, reste = t.partition("\n[Desktop Action")           # ne toucher qu'à l'entrée principale
    ancien = re.search(r"^Name=(.*)$", tete, re.M).group(1)
    tete = re.sub(r"^Name(\[[^\]]+\])?=.*\n", "", tete, flags=re.M)
    cles = re.search(r"^Keywords=(.*)$", tete, re.M); tete = re.sub(r"^Keywords=.*\n", "", tete, flags=re.M)
    ligne = "Name=" + noms[0] + "".join(f"\nName[{l}]={n}" for l, n in zip(("fr", "ja", "ko", "de", "es"), noms[1:])) + f"\nKeywords={ancien};" + (cles.group(1) if cles else "")
    open(p, "w").write(tete.replace("[Desktop Entry]", "[Desktop Entry]\n" + ligne, 1).rstrip("\n") + "\n" + (sep[1:] + reste if sep else ""))
PY

case "$NOM" in *amd) V='AMD · Intel' ;; *ancien) V='NVIDIA GTX 900 et 1000' ;; *) V='NVIDIA' ;; esac; sed -i "s/^Variant=.*/Variant=$VERSION_TIPPOS · $V/" /etc/xdg/kcm-about-distrorc

### 5. SERVICES #############################################################
echo "$NOM" > /usr/share/tippos/variante
# Connexion : PIN (module PAM + service + règle SELinux). Tout ou rien.
if [ -e /usr/lib64/security/pam_tippos_pin.so ] && semodule -n -i /ctx/connexion/tippos_pin.cil && bash /usr/libexec/tippos/connexion-pam / non; then systemctl enable tippos-pin.socket; grep -H pam_tippos_pin /etc/pam.d/*
else echo "::error::Connexion : le PIN n'a pas pu être branché"; exit 1; fi
systemctl enable tippos-demarrage-logo.service tippos-applis.service tippos-variante.service fwupd-refresh.timer
bash /ctx/reparation.sh          # santé du démarrage : retour automatique à la version d'avant, réglages du compte remis
systemctl --global enable tippos-affichage.service tippos-affichage.path tippos-maj-notif.timer tippos-firmware.timer tippos-sauvegarde.path tippos-sauvegarde.timer tippos-navigateur.path
# Message « Système de fichiers non pris en charge » à chaque clé USB : inquiétant et inutile
systemctl --global disable ntfs-nag.service 2>/dev/null || true; rm -f /usr/lib/systemd/user/ntfs-nag.service

# Barre du haut de 34 px : KDE la forçait à 44, la taille des coins ronds du Dock, alors qu'elle n'en a pas
P=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/views/Panel.qml
sed -i 's/readonly property int minPanelHeight: translucentItem.minimumDrawingHeight$/readonly property int minPanelHeight: panel.floating ? translucentItem.minimumDrawingHeight : Math.min(translucentItem.minimumDrawingHeight, 28)/' $P
grep -q 'panel.floating ? translucentItem' $P || echo "::warning title=TippOS::KDE a changé Panel.qml : barre du haut de 44 px"

# Démarrage : la connexion et le bureau d'abord
bash /ctx/demarrage.sh
# Applis des autres familles : fournies (images, PDF, archives…), GTK et Chrome, boutique, terminal.
# Si l'une change à la source, l'image sort quand même avec l'écran d'origine : les mises à jour de sécurité ne doivent jamais attendre un dessin.
bash /ctx/applis-kde.sh
bash /ctx/gtk.sh || echo "::warning title=TippOS::Applis GTK : thème d'origine"
python3 /ctx/boutique.py || echo "::warning title=TippOS::Boutique d'origine (Bazaar a changé)"
python3 /ctx/terminal.py || echo "::warning title=TippOS::Terminal d'origine (Konsole a changé)"
python3 -B /ctx/textes-kde.py || echo "::warning title=TippOS::textes-kde.py a échoué"          # français de KDE plus simple
python3 -B /ctx/apostrophes.py || echo "::warning title=TippOS::Apostrophes droites (apostrophes.py a échoué)"          # après toutes les retouches de traductions
bash /ctx/alleger.sh
### 6. CACHES ET DÉMARRAGE ##################################################
gtk-update-icon-cache -qf /usr/share/icons/hicolor || true
fc-cache -f
update-desktop-database /usr/share/applications || true
glib-compile-schemas /usr/share/glib-2.0/schemas || true
# L'image de démarrage contient l'écran de boot : on la refait pour y mettre le logo TippOS.
# Un seul logo, au centre, du démarrage jusqu'au bureau. Les petites images des fenêtres (mot de passe du disque chiffré) viennent du thème « spinner ».
T=/usr/share/plymouth/themes; for i in bullet capslock entry keyboard keymap-render lock box; do [ -f $T/spinner/$i.png ] && [ ! -f $T/tippos/$i.png ] && cp $T/spinner/$i.png $T/tippos/; done
plymouth-set-default-theme tippos; [ "$(plymouth-set-default-theme)" = tippos ] || { echo "::error::Thème de démarrage absent"; exit 1; }
bash /ctx/image-demarrage.sh
rm -rf /tmp/* /var/cache/* /var/log/* /var/lib/dnf 2>/dev/null || true

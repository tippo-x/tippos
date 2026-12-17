#!/bin/bash
# TippOS léger : ce qui ne sert pas tout de suite ne tourne plus. Après demarrage.sh. Rien n'est désinstallé.
# Mesuré dans une vraie session (iso/tests/poids), 2 minutes après le bureau. Chaque ligne dit ce qu'on gagne et ce qu'on perd.
#   leger.sh [racine]      (racine : pour un essai)
set -uo pipefail
R=${1:-}; S=$R/usr/lib/systemd/system; U=$R/usr/lib/systemd/user
ajout() { mkdir -p "$1.d"; cat > "$1.d/20-tippos-leger.conf"; }

# 1. systemd-nsresourced : 6,3 s de calcul à chaque allumage, pendant lesquelles rien d'autre ne démarre (une question sur un compte inconnu le réveille) ; 7 Mo ensuite.
#    Perte : conteneurs systemd-nspawn sans droits d'administrateur. Podman, Distrobox et Flatpak ne s'en servent pas.
systemctl ${R:+--root="$R"} disable systemd-nsresourced.socket

# 2. Profils d'énergie (tuned) : Plasma les réveille de toute façon et les attendait 1,5 s à l'ouverture de session. Ils démarrent donc pendant l'écran de connexion, sans le gêner.
L=$R/usr/share/tippos/apres-bureau
if [ -f "$L" ] && grep -q 'tuned-ppd.service' "$L"; then
  sed -i -E 's/ ?tuned(-ppd)?\.service//g' "$L"
  for u in tuned tuned-ppd; do printf '[Unit]\nAfter=plasmalogin.service\n[Service]\nStartupCPUWeight=20\nStartupIOWeight=20\n' | ajout "$S/$u.service"; done
  systemctl ${R:+--root="$R"} enable tuned.service tuned-ppd.service
fi

# 3. cardwired (46 Mo) : choisit entre deux cartes graphiques. Inutile quand il n'y en a qu'une.
[ -e "$S/cardwired.service" ] && ajout "$S/cardwired.service" <<'X'
[Service]
ExecCondition=/bin/sh -c 'set -- /sys/class/drm/card[0-9]; [ $# -ge 2 ]'
X

# 4. ds-inhibit (14 Mo) : empêche le pavé d'une manette PlayStation de bouger la souris dans Steam. Lancé quand une de ces manettes arrive.
if [ -e "$S/ds-inhibit.service" ]; then
  systemctl ${R:+--root="$R"} disable ds-inhibit.service
  mkdir -p "$R/usr/lib/udev/rules.d"; cat > "$R/usr/lib/udev/rules.d/61-tippos-manettes.rules" <<'X'
# Le pilote des manettes PlayStation se charge à leur branchement (câble ou Bluetooth) : le service arrive avec lui
ACTION=="add", SUBSYSTEM=="module", KERNEL=="hid_playstation|hid_sony", TAG+="systemd", ENV{SYSTEMD_WANTS}+="ds-inhibit.service"
X
fi

# 5. KDE Connect (17 Mo, et des ports ouverts) : lancé à l'ouverture seulement si un téléphone a déjà été associé. Son icône le réveillait à chaque fois.
#    Perte : avant la première association, le téléphone ne voit le PC qu'une fois KDE Connect ouvert sur le PC.
M=$R/usr/share/plasma/plasmoids/org.kde.kdeconnect/metadata.json
if [ -e "$M" ] && [ -e "$U/tippos-kdeconnect.timer" ]; then
  python3 - "$M" <<'X'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8")); d["X-Plasma-DBusActivationService"] = "org.kde.kdeconnect"; json.dump(d, open(sys.argv[1], "w", encoding="utf-8"), ensure_ascii=False, indent=4)
X
  printf '[Unit]\nConditionPathExists=%%h/.config/kdeconnect/trusted_devices\n' | ajout "$U/tippos-kdeconnect.timer"
fi

# 6. kaccess (12 Mo) : ne fait plus qu'une chose, la cloche des vieilles applis X11. Lancé si la personne a réglé l'accessibilité. Touches rémanentes, loupe et lecteur d'écran sont ailleurs (KWin, kded).
[ -e "$U/plasma-kaccess.service" ] && printf '[Unit]\nConditionPathExists=%%h/.config/kaccessrc\n' | ajout "$U/plasma-kaccess.service"

# 7. Indexation des fichiers (7 Mo) : réglée par Fedora pour ne rien indexer, elle tournait à vide. Lancée dès qu'on choisit des dossiers dans Réglages, Recherche.
[ -e "$U/kde-baloo.service" ] && printf '[Unit]\nConditionPathExists=%%h/.config/baloofilerc\n' | ajout "$U/kde-baloo.service"
# 8. Écran d'attente : il attendait 1,2 s de calme complet. Filmé neuf fois : 0,3 s suffit, rien n'arrive après coup (0,01 % de l'écran au plus). On garde 0,45 s.
#    Gagné : 0,75 s à chaque ouverture, jusqu'à 4 s sur un PC où le processeur dessine (il ne se calmait presque jamais assez longtemps).
[ -e "$U/plasma-ksplash.service" ] || [ -e "$U/plasma-ksplash.service.d" ] && printf '[Service]\nEnvironment=TIPPOS_CALME=3\n' | ajout "$U/plasma-ksplash.service"
# 9. Verre : l'écran d'attente, transparent pour son fondu, était pris pour une vitre. Tout l'écran était flouté à chaque image pendant l'ouverture de session (14 à 25 s de calcul sans carte graphique).
K=$R/etc/xdg/kwinrc
if grep -q '^DecorWindowClasses=' "$K"; then sed -i 's/^DecorWindowClasses=\(ksplashqml\\n\)\{0,1\}/DecorWindowClasses=ksplashqml\\n/' "$K"; else echo "::warning title=TippOS::kwinrc a changé : écran d'attente encore flouté"; fi
echo "léger : $(find "$S" "$U" -name 20-tippos-leger.conf | wc -l) services lancés seulement quand ils servent"

#!/bin/bash
# Applis fournies (Photos, Documents, Calculatrice, Vidéos, Bloc-notes…) : ce que les fichiers de /etc/xdg ne suffisent pas à régler.
set -euo pipefail
# 1. Les applis Flatpak ne voient pas /etc/xdg du système : ni leurs réglages par défaut, ni les couleurs TippOS
#    (texte noir sur fond noir dans la calculatrice). On leur montre ce dossier, en lecture seule.
#    Lien posé par tmpfiles : il suit les mises à jour, et « flatpak override --system » peut toujours le remplacer.
D=/usr/share/tippos/flatpak/overrides; mkdir -p $D /usr/lib/tmpfiles.d
T=/usr/lib/tmpfiles.d/tippos-applis-kde.conf; echo 'd /var/lib/flatpak/overrides 0755 root root -' > $T
for a in gwenview okular kcalc haruna; do
  { [ $a = kcalc ] && printf '[Context]\nfilesystems=host-etc:ro;\n\n' || true           # les trois autres voient déjà les dossiers du système
    printf '[Environment]\nXDG_CONFIG_DIRS=/run/host/etc/xdg:/app/etc/xdg:/etc/xdg\n'
    [ $a = kcalc ] || printf 'XDG_DATA_DIRS=/run/host/usr/share/tippos/flatpak:/app/share:/usr/share:/usr/share/runtime/share:/run/host/user-share:/run/host/share\n'
  } > $D/org.kde.$a
  echo "L /var/lib/flatpak/overrides/org.kde.$a - - - - $D/org.kde.$a" >> $T
done
chmod -R u=rwX,go=rX /usr/share/tippos/flatpak; chmod 0644 $T
# 2. Taille du premier affichage : ces trois applis s'ouvrent sinon en 640 × 480. KWin retient ensuite la taille choisie.
R=/etc/xdg/kwinrulesrc; [ -e $R ] && { echo "::error::$R existe déjà : à fusionner à la main"; exit 1; }
{ printf '[General]\ncount=3\nrules=tippos-gwenview,tippos-kcalc,tippos-kwrite\n'
  for r in gwenview:1120,760 kcalc:360,520 kwrite:860,640; do n=${r%%:*}
    printf '\n[tippos-%s]\nDescription=TippOS : %s\nsize=%s\nsizerule=4\ntypes=1\nwmclass=org.kde.%s\nwmclassmatch=1\n' $n $n ${r#*:} $n; done; } > $R; chmod 0644 $R

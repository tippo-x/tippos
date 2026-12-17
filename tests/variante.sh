#!/bin/bash
# Essaie la bascule automatique d'image (/usr/libexec/tippos/variante) avec un faux PC : jamais vers une image qui ne démarrerait pas.
set -euo pipefail
ICI=$(cd "$(dirname "$0")" && pwd); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/usr/share/tippos" "$T/etc/tippos" "$T/sys/bus/pci/devices/0"; export PATH="$T/bin:$PATH" T
printf '#!/bin/bash\n[ -e "$T/vm" ]\n' > "$T/bin/systemd-detect-virt"
printf '#!/bin/bash\necho "SecureBoot $(cat "$T/sb")"\n' > "$T/bin/mokutil"
printf '#!/bin/bash\ncase $1 in status) cat "$T/prevu" ;; switch) echo "$2" > "$T/bascule" ;; esac\n' > "$T/bin/bootc"; chmod +x "$T"/bin/*
essai() { # image installée, fabricant, carte, Secure Boot, bascule attendue
  rm -f "$T/bascule"; echo "$1" > "$T/usr/share/tippos/variante"; echo 0x030000 > "$T/sys/bus/pci/devices/0/class"; echo "$2" > "$T/sys/bus/pci/devices/0/vendor"; echo "$3" > "$T/sys/bus/pci/devices/0/device"; echo "$4" > "$T/sb"
  bash "$ICI/../system_files/usr/libexec/tippos/variante" "$T" >/dev/null
  local vu; vu=$(sed 's#.*/##; s#:latest##' "$T/bascule" 2>/dev/null || true); [ "$vu" = "$5" ] || { echo "::error::$1, carte $2 $3, Secure Boot $4 : bascule vers « $vu » au lieu de « $5 »"; exit 1; }
}
A="0x1002 0x744c"; N="0x10de 0x2684"; V="0x10de 0x1b80"; echo '{}' > "$T/prevu"
for sb in enabled disabled; do
  essai tippos-amd $A $sb ""; essai tippos-amd-secureboot $A $sb ""; essai tippos $N $sb ""; essai tippos-nvidia-ancien $V $sb ""
done
essai tippos-amd $N disabled tippos; essai tippos-amd-secureboot $N disabled tippos; essai tippos-amd-secureboot $V disabled tippos-nvidia-ancien
essai tippos-amd-secureboot $N enabled ""; essai tippos-amd-secureboot $V enabled ""; essai tippos $V enabled ""
essai tippos $A disabled tippos-amd; essai tippos $A enabled tippos-amd-secureboot; essai tippos $V disabled tippos-nvidia-ancien
echo '{"image":"ghcr.io/tippo-x/tippos-amd:latest"}' > "$T/prevu"; essai tippos $A disabled ""; echo '{}' > "$T/prevu"
touch "$T/vm"; essai tippos-amd $N disabled ""; essai tippos-amd-secureboot $A disabled ""; rm "$T/vm"
touch "$T/etc/tippos/garder-variante"; essai tippos $A disabled ""
echo "bascule d'image : tout est bon"

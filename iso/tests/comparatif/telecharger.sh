#!/usr/bin/env bash
# telecharger.sh <nom> <dossier> : télécharge l'ISO officielle la plus récente, vérifie son empreinte SHA-256 (et la signature quand c'est possible), écrit <dossier>/meta.json
set -uo pipefail
N=$1; D=$2; mkdir -p "$D"; cd "$D"; UA="curl/8.5.0"; SIG="non vérifiée"; MIROIRS=()
get() { curl -fsSL --retry 4 --retry-delay 5 -A "$UA" "$@"; }
versions() { get "$1" | grep -oE 'href="[0-9][0-9.]*/"' | sed -E 's/href="([^"]*)\/"/\1/' | sort -rV; }
ubuntu() {
  local base=https://cdimage.ubuntu.com/$1/releases v s l
  for v in $(versions "$base/"); do
    s=$(get "$base/$v/release/SHA256SUMS" 2>/dev/null) || continue
    l=$(grep -E '[ *][^ ]*-desktop-amd64\.iso$' <<<"$s" | head -1) || true; [ -n "$l" ] || continue
    FICHIER=$(sed -E 's/^[0-9a-f]+ [ *]//' <<<"$l"); WANT=${l%% *}; VERSION=$v; MIROIRS=("$base/$v/release/$FICHIER")
    get "$base/$v/release/SHA256SUMS" -o SHA256SUMS; get "$base/$v/release/SHA256SUMS.gpg" -o SHA256SUMS.gpg 2>/dev/null
    if gpg --no-default-keyring --keyring /usr/share/keyrings/ubuntu-archive-keyring.gpg --verify SHA256SUMS.gpg SHA256SUMS >/dev/null 2>&1; then SIG="signature GPG Ubuntu valide"; else SIG="signature GPG non vérifiée (échec)"; fi
    return 0
  done; return 1
}
case "$N" in
  lubuntu|xubuntu|kubuntu) ubuntu "$N" ;;
  fedora-kde)
    for r in $(get https://dl.fedoraproject.org/pub/fedora/linux/releases/ | grep -oE 'href="[0-9]+/"' | grep -oE '[0-9]+' | sort -rn); do
      for sub in KDE Spins; do u=https://dl.fedoraproject.org/pub/fedora/linux/releases/$r/$sub/x86_64/iso; idx=$(get "$u/" 2>/dev/null) || continue; FICHIER=$(grep -oE 'Fedora-KDE-Desktop-Live-[0-9.-]+\.x86_64\.iso' <<<"$idx" | sort -u | head -1); [ -n "$FICHIER" ] && break; done
      [ -n "$FICHIER" ] || continue
      ck=$(grep -oE 'Fedora-[A-Za-z]+-[^"]*CHECKSUM' <<<"$idx" | head -1); get "$u/$ck" -o CHECKSUM
      WANT=$(grep -E "^SHA256 \($FICHIER\)" CHECKSUM | sed 's/.*= //'); VERSION=$r; MIROIRS=("$u/$FICHIER")
      if get https://fedoraproject.org/fedora.gpg | gpg --import >/dev/null 2>&1 && gpg --verify CHECKSUM >/dev/null 2>&1; then SIG="signature GPG Fedora valide"; else SIG="signature GPG non vérifiée (échec)"; fi
      break
    done ;;
  cachyos-kde)
    FICHIER=$(get https://cachyos.org/download/ | grep -oE 'cachyos-desktop-linux-[0-9]+\.iso' | sort -u | tail -1); VERSION=${FICHIER//[^0-9]/}
    for m in https://iso.cachyos.org/desktop https://cdn77.cachyos.org/ISO/desktop; do MIROIRS+=("$m/$VERSION/$FICHIER"); done
    WANT=$(get "https://iso.cachyos.org/desktop/$VERSION/$FICHIER.sha256" | awk '{print $1}') ;;
  antix)
    VERSION=$(get https://ftp.acc.umu.se/mirror/mxlinux.org/isos/ANTIX/Final/ | grep -oE 'antiX-[0-9]+(\.[0-9]+)+/' | tr -d / | sort -uV | tail -1); FICHIER=${VERSION}_x64-full.iso
    A=https://ftp.acc.umu.se/mirror/mxlinux.org/isos/ANTIX/Final/$VERSION; B=https://ftp.halifax.rwth-aachen.de/mxlinux/isos/ANTIX/Final/$VERSION; MIROIRS=("$B/$FICHIER" "$A/$FICHIER")
    WANT=$(get "$A/$FICHIER.sha256" | grep -oE '[0-9a-f]{64}' | head -1); W2=$(get "$B/$FICHIER.sha256" | grep -oE '[0-9a-f]{64}' | head -1); [ "$WANT" = "$W2" ] && SIG="empreinte identique sur deux miroirs listés par antixlinux.com/download" || SIG="deux miroirs en désaccord" ;;
  *) echo "inconnu : $N"; exit 2 ;;
esac
[ -n "${FICHIER:-}" ] && [ -n "${WANT:-}" ] || { echo "ÉCHEC : version ou empreinte introuvable pour $N"; exit 1; }
echo "$N : $FICHIER (version $VERSION), empreinte attendue $WANT, $SIG"
t=$(date +%s); ok=""
for u in "${MIROIRS[@]}"; do curl -fL --retry 5 --retry-delay 5 -C - -A "$UA" -o iso.iso "$u" && ok=$u && break; done
[ -n "$ok" ] || { echo "ÉCHEC : téléchargement impossible"; exit 1; }
got=$(sha256sum iso.iso | cut -d' ' -f1); [ "$got" = "$WANT" ] || { echo "ÉCHEC : EMPREINTE DIFFÉRENTE ($got)"; exit 1; }
printf '{"nom":"%s","fichier":"%s","version":"%s","url":"%s","sha256":"%s","verification":"empreinte identique à celle du site officiel ; %s","octets":%s,"telechargement_s":%d}\n' "$N" "$FICHIER" "$VERSION" "$ok" "$got" "$SIG" "$(stat -c %s iso.iso)" "$(( $(date +%s) - t ))" | tee meta.json

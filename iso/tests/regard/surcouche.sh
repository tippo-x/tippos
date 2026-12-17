#!/usr/bin/env bash
# Pose les changements de la branche sur une image déjà publiée, pour les filmer sans refaire toute l'image (10 min au lieu de 45).
#   surcouche.sh <image de départ> <nom de la nouvelle image> <commit de départ>     (depuis la racine du dépôt, en root)
# SURCOUCHE="Dock :" : un seul composant (début de son titre dans composants.sh), les autres viennent de l'image.
# Ne recompile que les composants qui portent du mouvement ; le reste vient de l'image de départ.
set -euo pipefail
D=$(mktemp -d); cp -r build_files "$D/ctx"; mkdir "$D/sys"
git -c safe.directory='*' diff --name-only --diff-filter=d "$3" -- system_files | while read -r f; do mkdir -p "$D/sys/$(dirname "${f#system_files/}")"; cp "$f" "$D/sys/${f#system_files/}"; done
python3 - "$D/ctx/composants.sh" <<'PY'
import os, re, sys
p = sys.argv[1]; l = open(p, encoding="utf-8").read().split("\n"); g = []
garder, dedans = True, ""
for x in l:
    if x.startswith("# Outils"): garder = True
    if re.match(r"# (Écran d'attente|Clic droit du bureau|Réglages \(appli|Mot de passe admin|Icônes Colloid|PIN de connexion)", x): garder = False
    if re.match("# (Notifications et|Réseau, son|Vue d'ensemble|Assistant de bienvenue|Applis TippOS)", x): garder = False
    if re.match("# (" + (os.environ.get("SURCOUCHE") or "Dock :|Notifications et|Réseau, son|Vue d'ensemble|Assistant de bienvenue|Applis TippOS") + ")", x): garder = True
    if re.match(r"(compiler (darkly)|\[ \"\$DEVEL\" = \"\$KWIN\" \] && compiler glass)", x): continue
    if garder and x.startswith("for d in /ctx/applis"): g.append("for d in; do"); continue
    if garder: g.append(x)
open(p, "w", encoding="utf-8", newline="\n").write("\n".join(g))
PY
sed -i '/ presse-papiers "/d' "$D/ctx/panneaux.sh"          # ces fichiers-là portent déjà le dessin TippOS dans l'image de départ
bash -n "$D/ctx/composants.sh"; bash -n "$D/ctx/panneaux.sh"
cat > "$D/Containerfile" <<F
FROM $1 AS outils
COPY ctx /ctx
RUN rm -rf /opt && mkdir -p /opt /var/tmp /root && bash /ctx/composants.sh && cat /out/alertes.txt 2>/dev/null; ls /out
FROM $1
COPY sys /
COPY --from=outils /out /composants
RUN for c in dock bulles panneaux vue bienvenue applis; do [ -d /composants/\$c ] && cp -a /composants/\$c/. / || echo "::warning::\$c absent"; done; rm -rf /composants; \
  if [ -f /usr/lib64/qt6/plugins/kwin/effects/plugins/tippos_vue.so ] && ! grep -q tippos_vueEnabled /etc/xdg/kwinrc; then sed -i 's/^\[Plugins\]\$/[Plugins]\ntippos_vueEnabled=true\noverviewEnabled=false/' /etc/xdg/kwinrc; fi
F
podman build -t "$2" "$D"

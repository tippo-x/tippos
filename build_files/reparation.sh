#!/usr/bin/bash
# Réparation seul : santé du démarrage (retour automatique à la version d'avant), réparation des réglages du compte.
set -euo pipefail
chmod 0755 /usr/libexec/tippos/sante /usr/libexec/tippos/reparer /usr/libexec/tippos/versions
systemctl enable tippos-sante.service tippos-sante.path

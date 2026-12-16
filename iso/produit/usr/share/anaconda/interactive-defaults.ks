# Réglages par défaut de l'installateur TippOS. L'utilisateur choisit toujours la langue, le disque et son compte.
# Le système est téléchargé pendant l'installation : il est donc toujours à jour.
ostreecontainer --url=ghcr.io/tippo-x/tippos:latest --transport=registry --no-signature-verification
firstboot --disable

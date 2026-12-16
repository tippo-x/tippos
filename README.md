# TippOS

Un Linux de bureau pour les gens qui quittent Windows : beau comme une Apple, familier comme Windows, prêt dès le premier démarrage.
*A desktop Linux for people leaving Windows: liquid‑glass look, Windows reflexes, ready on first boot.*

- **Interface en verre** : dock et menus qui réfractent vraiment ce qu'il y a derrière, thèmes clair et sombre.
- **Réflexes Windows** : mêmes raccourcis (Win+E, Win+V, Win+Maj+S, Ctrl+Maj+Échap…), menu Démarrer, double-clic sur un `.exe`.
- **Claviers et langues** : l'assistant reconnaît un clavier japonais en une seule touche ; japonais (Mozc) et coréen prêts, bascule par Win+Espace, 変換 / 無変換 ou 半角/全角.
- **Matériel** : pilotes NVIDIA récents, AMD et Intel inclus, manettes, imprimantes, scanners, tablettes ; chaque écran passe à sa meilleure fréquence.
- **Sans entretien** : mises à jour automatiques signées, retour à la version précédente en cas de problème.
- **Rien d'inutile** : sept applications au départ, le reste se choisit en un clic.

## Installer

1. Télécharger [TippOS-installation.iso](https://github.com/tippo-x/tippos/releases/tag/iso) (1,2 Go) et l'écrire sur une clé USB avec Fedora Media Writer ou Rufus.
2. Démarrer sur la clé, choisir la langue, **le bon disque** (il sera effacé) et son compte.
3. Redémarrer. Si Secure Boot est activé, un écran bleu s'affiche une fois : « Enroll MOK », « Continue », « Yes », mot de passe `tippos`. TippOS est téléchargé pendant l'installation : il est donc à jour dès le premier jour, mais une connexion Internet est nécessaire.

Déjà sur Bazzite ou une autre Fedora atomique ? `sudo bootc switch ghcr.io/tippo-x/tippos:latest`, puis redémarrer. L'ancien bureau est rangé dans `~/.config/avant-tippos-…`.

## Vérifier la signature d'une image

```bash
cosign verify --key cosign.pub ghcr.io/tippo-x/tippos
```

## Construit avec

[Bazzite](https://github.com/ublue-os/bazzite) et [Universal Blue](https://universal-blue.org), [KDE Plasma](https://kde.org), [kwin-effects-glass](https://github.com/4v3ngR/kwin-effects-glass) (GPL-3.0), [Darkly](https://github.com/Bali10050/Darkly) (GPL-2.0+), [Colloid](https://github.com/vinceliuice/Colloid-icon-theme) (GPL-3.0), [Inter](https://rsms.me/inter/) (OFL), [Fcitx5](https://fcitx-im.org) et [Mozc](https://github.com/google/mozc).
Projet indépendant, sans lien avec Apple, Microsoft ou Bazzite.

Licence : Apache-2.0 pour la recette (voir `LICENSE`) ; les composants gardent leur propre licence.

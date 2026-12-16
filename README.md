<p align="center"><img src="site/images/logo.svg" width="96" alt=""></p>
<h1 align="center">TippOS</h1>
<p align="center">Un Linux de bureau gratuit, prêt pour le web, les jeux et le japonais.</p>
<p align="center"><b>Français</b> · <a href="README.en.md">English</a> · <a href="README.ja.md">日本語</a></p>
<p align="center"><a href="https://github.com/tippo-x/tippos/releases/tag/iso"><b>Télécharger TippOS</b></a> · <a href="#installer">Installer</a> · <a href="#où-en-est-le-projet">Où en est le projet</a></p>

![Le bureau TippOS : barre fine en haut, Dock flottant en bas, fenêtre de bienvenue au centre](site/images/bureau.webp)

TippOS s'installe seul sur le PC, sans Windows à côté ni compte en ligne. Il s'appuie sur [Bazzite](https://github.com/ublue-os/bazzite), un Linux pensé pour le jeu.

> [!NOTE]
> Le projet est jeune et a surtout été essayé en machine virtuelle. Lis [où il en est](#où-en-est-le-projet) avant de l'installer.

## Ce que tu y trouves

**Une interface de verre.** Une barre fine en haut, un Dock flottant en bas, des menus translucides. Thème clair, sombre ou automatique. Si tu préfères une seule barre des tâches, c'est un bouton dans l'assistant de bienvenue.

**Des raccourcis familiers.** `Win+E` ouvre les fichiers, `Win+V` l'historique du presse-papiers, `Win+Maj+S` fait une capture d'écran, `Win+A` ouvre le centre de contrôle.

**Le japonais prêt à l'emploi.** Au premier démarrage, tu appuies sur la touche à droite de la barre d'espace. Si c'est 変換, TippOS règle le clavier japonais et la saisie (Mozc). `変換`, `無変換`, `半角/全角` et `Win+Espace` font ce que tu attends. Le coréen est prévu aussi.

**Les jeux et les programmes .exe.**

| | |
|---|---|
| Steam | déjà installé |
| Battle.net | avec Faugus, déjà installé |
| Epic, GOG | avec Heroic, à cocher dans l'assistant de bienvenue |
| `.exe`, `.msi` | d'un double-clic |

Certains programmes refusent de s'ouvrir, et certains jeux en ligne bloquent Linux à cause de leur système anti-triche.

**Des mises à jour sans y penser.** Elles se téléchargent en arrière-plan, et celles qui ne portent pas la signature de TippOS sont refusées. Elles s'activent au redémarrage. La version d'avant reste sur le disque, et tu peux la choisir au démarrage.

**Peu de choses au départ.** Sept applis : Firefox, images, PDF, calculatrice, vidéo, programmes Windows, AppImage. Le reste s'ajoute depuis la boutique.

<p align="center"><img src="site/images/menu.webp" width="46%" alt="Le menu Démarrer en thème clair"> <img src="site/images/japonais.webp" width="51%" alt="Un clavier japonais reconnu, et les propositions de conversion de « nihongo »"></p>

## Trois images, selon la carte graphique

L'installateur regarde ta carte et prend la bonne.

| Carte graphique | Image |
|---|---|
| NVIDIA GTX 16, RTX et suivantes | `tippos` |
| NVIDIA GTX 900 et 1000 | `tippos-nvidia-ancien` |
| AMD et Intel | `tippos-amd` |

## Où en est le projet

TippOS a tourné sur peu de matériels différents. Attends-toi à des défauts. Mieux vaut l'essayer sur un PC ou un disque de rechange.

**Essayé en machine virtuelle**
- installation complète, puis premier démarrage ;
- détection du clavier et saisie du japonais ;
- un petit programme `.exe` ouvert d'un double-clic ;
- une mise à jour signée, d'une version à la suivante.

**Pas encore éprouvé**
- les vraies cartes graphiques, NVIDIA en particulier ;
- le son, le Bluetooth, plusieurs écrans ;
- les jeux, et l'installation de Battle.net ;
- les PC portables : batterie, mise en veille.

**Défaut connu** : à la première session, le clavier peut passer en disposition américaine. L'assistant de bienvenue permet de le corriger.

Tu l'as essayé ? [Raconte ce qui marche et ce qui casse](https://github.com/tippo-x/tippos/issues), avec le modèle de ta carte graphique.

### Bientôt

En préparation, sans date. Rien de cela n'est dans la version à télécharger.

- Dock avec effet de loupe
- Connexion par code PIN
- Connexion par le visage, avec une caméra infrarouge
- Chrome comme navigateur par défaut

## Installer

Il te faut un PC 64 bits (x86), un disque d'au moins 60 Go, une clé USB de 2 Go ou plus et une connexion Internet.

> [!WARNING]
> Le disque choisi est entièrement effacé. Copie tes fichiers ailleurs avant de commencer. Les autres disques ne sont pas modifiés.

1. Télécharge [TippOS-installation.iso](https://github.com/tippo-x/tippos/releases/tag/iso), environ 1,3 Go.
2. Écris-la sur la clé USB avec Fedora Media Writer ou Rufus. La clé sera effacée.
3. Démarre sur la clé. Choisis ta langue, ton clavier, le disque et ton compte.
4. Laisse TippOS s'installer, puis redémarre. Le système est téléchargé à ce moment-là (4 à 5 Go), il est donc à jour dès le départ.

<!-- À COMPLÉTER : Secure Boot. Le déroulement est en train de changer ; décrire ici ce que la personne verra au premier redémarrage. -->

![Premier écran de l'installateur : choix de la langue parmi six grandes cartes](site/images/installateur.webp)

<details>
<summary>J'ai déjà Bazzite ou une autre Fedora atomique</summary>

```bash
sudo bootc switch ghcr.io/tippo-x/tippos:latest
```

Choisis l'image de ta carte graphique dans le tableau plus haut, puis redémarre. Ton ancien bureau est rangé dans `~/.config/avant-tippos-…`.
</details>

<details>
<summary>Vérifier la signature d'une image</summary>

```bash
cosign verify --key cosign.pub ghcr.io/tippo-x/tippos
```

La clé publique, `cosign.pub`, est dans ce dépôt.
</details>

## Construit avec

[Bazzite](https://github.com/ublue-os/bazzite) et [Universal Blue](https://universal-blue.org), [KDE Plasma](https://kde.org), [kwin-effects-glass](https://github.com/4v3ngR/kwin-effects-glass) (GPL-3.0), [Darkly](https://github.com/Bali10050/Darkly) (GPL-2.0+), [Colloid](https://github.com/vinceliuice/Colloid-icon-theme) (GPL-3.0), [Inter](https://rsms.me/inter/) (OFL), [Fcitx5](https://fcitx-im.org) et [Mozc](https://github.com/google/mozc).

La recette est sous licence Apache 2.0 (voir `LICENSE`). Chaque composant garde la sienne. Projet indépendant ; les marques citées appartiennent à leurs propriétaires.

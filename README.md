<p align="center"><img src="site/images/logo.svg" width="96" alt=""></p>
<h1 align="center">TippOS</h1>
<p align="center">Un Linux de bureau gratuit, prêt pour le web, les jeux et le japonais.</p>
<p align="center"><b>Français</b> · <a href="README.en.md">English</a> · <a href="README.ja.md">日本語</a></p>
<p align="center"><a href="https://github.com/tippo-x/tippos/releases/tag/iso"><b>Télécharger TippOS</b></a> · <a href="#installer">Installer</a> · <a href="#où-en-est-le-projet">Où en est le projet</a></p>

![Le bureau TippOS : barre fine en haut, Dock flottant en bas, fenêtre de bienvenue au centre](site/images/bureau.webp)

TippOS s'installe seul sur le PC, sans Windows à côté ni compte en ligne. Il s'appuie sur [Bazzite](https://github.com/ublue-os/bazzite), un Linux pensé pour le jeu.

> [!NOTE]
> Le projet est jeune, fait par une seule personne avec l'aide d'une IA, et a surtout été essayé en machine virtuelle. Lis [où il en est](#où-en-est-le-projet) avant de l'installer.

## Nouveau dans la 1.6 : la finition

Aucune nouvelle fonction. Chaque écran a été redessiné, du démarrage à l'extinction.

- **Une seule famille d'écrans.** Installateur, connexion, verrouillage, bureau, menus, Réglages, Fichiers, applis TippOS : même verre, mêmes arrondis, même police, mêmes boutons. Le mode clair est aussi soigné que le sombre.
- **Des icônes cohérentes** pour les applis, les réglages, les dossiers et les menus.
- **Un démarrage sans à-coups.** Le logo reste affiché, puis le bureau apparaît complet. La connexion n'attend plus Internet ni les services inutiles.
- **Un calendrier** dans la barre du haut, avec les jours fériés.
- **Des textes plus courts**, plus lisibles, et des réglages accessibles au clavier.

## Nouveau dans les versions 1.3 à 1.5

Des applis faites pour TippOS, qui s'ouvrent depuis le menu et parlent français, anglais et japonais. Elles ont surtout été essayées en machine virtuelle.

<p align="center"><img src="site/images/recherche.webp" width="48%" alt="Le menu de TippOS pendant une recherche : le mot « son » donne le réglage Son, des applis et des actions"> <img src="site/images/aide.webp" width="48%" alt="L'appli Aide : cinq gestes à essayer, une barre de recherche et trois onglets"></p>

- **Ranger les fenêtres** (Win+Z), **Sauvegarde** sur un disque externe avec historique, **Atelier** pour coder et utiliser l'IA, **Mon PC** pour vérifier la machine (1.5).
- **Recherche du menu.** Appuie sur `Win` et écris : applis, réglages, fichiers, mais aussi un calcul, une conversion d'unités, l'heure, des actions (éteindre, redémarrer, mode sombre) et, à défaut, une recherche sur le web. Tout se fait au clavier ; les actions se trouvent aussi en japonais.
- **Jeux.** L'appli Jeux réunit Steam, Epic Games, GOG et Battle.net : tu cliques sur Installer. Elle affiche aussi les performances en jeu (images par seconde, température, charge) et tes manettes.
- **Confort.** Taille du texte et du curseur, couleurs pour les daltoniens, animations réduites, police plus lisible, loupe, lecteur d'écran. Chaque réglage s'applique tout de suite.
- **Aide hors ligne** (`Win+F1`). Cinq gestes à essayer, des « comment faire » et tous les raccourcis.
- **Copier le texte de l'écran** (`Win+Maj+T`). Entoure une zone : le texte lu va dans le presse-papiers (français, anglais, japonais). La lecture n'est pas parfaite, relis-la.
- **Versions de TippOS.** Un clic sur « Revenir à celle-ci », une confirmation, et la version d'avant démarre au prochain redémarrage. Tes fichiers ne bougent pas.
- **Centre de contrôle** (`Win+A`) : réseau, Bluetooth, mode sombre, luminosité, son, et un bouton Performances.
- **Quatre nouveaux fonds d'écran** : Braise, Encre et papier, Graphite, Lagon.
- **Un installateur qui reprend** : si Internet se coupe pendant le téléchargement, il attend et reprend sans perdre ce qui est déjà reçu.

<p align="center"><img src="site/images/confort.webp" width="32%" alt="La fenêtre Confort : taille du texte, curseur et couleurs pour les daltoniens"> <img src="site/images/versions.webp" width="32%" alt="L'appli Versions de TippOS avec le bouton « Revenir à celle-ci »"> <img src="site/images/installateur-coupure.webp" width="32%" alt="L'installateur après une coupure d'Internet : « Connexion coupée. L'installation reprend dès qu'elle revient. »"></p>

## Ce que tu y trouves

**Une interface de verre.** Une barre fine en haut, un Dock flottant en bas, des menus translucides. Les icônes du Dock grossissent sous la souris et rebondissent au lancement. Thème clair, sombre ou automatique. Si tu préfères une seule barre des tâches, c'est un bouton dans l'assistant de bienvenue.

**Des raccourcis familiers.** `Win+E` ouvre les fichiers, `Win+V` l'historique du presse-papiers, `Win+Maj+S` fait une capture d'écran, `Win+A` ouvre le centre de contrôle.

**Le japonais prêt à l'emploi.** Dans l'installateur, tu appuies sur la touche à droite de la barre d'espace. Si c'est 変換, TippOS règle le clavier japonais et la saisie (Mozc). `変換`, `無変換`, `半角/全角` et `Win+Espace` font ce que tu attends. Les kanji gardent leur forme japonaise, même si le système est en français ou en anglais. Le coréen est prévu aussi.

**Les jeux et les programmes .exe.**

| | |
|---|---|
| Steam | déjà installé |
| Battle.net | avec Faugus et l'installateur de Blizzard, depuis l'appli Jeux |
| Epic, GOG | avec Heroic, installé d'un clic depuis l'appli Jeux |
| `.exe`, `.msi` | d'un double-clic |

Certains programmes refusent de s'ouvrir, et certains jeux en ligne bloquent Linux à cause de leur système anti-triche : vérifie ton jeu avant.

**La connexion à ton goût.** Mot de passe, code PIN ou ouverture directe, dans « Options de connexion ». Le PIN sert seulement à ouvrir la session. Avec l'ouverture directe, toute personne qui allume le PC y entre.

**Des mises à jour sans y penser.** Elles se téléchargent en arrière-plan, et celles qui ne portent pas la signature de TippOS sont refusées. Elles s'activent au redémarrage. La version d'avant reste sur le disque : pour y revenir, ouvre « Versions de TippOS », ou appuie sur `Échap` ou `Maj` au tout début du démarrage, puis choisis-la.

**Peu de choses au départ.** Sept applis : Chrome, images, PDF, calculatrice, vidéo, programmes Windows, AppImage. Au premier lancement de Chrome, Google demande d'accepter ses conditions. Le reste, Firefox compris, est dans la boutique.

<p align="center"><img src="site/images/dock.webp" width="60%" alt="Le Dock de près : sous la souris, l'icône Fichiers est plus grande que les autres"></p>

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
- détection du clavier et saisie du japonais, y compris dans Chromium, le moteur de Chrome ;
- le Dock animé ;
- connexion par mot de passe, par PIN et directe ;
- un petit programme `.exe` ouvert d'un double-clic ;
- une mise à jour signée, d'une version à la suivante.

**Pas encore éprouvé**
- les vraies cartes graphiques, NVIDIA en particulier ;
- le son, le Bluetooth, plusieurs écrans ;
- les jeux, et l'installation de Battle.net ;
- la connexion par le visage, avec une caméra infrarouge, et par empreinte ;
- les PC portables : batterie, mise en veille.

Tu l'as essayé ? [Raconte ce qui marche et ce qui casse](https://github.com/tippo-x/tippos/issues), avec le modèle de ta carte graphique.

## Installer

Il te faut un PC 64 bits (x86), un disque d'au moins 60 Go, une clé USB de 2 Go ou plus et une connexion Internet.

> [!WARNING]
> Le disque choisi est entièrement effacé. Copie tes fichiers ailleurs avant de commencer. Les autres disques ne sont pas modifiés.

1. Télécharge [TippOS-installation.iso](https://github.com/tippo-x/tippos/releases/tag/iso), environ 1,3 Go.
2. Écris-la sur la clé USB avec Fedora Media Writer ou Rufus. La clé sera effacée.
3. Démarre sur la clé. Choisis ta langue, ton clavier, le disque et ton compte.
4. Laisse TippOS s'installer, puis redémarre. Le système est téléchargé à ce moment-là (4 à 5 Go), il est donc à jour dès le départ.

**Secure Boot.** S'il est activé, l'installateur te le dit et ouvre les réglages du PC pour que tu le désactives. L'installation reprend ensuite.

<!-- À AJOUTER ici quand ce sera publié et essayé : démarrer avec Secure Boot activé sur AMD et Intel. Ne rien promettre avant. -->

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

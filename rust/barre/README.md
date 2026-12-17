# tippos-barre : la barre du haut et le Dock en Rust (prototype)

Ce programme n'est pas dans l'image. Il sert à répondre à une question : remplacer la barre et le Dock de plasmashell ferait-il vraiment gagner de la mémoire ?

Il fait : barre de 34 px, nom de la fenêtre active, date et heure dans la langue du système, Dock flottant, icônes épinglées du thème TippOS, applis ouvertes, lancement, activation et rangement des fenêtres, loupe au survol, thèmes clair et sombre, échelles fractionnaires, flou et ombres de KWin.

## Mesures

À VENIR

## Choix de la bibliothèque

Retenu : **wayland-client** (le socle de smithay-client-toolkit), **tiny-skia** et **resvg** pour le dessin, **swash** pour le texte. Dessin par le processeur dans la mémoire partagée avec KWin.

| | wayland-client + tiny-skia | iced 0.14 + iced_layershell 0.19 | Slint 1.19 |
|---|---|---|---|
| Barre collée au bord (layer-shell) | direct | oui, par un projet tiers | non : fenêtres ordinaires (winit) seulement |
| Protocoles de KWin (fenêtres, flou, ombre) | direct | à ajouter à côté | à ajouter à côté |
| Pilote graphique chargé | aucun | wgpu par défaut, tiny-skia en option | OpenGL ou Skia par défaut, logiciel en option |
| Lecteur d'écran (AccessKit) | à brancher soi-même | absent des dépendances | fourni |
| Licence | MIT, Apache 2.0, BSD | MIT | GPL 3, gratuite sous conditions ou payante |

- **Mémoire** : ouvrir OpenGL charge Mesa dans le programme. Deux petites surfaces qui changent une fois par minute n'en ont pas besoin.
- **Repos** : le programme dort jusqu'à un message de KWin ou à la minute suivante. Il n'a aucune boucle d'animation à arrêter.
- **Texte** : swash applique la graisse exacte de Google Sans Flex et les chiffres de même largeur. Les autres écritures passent par la police que fontconfig désigne, demandée une seule fois.
- **Échelle** : chaque image est redessinée à la taille réelle en pixels (`fractional-scale-v1`), rien n'est agrandi après coup.
- **smithay-client-toolkit** lui-même n'est pas utilisé : il simplifie surtout le clavier, les écrans et les fenêtres ordinaires. Il deviendrait utile pour plusieurs écrans et le clavier.
- Versions exactes dans `Cargo.toml`, tout le reste dans `Cargo.lock`.

## Ce qui manque pour remplacer la barre de KDE

| Manque | Difficulté |
|---|---|
| Zone d'icônes : réseau, son, batterie, icônes des applis (StatusNotifierItem) et leurs menus | Élevée : D-Bus, et chaque panneau KDE (réseau, son, Bluetooth) est à refaire ou à garder dans plasmashell |
| Centre de contrôle, calendrier, menu du T, menu des applis | Élevée : ce sont eux qui pèsent le plus à refaire ; tant qu'ils restent en QML, plasmashell reste |
| Lecteur d'écran | Moyenne : AccessKit à brancher, arbre des boutons à décrire, focus à gérer |
| Clavier : Win+1 à 9, flèches, Entrée, Échap | Moyenne |
| Aperçus des fenêtres au survol | Élevée : images en direct par PipeWire et OpenGL, donc de la mémoire en plus |
| Glisser : réordonner, épingler, déposer un fichier sur une icône | Moyenne à élevée |
| Clic droit : épingler, fermer, actions de l'appli, fichiers récents | Moyenne |
| Plusieurs fenêtres d'une même appli : choix dans une liste | Moyenne (aujourd'hui : la suivante passe devant) |
| Plusieurs écrans, écran branché ou débranché | Moyenne |
| Bureaux virtuels et activités : ne montrer que les fenêtres du bureau en cours | Facile |
| Rebond au lancement, pastilles et progression, son en cours, demande d'attention | Facile à moyenne |
| Infobulles, survol de l'heure et du logo, molette | Facile |
| Changement de thème, de langue ou d'épingles sans relance | Facile |
| Grand texte de « Confort », contraste élevé, animations réduites | Facile à moyenne |
| Écriture de droite à gauche, émojis en couleur dans les titres | Moyenne |
| Barre masquée en plein écran, barre à la Windows (disposition en bas) | Moyenne |

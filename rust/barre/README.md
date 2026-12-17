# tippos-barre : la barre du haut et le Dock en Rust (prototype)

Ce programme n'est pas dans l'image. Il sert à répondre à une question : remplacer la barre et le Dock de plasmashell ferait-il vraiment gagner de la mémoire ?

Il fait : barre de 34 px, nom de la fenêtre active, date et heure dans la langue du système, Dock flottant, icônes épinglées du thème TippOS, applis ouvertes, lancement, activation et rangement des fenêtres, loupe au survol, thèmes clair et sombre, échelles fractionnaires, flou et ombres de KWin.

## Mesures

Même machine virtuelle (4 cœurs, 8 Go, **sans carte graphique**), même session, trois passages, valeur médiane. Mémoire = PSS. « En plus » : par rapport à plasmashell sans barre ni Dock.

| Disposition | plasmashell | en plus | programme Rust | mémoire du système en plus |
|---|---|---|---|---|
| sans barre ni Dock | 177,3 Mo | | | |
| barre seule | 302,4 Mo | 125,1 Mo | | 85 Mo |
| Dock seul | 249,3 Mo | 72,1 Mo | | 66 Mo |
| barre et Dock, comme aujourd'hui | 343,1 Mo | 165,8 Mo | | 122 Mo |
| barre et Dock réduits à ce que fait le prototype | 278,1 Mo | 100,8 Mo | | 90 Mo |
| **prototype** | 184,2 Mo | 6,9 Mo | **4,0 Mo** | 7 Mo |
| prototype relié à AccessKit | 179,9 Mo | 2,6 Mo | 5,8 Mo | 7 Mo |

| | KDE, barre et Dock complets | Prototype |
|---|---|---|
| Processeur au repos | 0,02 % | 0,00 % |
| Réveils par minute au repos | 50 | 3 |
| Processeur pendant la loupe : programme, KWin | 11,3 %, 35,4 % | 3,4 %, 38,6 % |
| De la demande à l'image complète | 1,93 s | 0,09 s |
| Taille du programme | | 3,1 Mo (5,3 Mo avec AccessKit) |

À lire avec prudence :
- plasmashell charge aussi le fond d'écran et tout le bureau : 1,93 s n'est pas le temps de la barre seule.
- La disposition réduite de KDE garde des fonctions absentes ici : menu du T, calendrier, infobulles, aperçus, clic droit.
- Les parts ne s'additionnent pas : retirer seulement le Dock de la disposition actuelle rend 41 Mo, pas 72. Le reste est un socle commun à la barre.
- L'écran s'assombrissait tout seul pendant certains relevés. La mémoire n'en dépend pas ; le processeur de KWin pendant la loupe, peut-être un peu.
- Rien n'a été mesuré avec une vraie carte graphique.
- AccessKit : la liaison seule, sans l'arbre des boutons. Elle réveille le programme 123 fois par minute, à corriger.

Image comparée à celle de KDE dans la même session : écart moyen de 1,0 sur 255 pour le Dock, 1,2 à 1,5 à gauche de la barre, en sombre et en clair. Restent le contour des icônes, plus net ici, et le placement des lettres au quart de pixel.

## Choix de la bibliothèque

Retenu : **wayland-client** (le socle de smithay-client-toolkit), **tiny-skia** et **resvg** pour le dessin, **swash** pour le texte. Dessin par le processeur dans la mémoire partagée avec KWin.

| | wayland-client + tiny-skia | iced 0.14 + iced_layershell 0.19 | Slint 1.19 |
|---|---|---|---|
| Barre collée au bord (layer-shell) | direct | oui, par un projet tiers | aucun des moteurs fournis (winit, Qt, linuxkms) |
| Protocoles de KWin (fenêtres, flou, ombre) | direct | à ajouter à côté | à ajouter à côté |
| Pilote graphique chargé | aucun | wgpu par défaut, tiny-skia en option | OpenGL ou Skia par défaut, logiciel en option |
| Lecteur d'écran (AccessKit) | à brancher soi-même | absent d'iced 0.14 | fourni |
| Licence | permissives (MIT, Apache 2.0, BSD) | MIT | GPL 3, gratuite sous conditions ou payante |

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

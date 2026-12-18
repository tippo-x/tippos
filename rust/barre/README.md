# tippos-barre : la barre du haut et le Dock en Rust (prototype)

Ce programme n'est pas dans l'image. Il sert à répondre à une question : remplacer la barre et le Dock de plasmashell ferait-il vraiment gagner de la mémoire ?

Il fait : (voir aussi « Zone d'icônes » plus bas) barre de 34 px, nom de la fenêtre active, date et heure dans la langue du système, Dock flottant, icônes épinglées du thème TippOS, applis ouvertes, lancement, activation et rangement des fenêtres, loupe au survol, thèmes clair et sombre, échelles fractionnaires, flou et ombres de KWin.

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
| Panneaux de la zone d'icônes (réseau, son, batterie, Bluetooth) | Élevée : chaque panneau KDE est à refaire ou à garder dans plasmashell ; le clic ouvre pour l'instant la page de réglages (`kcmshell6`) |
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

## Zone d'icônes (branche rust-zone)

Fait, vérifié dans la vraie session (captures et journaux du banc) :
- **Hôte StatusNotifierItem** (zbus 5.19, déjà dans l'arbre par AccessKit) : s'inscrit auprès de `org.kde.StatusNotifierWatcher`, lit les icônes (nom de thème, dossier `IconThemePath`, ou pixmap ARGB), l'état (Passive sous la flèche, Active, NeedsAttention), suit `NewIcon`, `NewStatus`… et les départs de l'appli. Clic gauche : `Activate` (journal de l'appli d'essai : `Activate(1569,34)`) ; clic du milieu : `SecondaryActivate` ; molette : `Scroll` ; clic droit : menu.
- **Menu dbusmenu** : une fenêtre `xdg_popup` posée sur la barre avec le flou et l'ombre de KWin ; entrées, séparateurs, désactivées, soulignement du clavier retiré. Le choix envoie `Event(id, "clicked")` (journal : `entrée 1 « clicked »`). Sans menu dbusmenu : `ContextMenu`.
- **Flèche** : liste des icônes passives, un clic les active.
- **Icônes système** à droite : batterie (UPower, bus du système), réseau (NetworkManager : filaire, Wi-Fi par force, déconnecté), son (`pactl subscribe`, volume et muet ; molette ±5 %, clic du milieu : muet), flèche, bouton de contrôle. Un clic gauche ouvre la page de réglages `kcmshell6` correspondante, pas le panneau de plasmashell.
- Aucun `unsafe` ajouté ; le fil principal ne dort que sur KWin, la minute et une paire de sockets réveillée par les deux fils D-Bus et le fil `pactl`.
- Banc : `essai/session.py` lance `sni_essai` (trois fausses applis : pixmap, icône de thème, une passive ; une avec menu), compare la zone à KDE (`zone-*.png` : KDE, Rust, différence ×4 ; `ecarts.txt`) en sombre, clair, 1,25 et 1,5, et clique dans la barre Rust (`menu-rust.png`, `fleche-rust.png`).

Écarts mesurés avec KDE (première session, avant la correction du bus du système et du bouton de contrôle) : 17,4 à 19,1 sur 255 sur la zone. Ce n'est pas « au pixel près ». Causes vues : l'heure de la barre Rust est 8 px plus large que celle de KDE pour « ven. 18 déc. » (code existant) et la zone est calée sur son bord gauche, donc toutes les icônes sont décalées de 14 px ; le bouton de contrôle était trop grand (corrigé à 16 px) ; les pixmaps sont réduits autrement par Plasma.

Mesures (même méthode : médiane de 3, PSS, avec les trois fausses applis actives des deux côtés) : lancées dans la session `rust-zone` du banc, tableau dans l'artefact `session`, fichier `mesures.md`. **Pas encore reportées ici** : la règle des trois fois moins de mémoire n'est donc pas tranchée par ce document. Le Rust compte aussi le processus `pactl subscribe` (colonne « barre Rust »).

Reste à faire / non prouvé :
- Observateur `StatusNotifierWatcher` à fournir nous-mêmes quand plasmashell est parti (aujourd'hui on s'inscrit auprès du sien) ; sous-menus (la flèche `›` est dessinée, le clic ne fait rien) ; infobulles (lues, non affichées) ; Échap et clavier dans le menu ; Wi-Fi : la force n'est relue qu'à un changement d'état de NetworkManager ; icônes d'applis avec `IconThemePath` et Steam, Discord, KDE Connect réels non essayés ; pas de batterie dans la machine d'essai (code non exercé) ; clics des panneaux réseau, son, batterie : pages de réglages, pas de panneau.

## Branche rust-zone2 : réveils, rendu, observateur, sous-menus, infobulles

Même banc, médiane de 3 (run 50216082191, artefact « session »). « Avant » : run 50205324407.

| | Avant | Après |
|---|---|---|
| Mémoire du programme (PSS) | 7,7 Mo (pactl compris) | 6,2 à 6,6 Mo, `pactl` encore lancé (repli, voir plus bas) |
| Mémoire de plasmashell en plus, mêmes fonctions | +101,5 Mo | +98,5 Mo |
| Réveils par minute, programme | 126 | **126 (non résolu)** ; KDE, mêmes fonctions : 31 à 34 |
| Écart de rendu de la zone, sombre 100 % | 17,2 / 255 | **1,10** |
| Écart, clair 100 % | 18,9 | **2,24** |
| Écart, 125 % puis 150 % | 19,4 puis 17,6 | 6,34 puis 5,51 (2,72 puis 4,32 après le meilleur décalage d'un pixel) |
| Écart, japonais | non mesuré | non mesuré (capture seule, pas de référence KDE) |

La « part en plus » de plasmashell n'a pas été remesurée par rapport à « sans barre ni Dock » (non rejoué pour tenir dans le temps) : on garde 195,9 Mo du banc précédent comme base. Les valeurs de plasmashell sans barre varient d'un tour à l'autre (161 à 203 Mo).

### Rendu
- Cause trouvée par mesure sur les captures : KDE ne met les chiffres de même largeur (`tnum`) que dans l'heure, pas dans la date. Avec `tnum` partout, « ven. 18 déc. » mesurait 85,4 px au lieu de 76,1 (HarfBuzz, Google Sans Flex, graisse 600, 14 px). KDE laisse aussi 1 px de plus entre la date et l'heure.
- Les icônes sont posées au même pixel que KDE à 100 % (positions relevées sur les captures). À 125 et 150 % il reste un demi à un pixel d'écart selon l'icône (arrondi au pixel physique différent) : non corrigé.

### Réveils : pas résolu, ce qui est prouvé
- Un fil nommé `blocking-1` (le réservoir de fils de la bibliothèque `blocking`, utilisé par zbus) fait 2 réveils par seconde, sur un `futex` à échéance de 500 ms. Le fil principal, les fils D-Bus et `zone-son` ne se réveillent pas au repos (3 réveils en 30 s au total pour eux).
- Couper la zone, le bus du système ou le son à tour de rôle (`TIPPOS_SANS=`) ne change rien : 66, 63, 60 puis 59 réveils en 30 s. Mais l'essai « tout coupé » crée encore une connexion `Connection::system()` avant de la jeter : il n'a donc pas prouvé qu'une connexion zbus est nécessaire. Le prototype d'origine sans zbus faisait 3 réveils par minute ; la liaison AccessKit (qui utilise zbus) 123.
- Piste suivante, non essayée : n'ouvrir aucune connexion zbus au repos (ouvrir à la demande), ou parler D-Bus sans zbus.

### Observateur, sous-menus, infobulles
- `StatusNotifierWatcher` maison dans `zone.rs` : pris avec `DoNotQueue` quand le nom est libre, repris quand son propriétaire part. **Non prouvé** : au banc, `kded6` n'a pas de module `statusnotifierwatcher` chargé (module « smart » seulement dans la liste vue) : le nom reste à Plasma, donc le code d'observateur n'a pas été exercé. Il compile.
- Sous-menus dbusmenu (survol d'une ligne `›`, fenêtre `xdg_popup` fille) et infobulles (500 ms de survol, texte de l'appli ou état du réseau, du son, de la batterie) : écrits et compilés ; les captures `sous-menu-rust.png` et `bulle-rust.png` du banc n'ont pas été regardées par l'auteur de la branche.
- Volume par le protocole natif de PulseAudio (`son.rs`) : le banc montre une connexion qui aboutit mais dont la réponse « informations de sortie » n'est pas comprise (journal : `son : None`). Le code rend alors la main à `pactl` (correctif ajouté après ce banc, non rejoué).

## Branche rust-zone3 : réveils corrigés, son natif, observateur sans plasmashell

Même banc, médiane de 3 (run 50228557743, artefact « session »). « Avant » : tableau de rust-zone2 plus haut.

| | Avant (rust-zone2) | Après |
|---|---|---|
| Réveils par minute, programme Rust | 126 | **5** (5, 5, 13) ; KDE, mêmes fonctions : 34 (34, 35, 32) |
| Réveils en 30 s au banc par fil | `blocking-1` : 60 | 2 (un fil tokio, `zone-dbus`) ; 0 avec D-Bus coupé |
| Mémoire du programme (PSS) | 6,2 à 6,6 Mo, `pactl` en plus | **6,7 Mo**, aucun processus fils |
| plasmashell en plus, mêmes fonctions | +98,5 à +101,5 Mo | +100,8 Mo (KDE) contre +4,2 Mo (reste de plasmashell sans barre) |
| Écart de rendu de la zone, sombre 100 % | 1,10 / 255 | 1,11 |
| Écart, clair 100 % | 2,24 | 2,25 |
| Écart, 125 % | 6,34 (2,72 après le meilleur décalage) | 6,39 (3,01 après décalage) |
| Écart, 150 % | 5,51 (4,32) | 5,52 (4,31) |
| Volume natif (`son : None`) | non compris | lu, suivi et réglé (voir plus bas) |

### Réveils : cause et correction
- Cause : zbus avec `async-io` (par défaut) tire la bibliothèque `blocking`, dont un fil `blocking-1` se réveillait 2 fois par seconde. Correction : `zbus` avec `default-features = false, features = ["tokio", "blocking-api"]`. `blocking`, `async-io`, `async-executor` et `async-process` ne sont plus dans l'arbre normal (restent seulement derrière la fonction `acces`, AccessKit).
- Avec l'exécuteur tokio, un appel zbus qui lance une tâche hors d'un contexte tokio panique (« no reactor running »). `src/exec.rs` donne à chaque fil qui touche zbus un contexte tokio à **un seul fil de travail**, sans minuterie. zbus garde en plus son propre exécuteur interne (quatre fils de travail endormis chez nous, pour `block_on`) : à réduire si le nombre de fils gêne.
- Preuve hors machine virtuelle : `essai/rapide.sh` (job `rapide`) compte les changements de contexte par fil d'une connexion zbus au repos : 0 réveil en 60 s. Preuve au banc : tableau ci-dessus. La mesure « 13 » du troisième tour est un tour plus bruyant (KWin en même temps à 607), non expliquée.

### Son natif
- Cause de `son : None` : dans la réponse « informations de sortie », le rang (u32) vient **avant** le nom, pas après (relevé sur un vrai PipeWire 1.6.2 ; le journal garde l'octet par octet si une réponse n'est plus comprise, `TIPPOS_JOURNAL=1`).
- Plus de `pactl` du tout (ni lecture, ni écoute, ni réglage). Si le serveur de son part, reconnexion avec attente de 5 à 60 s.
- Prouvé contre un vrai PipeWire (job `rapide`, sortie nulle) : lecture 40 %, puis les changements 25 %, muet, non muet, 35 % sont suivis ; le réglage natif (+10, bascule du muet, −5) est confirmé par `pactl get-sink-volume` ; 0 réveil en 20 s. Au banc de la vraie session : `son : Some((30, false))`, `Some((30, true))`, `Some((30, false))` après `pactl set-sink-volume/mute`.

### Observateur sans plasmashell
Prouvé : plasmashell arrêté, `tippos-barre` lancé prend `org.kde.StatusNotifierWatcher` (le nom passe de personne à `tippos-barre`), les trois fausses applis s'y réinscrivent et apparaissent dans la barre (capture `observateur-rust.png`), l'infobulle de l'appli s'affiche (`bulle-obs-rust.png`) et le menu dbusmenu s'ouvre (`menu-obs-rust.png`).

### Images : ce qui est vu et ce qui reste
- Menu, infobulle (appli et réseau), flèche : vus, corrects.
- **Sous-menu : non prouvé.** Les captures du banc visaient x = 1650, hors du menu (qui va de 1433 à 1632) : la souris n'a donc jamais survolé « Plus ». Coordonnées corrigées dans `session.py` (1530), non rejouées.
- **Icônes à 125 et 150 % : objectif (moins de 3/255) non atteint.** À 150 %, les six icônes de gauche sont à 1 px à gauche de KDE (décalage +1 : écart par icône 0,3 à 1,8 une fois recalées), les suivantes à 0. À 125 %, les écarts par icône restent de 3 à 18 : ce n'est pas qu'un décalage (taille d'icône arrondie : 27,5 px chez nous contre une autre valeur chez KDE, non tranché). Le banc imprime maintenant le décalage par icône (`ecarts.txt`).

## Branche rust-zone4 (PR #84) : état, mesures du banc à reporter ici

Fait et prouvé :
- **Fils de zbus** : `zbus::blocking` créait un exécuteur tokio caché (un fil par cœur : 4 fils endormis). La zone utilise maintenant l'API asynchrone de zbus, menée par `exec::bloquer` sur NOTRE exécuteur (1 fil de travail). `zbus` sans `blocking-api`. Job `rapide` : le programme d'essai D-Bus n'a plus que 3 fils (principal, `zbus-tokio`, `zone-dbus`), 0 réveil au repos.
- **Son natif** : liste des sorties, sortie par défaut et volume absolu, vérifiés contre un vrai PipeWire (`pactl` : sortie « autre » prise, volume 73 %).
- **Panneau du son en Rust** (`src/panneau.rs`) : curseur, sourdine, autres sorties, clair et sombre ; ouvert par un clic sur l'icône du son. Compilé ; **images et mesures non encore vues** (étape `panneau` du banc).
- **Échelles** : hauteur des icônes arrondie vers le bas (KDE : 7,5 donne 7) et ligne de base du texte 20·s+2 (22, 27, 32), relevées sur les captures de rust-zone3. Règle d'arrondi horizontale encore inconnue : balayage `TIPPOS_ZONE_ARRONDI` / `TIPPOS_ZONE_DEC` dans l'étape `echelles` du banc.
- **Mémoire** : le « +33 Mo » venait d'une constante périmée (1165 Mo, autre démarrage) dans `session.py`. Le banc mesure maintenant la base dans la même session ; étape `memoire` (5 tours, PSS par processus).

Pas encore prouvé : sous-menus (étape `sousmenu`), écarts à 125/150 %, mémoire corrigée, panneau. Résultats : artefact `session` du run 50236087493 (`echelles.txt`, `memoire.md`, `mesures.md`, `panneau-son-*.png`, `sous-menu-final-*.png`).

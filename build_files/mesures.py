"""Les mesures de TippOS : UNE définition des rayons, du verre et des liserés. Les programmes qui retouchent les sources l'importent ; les fichiers de réglages
(kwinrc, darklyrc) et le QML, qui ne savent pas lire ceci, sont comparés à ces valeurs par iso/tests/test_mesures.py à chaque fabrication."""
# Rayons, en pixels à 100 %
FENETRE = 20          # toutes les fenêtres : contenu, flou, liseré et ombre suivent le même arc
PANNEAU = 24          # panneaux de la barre, menu, Alt+Tab
BULLE = 20            # notifications, volume
MENU = 16             # menus contextuels, groupes de lignes
INFOBULLE = 12
DOCK = 22
# Verre d'une fenêtre : barre de titre et page portent la même teinte, sinon une bande se voit
VERRE = 80            # %
VUE = 88              # % : zone de fichiers, un peu plus dense
# Liseré d'une fenêtre
LISERE_SOMBRE = 0.18  # blanc
LISERE_CLAIR = 0.14   # encre
# Fichiers : flèches précédent / suivant (voile blanc ou encre sur le verre) et taille de la fenêtre à la première ouverture
NAV_FOND = 0.12       # bouton actif
NAV_FOND_INACTIF = 0.09
NAV_ICONE_INACTIF = 0.5   # opacité du dessin quand il n'y a rien où aller (Qt grisait à environ 0,3 : invisible sur le verre sombre)
FICHIERS_L = 920      # px à 100 % ; assez haute pour « Périphériques » en entier
FICHIERS_H = 700
# Panneaux de la barre
MARGE_PANNEAU = 20    # px : marge intérieure du presse-papiers, comme les autres panneaux

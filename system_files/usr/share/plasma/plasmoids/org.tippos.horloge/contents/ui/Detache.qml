// PANNEAU DÉTACHÉ DE LA BARRE : la méthode, à reprendre telle quelle dans les autres panneaux.
//
// Plasma ouvre le contenu d'un widget (fullRepresentation) dans une fenêtre à lui, PlasmaCore.AppletPopup, créée par
// CompactApplet.qml. On ne la déclare pas, mais on l'atteint : c'est la fenêtre où vit le contenu. Deux réglages suffisent :
//  1. margin : l'écart avec la barre. Plasma y met 0 quand la barre n'est pas flottante (panneau collé, coins du haut
//     carrés, trait de séparation). Dès que margin > 0, il rend lui-même les quatre coins, l'ombre entière, et retire le trait.
//  2. visualParent : le point sous lequel le panneau se centre. Plasma garde aussi « margin » pixels avec le bord de l'écran :
//     12 sous la barre donnerait donc 12 au bord. On lui donne un repère invisible, sans largeur, posé dans le bouton et
//     décalé juste ce qu'il faut pour que le panneau s'arrête à 14 px du bord.
// Rien à changer dans KDE ni dans KWin. Le fond (verre, rayon, liseré, ombre) reste celui du thème : dialogs/background.svg.
// Le contenu tient compte des marges de ce fond (leftPadding…) : la marge intérieure vaut toujours 20.
// À savoir : CompactApplet anime margin la première fois. Avec preloadFullRepresentation, c'est fini avant la première ouverture.
//
//   Detache { id: detache; contenu: racine.fullRepresentationItem; bouton: racine.compactRepresentationItem; largeur: 344 }
//   dans le contenu : Layout.preferredWidth: detache.largeurUtile   (et minimum = maximum = preferred, sinon Plasma garde une ancienne taille)
//   à l'ouverture (onExpandedChanged) : detache.placer()
import QtQuick
import QtQuick.Window

Item {
    id: d
    property Item contenu
    property Item bouton
    property int largeur: 344                  // largeur visible du panneau
    property int ecartBarre: 12
    property int ecartBord: 14
    // nul quand le widget est posé sur le bureau : il n'a alors pas de fenêtre à lui
    readonly property var fenetre: { const f = contenu ? contenu.Window.window : null; return f && f.popupDirection !== undefined ? f : null; }
    readonly property bool couchee: fenetre !== null && (fenetre.popupDirection === Qt.BottomEdge || fenetre.popupDirection === Qt.TopEdge)
    readonly property int margeG: fenetre ? fenetre.leftPadding : 0
    readonly property int margeD: fenetre ? fenetre.rightPadding : 0
    readonly property int margeH: fenetre ? fenetre.topPadding : 0
    readonly property int margeB: fenetre ? fenetre.bottomPadding : 0
    readonly property int largeurUtile: largeur - margeG - margeD

    Item { id: repere; parent: d.bouton; height: parent ? parent.height : 0 }
    Binding { target: d.fenetre; property: "margin"; value: d.ecartBarre; when: d.fenetre !== null }
    Binding { target: d.fenetre; property: "visualParent"; value: repere; when: d.couchee && d.bouton !== null }

    function placer() {
        const f = bouton ? bouton.Window.window : null;
        if (!f) return;
        const e = bouton.Screen, demi = largeur / 2;
        const milieu = bouton.mapToItem(null, bouton.width / 2, 0).x + f.x - e.virtualX;
        const voulu = Math.max(ecartBord + demi, Math.min(e.width - ecartBord - demi, milieu));
        repere.x = bouton.width / 2 + voulu - milieu;
    }
    Connections { target: d.bouton; function onWidthChanged() { Qt.callLater(d.placer); } }
    onFenetreChanged: Qt.callLater(placer)
}

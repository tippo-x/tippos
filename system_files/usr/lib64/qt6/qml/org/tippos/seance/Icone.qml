import QtQuick

// Dessin au trait de TippOS. Les petits dessins sont faits pour 20 px, les grands pour 26 px.
Image {
    property string nom
    property real taille: 20
    width: Math.round(taille * Commun.u / 2) * 2
    height: width
    source: nom ? Qt.resolvedUrl("icones/" + nom + ".svg") : ""
    sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
}

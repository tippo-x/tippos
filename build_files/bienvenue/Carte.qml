import QtQuick
// Cadre de verre ; `choisie` l’entoure de l’accent
Rectangle {
    property var pal
    property bool choisie: false
    property bool survol: false
    readonly property bool sombre: pal.texte.hslLightness > .5
    radius: 18
    color: choisie ? Qt.alpha("#5b7dff", sombre ? .20 : .13) : sombre ? Qt.alpha(pal.texte, survol ? .095 : .055) : Qt.alpha("white", survol ? .82 : .58)
    border { width: choisie ? 2 : 1; color: choisie ? "#5b7dff" : Qt.alpha(pal.texte, sombre ? .13 : .09) }
}

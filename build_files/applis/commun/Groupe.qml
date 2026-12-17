import QtQuick
// Une liste de lignes dans un même cadre ; les traits entre les lignes viennent des Ligne elles-mêmes
Rectangle {
    id: g
    property var pal
    default property alias lignes: col.data
    radius: 16
    readonly property bool sombre: pal.texte.hslLightness > .5
    color: sombre ? Qt.alpha(pal.texte, .055) : Qt.alpha("white", .58)
    border { width: 1; color: Qt.alpha(pal.texte, .08) }
    implicitHeight: col.implicitHeight
    Column { id: col; width: parent.width }
}

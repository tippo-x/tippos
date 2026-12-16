import QtQuick
Rectangle {
    property var pal
    radius: 20
    color: Qt.alpha(pal.texte, .06)
    border { width: 1; color: Qt.alpha(pal.texte, .10) }
}

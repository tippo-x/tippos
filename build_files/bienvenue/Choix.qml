import QtQuick
import QtQuick.Controls.Basic
// Une carte sur laquelle on clique : même survol, même appui, même repère au clavier partout
AbstractButton {
    id: c
    property var pal
    property bool choisie: false
    property alias rayon: fond.radius
    padding: 0
    Accessible.role: Accessible.RadioButton
    Accessible.name: text
    Accessible.checkable: true
    Accessible.checked: choisie
    Keys.onReturnPressed: click()
    background: Carte { id: fond; pal: c.pal; choisie: c.choisie; survol: c.hovered
        Rectangle { visible: c.visualFocus; anchors { fill: parent; margins: -4 } radius: parent.radius + 4; color: "transparent"; border { width: 2; color: Qt.alpha(c.pal.texte, .7) } } }
    scale: down ? .985 : 1
    Behavior on scale { ScaleAnimator { duration: c.pal.k * 110; easing.type: Easing.OutCubic } }
}

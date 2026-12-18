import QtQuick
import QtQuick.Controls.Basic
Switch {
    id: i
    property var pal
    padding: 0; spacing: 0; implicitWidth: 46; implicitHeight: 28
    indicator: Rectangle {
        opacity: i.enabled ? 1 : .4
        width: 46; height: 28; radius: 14; y: (i.height - height) / 2
        color: Qt.alpha(i.pal.texte, .16)
        border { width: 1; color: Qt.alpha(i.pal.texte, i.checked ? 0 : .5) }          // 3:1 contre la carte, clair et sombre
        Rectangle { anchors.fill: parent; radius: 14; opacity: i.checked ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Systeme.entree } }
            gradient: Gradient { GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } } }
        Rectangle { x: i.checked ? 21 : 3; y: 3; width: 22; height: 22; radius: 11; color: "white"; Behavior on x { NumberAnimation { duration: Systeme.entree; easing.type: Easing.OutCubic } } }
        Rectangle { visible: i.visualFocus; anchors { fill: parent; margins: -3 } radius: height / 2; color: "transparent"; border { width: 2; color: Qt.alpha(i.pal.accent, .8) } }
    }
}

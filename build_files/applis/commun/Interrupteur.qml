import QtQuick
import QtQuick.Controls.Basic
Switch {
    id: i
    property var pal
    indicator: Rectangle {
        implicitWidth: 46; implicitHeight: 26; radius: 13; y: (i.height - height) / 2
        color: i.checked ? i.pal.accent : Qt.alpha(i.pal.texte, .18)
        Behavior on color { ColorAnimation { duration: 140 } }
        Rectangle { x: i.checked ? 23 : 3; y: 3; width: 20; height: 20; radius: 10; color: "white"; Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } } }
        Rectangle { visible: i.activeFocus; anchors { fill: parent; margins: -3 } radius: height / 2; color: "transparent"; border { width: 2; color: Qt.alpha(i.pal.accent, .8) } }
    }
}

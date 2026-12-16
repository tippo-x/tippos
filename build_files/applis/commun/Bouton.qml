import QtQuick
import QtQuick.Controls.Basic
Button {
    id: b
    property bool principal: false
    property var pal
    implicitHeight: 42; leftPadding: 24; rightPadding: 24
    font.weight: principal ? Font.DemiBold : Font.Medium
    contentItem: Text { text: b.text; font: b.font; color: b.principal ? "white" : b.pal.texte; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; opacity: b.enabled ? 1 : .45 }
    background: Rectangle {
        radius: height / 2
        color: b.principal ? b.pal.accent : Qt.alpha(b.pal.texte, b.hovered ? .16 : .09)
        border { width: 1; color: Qt.alpha("white", b.principal ? .30 : .12) }
        opacity: b.enabled ? (b.down ? .75 : 1) : .5
        Rectangle { visible: b.activeFocus; anchors { fill: parent; margins: -3 } radius: height / 2; color: "transparent"; border { width: 2; color: Qt.alpha(b.pal.accent, .8) } }
    }
    scale: down ? .97 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
}

import QtQuick
import QtQuick.Controls.Basic
AbstractButton {
    id: p
    property var pal
    property bool choisie: false
    property string sous: ""
    implicitHeight: 46; implicitWidth: Math.max(96, ligne.implicitWidth + 36)
    contentItem: Item {
        Column { id: ligne; anchors.centerIn: parent
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: p.text; color: p.pal.texte; font.weight: Font.DemiBold; font.pixelSize: 14 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; visible: text.length > 0; text: p.sous; color: Qt.alpha(p.pal.texte, .62); font.pixelSize: 11 }
        }
    }
    background: Rectangle { radius: 14; color: p.choisie ? Qt.alpha(p.pal.accent, .30) : Qt.alpha(p.pal.texte, p.hovered ? .13 : .07); border { width: p.choisie || p.activeFocus ? 2 : 1; color: p.choisie || p.activeFocus ? p.pal.accent : Qt.alpha(p.pal.texte, .12) } }
}

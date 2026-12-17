import QtQuick
import QtQuick.Templates as T

// Pilule d'action, à la même place et à la même taille que le champ de mot de passe
T.Button {
    id: b
    implicitWidth: Math.max(180 * Commun.u, mot.implicitWidth + 56 * Commun.u)
    implicitHeight: 46 * Commun.u
    hoverEnabled: true
    Keys.onEnterPressed: click()
    Keys.onReturnPressed: click()
    background: Item {
        Rectangle {
            anchors { fill: parent; margins: -4 }
            radius: height / 2
            color: "transparent"
            visible: b.visualFocus
            border { width: 2; color: Qt.rgba(1, 1, 1, 0.85) }
        }
        Verre { anchors.fill: parent; accent: true; lumiere: b.down ? 0.2 : b.hovered ? 0.12 : 0 }
    }
    contentItem: Item {
        Texte { id: mot; anchors.centerIn: parent; text: b.text; taille: 15.5; font.weight: 650 }
    }
}

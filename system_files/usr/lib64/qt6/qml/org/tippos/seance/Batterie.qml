import QtQuick
import org.kde.plasma.private.battery
import org.kde.ki18n

// Charge de la batterie, seulement sur un portable
Item {
    id: b
    property Item fond
    readonly property int charge: modele.percent
    visible: modele.hasInternalBatteries
    implicitWidth: rangee.width + 32 * Commun.u
    implicitHeight: 44 * Commun.u
    Accessible.role: Accessible.StaticText
    Accessible.name: KI18n.i18nd("plasma_lookandfeel_org.kde.lookandfeel", "Battery at %1%", charge)
    BatteryControlModel { id: modele }
    Verre { anchors.fill: parent; fond: b.fond }
    Row {
        id: rangee
        anchors.centerIn: parent
        spacing: 8 * Commun.u
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: 26 * Commun.u; height: 13 * Commun.u
            Rectangle { width: 23 * Commun.u; height: parent.height; radius: 4 * Commun.u; color: "transparent"; border { width: 1.5 * Commun.u; color: "#ffffff" } }
            Rectangle { x: 24 * Commun.u; anchors.verticalCenter: parent.verticalCenter; width: 2 * Commun.u; height: 5 * Commun.u; radius: 1; color: "#ffffff" }
            Rectangle {
                x: 3 * Commun.u; y: x; height: parent.height - 2 * x; radius: 1.5 * Commun.u
                width: Math.max(2, 17 * Commun.u * Math.min(100, b.charge) / 100)
                color: modele.pluggedIn ? "#5ee08a" : b.charge <= 15 ? "#ff7a72" : "#ffffff"
            }
        }
        Texte { anchors.verticalCenter: parent.verticalCenter; text: Number(b.charge).toLocaleString(Qt.locale(), "f", 0) + " %"; taille: 14; font.weight: 600 }
    }
}

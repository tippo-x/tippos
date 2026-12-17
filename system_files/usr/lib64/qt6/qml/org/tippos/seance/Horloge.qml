import QtQuick
import QtQuick.Effects
import org.kde.plasma.clock as PlasmaClock

// La date, puis l'heure en très grand
Item {
    id: h
    implicitWidth: Math.max(date.implicitWidth, heure.implicitWidth)
    implicitHeight: 178 * Commun.u

    PlasmaClock.Clock { id: temps }

    layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Qt.rgba(0, 0, 0.12, 1)
        shadowOpacity: 0.42
        shadowBlur: 1
        blurMax: 40
        shadowVerticalOffset: 5 * Commun.u
    }
    Texte {
        id: date
        anchors.horizontalCenter: parent.horizontalCenter
        taille: 24
        font { weight: 650; letterSpacing: -0.24 * Commun.u }
        opacity: 0.92
        text: Commun.jour(temps.dateTime)
    }
    Texte {
        id: heure
        anchors.horizontalCenter: parent.horizontalCenter
        y: 110 * Commun.u - height / 2
        taille: 136
        font { weight: 690; letterSpacing: -5.44 * Commun.u }
        color: Qt.rgba(1, 1, 1, 0.94)
        text: Commun.heure(temps.dateTime)
    }
}

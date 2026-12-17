import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

// Rond de verre avec un dessin au trait. Son nom s'affiche dessous (« legende »), ou au-dessus quand on le montre du doigt.
T.Button {
    id: b
    property string icone
    property string iconeTheme                 // seulement pour ce que fournit le système (carte à puce, empreinte…)
    property string lettres                    // à la place d'un dessin : « FR »
    property real taille: 44
    property real tailleIcone: 20
    property bool legende: false
    property bool accent: false
    property Item fond
    property color voile: fond ? Qt.rgba(28 / 255, 28 / 255, 48 / 255, 0.46) : Qt.rgba(0.11, 0.11, 0.2, 0.36)
    readonly property bool montre: visualFocus || hovered

    implicitWidth: legende ? 112 * Commun.u : taille * Commun.u
    implicitHeight: legende ? (taille + 12) * Commun.u + nom.implicitHeight : taille * Commun.u
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    Accessible.name: text
    Keys.onEnterPressed: click()
    Keys.onReturnPressed: click()
    opacity: enabled ? 1 : 0.4

    contentItem: Item {}
    background: Item {
        Rectangle {                            // au clavier : anneau autour du rond
            anchors { fill: rond; margins: -4 }
            radius: width / 2
            color: "transparent"
            border { width: 2; color: Qt.rgba(1, 1, 1, 0.85) }
            visible: b.visualFocus && !b.accent
        }
        Item {
            id: rond
            anchors.horizontalCenter: parent.horizontalCenter
            width: b.taille * Commun.u
            height: width
            scale: b.down ? 0.95 : 1
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration * 1.2; easing.type: Easing.OutCubic } }
            Verre { anchors.fill: parent; fond: b.fond; voile: b.voile; accent: b.accent; lumiere: b.down ? 0.2 : b.hovered ? 0.12 : 0 }
            Icone { anchors.centerIn: parent; nom: b.lettres || b.iconeTheme ? "" : b.icone; taille: b.tailleIcone }
            Kirigami.Icon {
                anchors.centerIn: parent
                visible: b.iconeTheme !== ""
                source: b.iconeTheme
                width: b.tailleIcone * Commun.u; height: width
                isMask: true; color: "#ffffff"
            }
            Texte { anchors.centerIn: parent; text: b.lettres; taille: 13; font.weight: 650 }
        }
        Texte {
            id: nom
            visible: b.legende
            anchors { horizontalCenter: parent.horizontalCenter; top: rond.bottom; topMargin: 12 * Commun.u }
            text: b.text
            taille: 14
            width: Math.min(implicitWidth, 130 * Commun.u)
            elide: Text.ElideRight
        }
        Item {                                 // nom au survol, au-dessus, sans sortir de l'écran
            id: bulle
            visible: opacity > 0
            opacity: !b.legende && b.montre && !b.down ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration * 1.2 } }
            width: motBulle.implicitWidth + 24 * Commun.u
            height: 30 * Commun.u
            y: -height - 10 * Commun.u
            x: {
                const milieu = (b.width - width) / 2;
                if (!visible || !b.Window.window) return milieu;
                const g = b.mapToItem(null, 0, 0).x;
                return Math.max(12 - g, Math.min(milieu, b.Window.window.width - 12 - width - g));
            }
            Rectangle { anchors.fill: parent; radius: height / 2; color: Qt.rgba(0.07, 0.07, 0.13, 0.82); border { width: 1; color: Qt.rgba(1, 1, 1, 0.14) } }
            Texte { id: motBulle; anchors.centerIn: parent; text: b.text; taille: 13; font.weight: 600 }
        }
    }
}

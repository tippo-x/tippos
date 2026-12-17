import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris
import org.tippos.seance

// Ce qui est en train de jouer : pochette, titre, artiste, commandes
Item {
    id: m
    readonly property string domaine: "plasma_shell_org.kde.plasma.desktop"
    readonly property real u: Commun.u
    visible: lecteurs.count > 0
    property Item fond
    implicitWidth: 340 * u
    implicitHeight: 68 * u
    Repeater {
        id: lecteurs
        model: Mpris.MultiplexerModel {}
        Item {
            id: l
            required property var model
            width: m.implicitWidth; height: m.implicitHeight
            enabled: model.canControl
            Verre { anchors.fill: parent; rayon: 20 * m.u; fond: m.fond }
            Rectangle {
                x: 10 * m.u; y: x; width: 48 * m.u; height: width; radius: 12 * m.u
                color: Qt.rgba(1, 1, 1, 0.12)
                visible: pochette.status !== Image.Ready
                Icone { anchors.centerIn: parent; nom: "note" }
            }
            Image { id: pochette; visible: false; asynchronous: true; source: l.model.artUrl; sourceSize.height: 96 }
            Kirigami.ShadowedImage {
                x: 10 * m.u; y: x; width: 48 * m.u; height: width; radius: 12 * m.u
                visible: pochette.status === Image.Ready
                source: visible ? l.model.artUrl : ""
                sourceSize.height: 2 * height
                fillMode: Image.PreserveAspectCrop
                color: "transparent"
            }
            Column {
                anchors { left: parent.left; leftMargin: 70 * m.u; right: commandes.left; rightMargin: 8 * m.u; verticalCenter: parent.verticalCenter }
                spacing: 1
                Texte {
                    width: parent.width; elide: Text.ElideRight; taille: 14.5; font.weight: 600
                    text: l.model.track || (l.model.playbackStatus > Mpris.PlaybackStatus.Stopped ? i18ndc(m.domaine, "@info:status", "No title") : i18ndc(m.domaine, "@info:status", "No media playing"))
                }
                Texte { width: parent.width; elide: Text.ElideRight; taille: 13; opacity: 0.65; text: l.model.artist || l.model.identity }
            }
            Row {
                id: commandes
                anchors { right: parent.right; rightMargin: 12 * m.u; verticalCenter: parent.verticalCenter }
                Touche { icone: "precedent"; visible: l.model.canGoBack || l.model.canGoNext; enabled: l.model.canGoPrevious; nom: i18ndc(m.domaine, "@action:button Accessible only", "Previous track"); onActionne: l.model.container.Previous() }
                Touche { icone: l.model.playbackStatus === Mpris.PlaybackStatus.Playing ? "pause" : "lecture"; nom: i18ndc(m.domaine, "@action:button Accessible only", "Play or Pause media"); onActionne: l.model.container.PlayPause() }
                Touche { icone: "suivant"; visible: l.model.canGoBack || l.model.canGoNext; enabled: l.model.canGoNext; nom: i18ndc(m.domaine, "@action:button Accessible only", "Next track"); onActionne: l.model.container.Next() }
            }
        }
    }
    component Touche: Item {
        id: t
        property string icone
        property string nom
        signal actionne()
        width: 36 * m.u; height: width
        opacity: enabled ? 1 : 0.3
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: nom
        Accessible.onPressAction: actionne()
        Keys.onReturnPressed: actionne()
        Keys.onEnterPressed: actionne()
        Keys.onSpacePressed: actionne()
        Rectangle { anchors.fill: parent; radius: width / 2; color: "#ffffff"; opacity: appui.pressed ? 0.22 : appui.containsMouse || t.activeFocus ? 0.12 : 0 }
        Icone { anchors.centerIn: parent; nom: t.icone; mirror: t.LayoutMirroring.enabled }
        MouseArea { id: appui; anchors.fill: parent; hoverEnabled: true; onClicked: t.actionne() }
    }
}

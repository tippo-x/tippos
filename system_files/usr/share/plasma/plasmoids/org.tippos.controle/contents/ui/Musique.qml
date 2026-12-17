import QtQuick
import QtQuick.Window
import org.kde.plasma.private.mpris as Mpris
import org.kde.kirigami as Kirigami
Rectangle {
    id: m
    required property var centre
    Mpris.Mpris2Model { id: lecteurs }
    readonly property var l: lecteurs.currentPlayer
    readonly property bool montrer: l !== null && (l?.track ?? "") !== ""
    readonly property bool joue: l?.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property bool clair: Kirigami.Theme.textColor.hslLightness < .5
    implicitHeight: Math.max(88, textes.implicitHeight + 24); radius: 18
    color: clair ? Qt.rgba(1, 1, 1, .5) : Qt.alpha(Kirigami.Theme.textColor, .06)      // comme Carte.qml
    border { width: clair ? 1 : 0; color: Qt.alpha(Kirigami.Theme.textColor, .05) }
    // Pochette ; sa place est dessinée d'avance, l'image arrive dessus en fondu.
    Rectangle {
        id: pochette
        x: 12; anchors.verticalCenter: parent.verticalCenter
        width: 64; height: 64; radius: 14
        gradient: Gradient { GradientStop { position: 0; color: "#8f7bff" } GradientStop { position: 1; color: "#5a4fe0" } }
        Icone { anchors.centerIn: parent; nom: "note"; taille: 28; color: "white" }
        Kirigami.ShadowedImage {
            anchors.fill: parent; radius: 14; color: "transparent"
            source: m.l?.artUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(192, 192)
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { enabled: m.Window.active; NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }
    }
    Column {
        id: textes
        anchors { left: pochette.right; leftMargin: 14; right: commandes.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 2
        Texte { width: parent.width; text: m.l?.track ?? ""; px: 14.5; font.weight: 650; lineHeight: .98; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
        Texte { width: parent.width; visible: text.length > 0; text: m.l?.artist ?? ""; px: 13; second: true; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
    }
    Row {
        id: commandes
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 0
        Bouton { plein: false; hauteur: 34; taille: 20; nom: "precedent"; anchors.verticalCenter: parent.verticalCenter; Accessible.name: m.centre.t("Previous", "Précédent", "前へ"); onClicked: m.l.Previous() }
        Bouton { hauteur: 40; taille: 22; nom: m.joue ? "pause" : "lecture"; Accessible.name: m.joue ? m.centre.t("Pause", "Pause", "一時停止") : m.centre.t("Play", "Lire", "再生"); onClicked: m.l.PlayPause() }
        Bouton { plein: false; hauteur: 34; taille: 20; nom: "suivant"; anchors.verticalCenter: parent.verticalCenter; Accessible.name: m.centre.t("Next", "Suivant", "次へ"); onClicked: m.l.Next() }
    }
}

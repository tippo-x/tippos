import QtQuick
import QtQuick.Layouts
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
Rectangle {
    id: m
    required property var centre
    Mpris.Mpris2Model { id: lecteurs }
    readonly property var l: lecteurs.currentPlayer
    readonly property bool montrer: l !== null && (l?.track ?? "") !== ""
    implicitHeight: 66; radius: 18
    color: Qt.alpha(Kirigami.Theme.textColor, .07); border { width: 1; color: Qt.alpha(Kirigami.Theme.textColor, .09) }
    RowLayout {
        anchors { fill: parent; margins: 9 } spacing: 11
        Rectangle { implicitWidth: 48; implicitHeight: 48; radius: 11; color: Qt.alpha(Kirigami.Theme.textColor, .1); clip: true
            Image { anchors.fill: parent; source: m.l?.artUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(96, 96) } }
        ColumnLayout { Layout.fillWidth: true; spacing: 0
            PC3.Label { Layout.fillWidth: true; text: m.l?.track ?? ""; font.weight: Font.DemiBold; elide: Text.ElideRight; textFormat: Text.PlainText }
            PC3.Label { Layout.fillWidth: true; text: m.l?.artist ?? ""; opacity: .65; font: Kirigami.Theme.smallFont; elide: Text.ElideRight; textFormat: Text.PlainText } }
        PC3.ToolButton { icon.name: "media-skip-backward-symbolic"; onClicked: m.l.Previous() }
        PC3.ToolButton { icon.name: m.l?.playbackStatus === Mpris.PlaybackStatus.Playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"; onClicked: m.l.PlayPause() }
        PC3.ToolButton { icon.name: "media-skip-forward-symbolic"; onClicked: m.l.Next() }
    }
}

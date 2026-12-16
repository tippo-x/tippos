import QtQuick
import QtQuick.Layouts

// Une ligne de la liste des raccourcis : survol ou clic = les touches s'allument sur le clavier dessiné
Rectangle {
    id: l
    property var app
    property var d
    readonly property bool actif: app.survol === d.id || app.choix === d.id
    implicitHeight: 46; radius: 12
    color: actif ? Qt.alpha(app.pal.accent, .16) : (zone.containsMouse ? Qt.alpha(app.pal.texte, .07) : "transparent")
    border { width: actif ? 1 : 0; color: Qt.alpha(app.pal.accent, .55) }
    Behavior on color { ColorAnimation { duration: 110 } }
    RowLayout {
        anchors { fill: parent; leftMargin: 14; rightMargin: 12 }
        spacing: 12
        Text { Layout.fillWidth: true; text: l.app.tr(l.d.titre); color: l.app.pal.texte; font.pixelSize: 14; elide: Text.ElideRight }
        Touches { app: l.app; combo: l.d.touches; allume: l.actif }
        Text { visible: l.d.aussi.length > 0; text: l.app.t("or", "ou", "または"); color: Qt.alpha(l.app.pal.texte, .55); font.pixelSize: 12 }
        Touches { visible: l.d.aussi.length > 0; app: l.app; combo: l.d.aussi.length > 0 ? l.d.aussi[0] : ""; allume: false }
    }
    MouseArea {
        id: zone
        anchors.fill: parent; hoverEnabled: true
        onEntered: l.app.survol = l.d.id
        onExited: if (l.app.survol === l.d.id) l.app.survol = ""
        onClicked: l.app.choix = l.app.choix === l.d.id ? "" : l.d.id
    }
}

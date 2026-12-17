import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
// Surface qui regroupe des commandes : un voile blanc, plus dense en clair, où un filet la détache du verre.
Rectangle {
    id: carte
    readonly property bool clair: Kirigami.Theme.textColor.hslLightness < .5
    default property alias contenu: colonne.data
    property int bord: 14
    property alias ecart: colonne.spacing
    radius: 18
    color: clair ? Qt.rgba(1, 1, 1, .5) : Qt.alpha(Kirigami.Theme.textColor, .06)
    border { width: clair ? 1 : 0; color: Qt.rgba(.915, .916, .92, .525) }      // le voile blanc et 5 % d'encre : Qt ne peint pas le fond sous la bordure
    implicitHeight: colonne.implicitHeight + 2 * bord
    ColumnLayout { id: colonne; anchors { left: parent.left; right: parent.right; top: parent.top; margins: parent.bord } spacing: 10 }
}

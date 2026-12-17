import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
// Surface qui regroupe des commandes.
Rectangle {
    default property alias contenu: colonne.data
    property int bord: 14
    property alias ecart: colonne.spacing
    radius: 18
    color: Qt.alpha(Kirigami.Theme.textColor, .06)
    implicitHeight: colonne.implicitHeight + 2 * bord
    ColumnLayout { id: colonne; anchors { left: parent.left; right: parent.right; top: parent.top; margins: parent.bord } spacing: 10 }
}

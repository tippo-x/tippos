import QtQuick
import QtQuick.Controls.Basic
// Page qui défile ; la barre n'apparaît que pendant le défilement
Flickable {
    id: d
    property var pal
    default property alias contenu: col.data
    property alias espacement: col.spacing
    property int marge: 28
    contentWidth: width; contentHeight: col.implicitHeight + 8 + marge; clip: true; boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {
        id: b
        policy: ScrollBar.AsNeeded; padding: 3; width: 11
        contentItem: Rectangle { radius: 3; color: d.pal.texte; opacity: b.active && b.size < 1 ? .32 : 0; Behavior on opacity { enabled: Systeme.animations; NumberAnimation { duration: 200 } } }
    }
    Column { id: col; x: d.marge; y: 8; width: d.width - 2 * d.marge; spacing: 10 }
}

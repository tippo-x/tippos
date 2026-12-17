import QtQuick
import org.kde.kirigami as Kirigami
// Repère de défilement : invisible au repos, il n'apparaît que pendant le mouvement. La molette défile en douceur.
Item {
    id: d
    required property var vue
    parent: vue.parent
    z: 5
    anchors { right: vue.right; top: vue.top; bottom: vue.bottom; rightMargin: -11; topMargin: 4; bottomMargin: 4 }
    width: 4
    readonly property real part: vue.height / Math.max(1, vue.contentHeight)
    opacity: part < 1 && (vue.moving || molette.scrolling) ? .4 : 0
    visible: vue.visible && opacity > 0
    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
    Rectangle {
        width: parent.width; radius: 2; color: Kirigami.Theme.textColor
        height: Math.max(32, d.height * d.part)
        y: (d.height - height) * Math.max(0, Math.min(1, (d.vue.contentY - d.vue.originY) / Math.max(1, d.vue.contentHeight - d.vue.height)))
    }
    Kirigami.WheelHandler { id: molette; target: d.vue }
}

// TippOS : la barre latérale
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: root
    readonly property real echelle: Kirigami.Theme.defaultFont.pointSize / 10
    readonly property real headerHeight: Math.round(50 * echelle)     // hauteur du titre, à droite

    implicitHeight: sideBar.implicitHeight
    implicitWidth: Math.round(248 * echelle)

    LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true
    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Window

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Kirigami.Theme.textColor, .035)
    }
    SideBarItem {
        id: sideBar
        anchors.fill: parent
        anchors.rightMargin: 1
    }
    Rectangle {
        anchors { top: parent.top; right: parent.right; bottom: parent.bottom }
        width: 1
        color: Qt.alpha(Kirigami.Theme.textColor, .07)
    }
}

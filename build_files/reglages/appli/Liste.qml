// TippOS : liste de la barre latérale ; sa barre de défilement ne se montre que pendant le mouvement
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

ListView {
    id: liste
    activeFocusOnTab: true
    keyNavigationWraps: true
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Accessible.role: Accessible.List
    Kirigami.WheelHandler { target: liste }

    T.ScrollBar.vertical: T.ScrollBar {
        id: barre
        implicitWidth: 9
        visible: size < 1
        minimumSize: .08
        contentItem: Item {
            Rectangle {
                x: 1
                width: 5
                height: parent.height
                radius: 2.5
                color: Kirigami.Theme.textColor
                opacity: barre.pressed ? .45 : barre.active ? .28 : 0
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.taskmanager as TaskManager
import org.kde.kirigami as Kirigami
import "Textes.js" as Textes

PlasmoidItem {
    id: racine
    preferredRepresentation: fullRepresentation
    TaskManager.ActivityInfo { id: activite }
    TaskManager.VirtualDesktopInfo { id: bureaux }
    TaskManager.TasksModel {
        id: taches
        virtualDesktop: bureaux.currentDesktop
        activity: activite.currentActivity
        groupMode: TaskManager.TasksModel.GroupDisabled
        sortMode: TaskManager.TasksModel.SortDisabled
    }
    readonly property string nomActif: {
        const i = taches.activeTask;
        if (!i || !i.valid) return Textes.t("bureau", Qt.locale().name);
        return taches.data(i, TaskManager.AbstractTasksModel.AppName) || taches.data(i, Qt.DisplayRole) || "";
    }
    signal ouvrirMenu()
    Plasmoid.onActivated: ouvrirMenu()      // Win+X
    fullRepresentation: RowLayout {
        id: rangee
        spacing: 6
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        MouseArea {
            id: logo
            Layout.fillHeight: true
            Layout.preferredWidth: 40
            hoverEnabled: true
            onPressed: systeme.ouvrir()
            // Clavier et lecteur d'écran
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: Qt.locale().name.startsWith("fr") ? "Menu du système" : Qt.locale().name.startsWith("ja") ? "システムメニュー" : "System menu"
            Accessible.onPressAction: systeme.ouvrir()
            Keys.onPressed: ev => { if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter || ev.key === Qt.Key_Space) { systeme.ouvrir(); ev.accepted = true; } }
            Rectangle { visible: logo.activeFocus; anchors { fill: parent; margins: 3 } radius: height / 2; color: "transparent"; border { width: 2; color: Kirigami.Theme.highlightColor } }
            Rectangle { anchors { fill: parent; margins: 3 } radius: height / 2; color: Kirigami.Theme.textColor; opacity: logo.containsMouse ? .14 : 0; Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } } }
            Kirigami.Icon { anchors.centerIn: parent; width: 22; height: 22; source: "tippos-start"; roundToIconSize: false; animated: false; scale: logo.pressed ? .92 : 1 }
            MenuSysteme { id: systeme; ancre: logo }
            Connections { target: racine; function onOuvrirMenu() { systeme.ouvrir(); } }
        }
        Text {
            readonly property real echelle: Math.max(1, Math.min(1.5, Kirigami.Theme.defaultFont.pointSize / 10))
            text: racine.nomActif
            textFormat: Text.PlainText
            color: Kirigami.Theme.textColor
            font { family: Kirigami.Theme.defaultFont.family; pixelSize: Math.round(14 * echelle); weight: 650 }
            renderType: Screen.devicePixelRatio % 1 === 0 ? Text.NativeRendering : Text.QtRendering
            elide: Text.ElideRight
            Layout.maximumWidth: 320
        }
    }
}

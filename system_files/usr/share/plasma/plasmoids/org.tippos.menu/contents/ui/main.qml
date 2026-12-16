import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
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
        spacing: 2
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        MouseArea {
            id: logo
            Layout.fillHeight: true
            Layout.preferredWidth: Math.round(height * 1.35)
            hoverEnabled: true
            onPressed: systeme.ouvrir()
            Rectangle { anchors { fill: parent; margins: 3 } radius: 8; color: Kirigami.Theme.textColor; opacity: logo.containsMouse ? .12 : 0 }
            Kirigami.Icon { anchors.centerIn: parent; width: 17; height: 17; source: "tippos-symbolic"; isMask: true; color: Kirigami.Theme.textColor }
            MenuSysteme { id: systeme; ancre: logo }
            Connections { target: racine; function onOuvrirMenu() { systeme.ouvrir(); } }
        }
        PC3.Label { text: racine.nomActif; font.weight: Font.Bold; textFormat: Text.PlainText; elide: Text.ElideRight; Layout.maximumWidth: 320; leftPadding: 4 }
    }
}

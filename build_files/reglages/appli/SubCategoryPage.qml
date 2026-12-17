// TippOS : les pages d'un groupe, avec le retour en tête
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.systemsettings

Kirigami.Page {
    id: subCategoryColumn
    title: systemsettings.subCategoryModel.title
    readonly property real echelle: Kirigami.Theme.defaultFont.pointSize / 10
    readonly property string langue: Qt.locale().name.substring(0, 2)

    padding: 0
    background: null
    globalToolBarStyle: Kirigami.ApplicationHeaderStyle.None

    T.AbstractButton {
        id: backButton
        y: Math.round(14 * subCategoryColumn.echelle)
        width: parent.width
        height: Math.round(34 * subCategoryColumn.echelle)
        text: subCategoryColumn.title
        Accessible.name: subCategoryColumn.langue === "fr" ? "Retour" : subCategoryColumn.langue === "ja" ? "戻る" : "Back"
        onClicked: root.pageStack.currentIndex = 0

        KeyNavigation.down: subCategoryView
        KeyNavigation.tab: subCategoryView
        Keys.onBacktabPressed: systemsettings.focusPrevious()
        Keys.onDownPressed: event => {
            subCategoryView.currentIndex = 0;
            event.accepted = false; // Pass to KeyNavigation.down
        }

        background: Item {
            Rectangle {
                anchors { fill: parent; leftMargin: 12 * subCategoryColumn.echelle; rightMargin: 12 * subCategoryColumn.echelle }
                radius: 11 * subCategoryColumn.echelle
                color: Qt.alpha(Kirigami.Theme.textColor, backButton.down ? .14 : backButton.hovered ? .11 : .08)
                border.width: backButton.visualFocus ? 2 : 0
                border.color: Kirigami.Theme.highlightColor
            }
        }
        contentItem: RowLayout {
            spacing: 9 * subCategoryColumn.echelle
            Kirigami.Icon {
                Layout.leftMargin: 23 * subCategoryColumn.echelle
                Layout.preferredWidth: Math.round(16 * subCategoryColumn.echelle)
                Layout.preferredHeight: Layout.preferredWidth
                roundToIconSize: false
                source: LayoutMirroring.enabled ? "go-previous-symbolic-rtl" : "go-previous-symbolic"
                opacity: .7
            }
            Mot {
                Layout.fillWidth: true
                Layout.rightMargin: 20 * subCategoryColumn.echelle
                font.weight: 650
                text: backButton.text
            }
        }
    }

    Liste {
        id: subCategoryView
        anchors { left: parent.left; right: parent.right; top: backButton.bottom; topMargin: Math.round(10 * subCategoryColumn.echelle); bottom: parent.bottom }
        bottomMargin: 10 * subCategoryColumn.echelle
        model: systemsettings.subCategoryModel
        currentIndex: systemsettings.activeSubCategoryRow

        KeyNavigation.up: backButton
        KeyNavigation.backtab: backButton
        Keys.onUpPressed: event => {
            if (subCategoryView.currentIndex === 0) {
                subCategoryView.currentIndex = -1;
            }
            event.accepted = false; // Pass to KeyNavigation.up
        }
        Keys.onTabPressed: systemsettings.focusNext()

        onCountChanged: {
            if (count > 1) {
                if (root.pageStack.depth < 2) {
                    root.pageStack.push(subCategoryColumn);
                }
            } else {
                root.pageStack.pop(mainColumn)
            }
        }

        Connections {
            target: systemsettings
            function onActiveSubCategoryRowChanged() {
                subCategoryView.currentIndex = systemsettings.activeSubCategoryRow
                if (systemsettings.activeSubCategoryRow >= 0) {
                    if (subCategoryView.count > 1) {
                        subCategoryView.forceActiveFocus();
                    }
                    root.pageStack.currentIndex = 1;
                } else if (root.pageStack.currentIndex > 0) {
                    root.pageStack.currentIndex = 0;
                    if (root.pageStack.depth > 1) {
                        root.pageStack.pop();
                    }
                }
            }
        }

        delegate: CategoryItem {
            required property int index
            required property var model
            required property string iconName

            text: model.display
            icon.name: iconName
            highlighted: ListView.isCurrentItem

            onClicked: systemsettings.loadModule(subCategoryView.model.index(index, 0))
            onFocusChanged: if (focus) subCategoryView.positionViewAtIndex(index, ListView.Contain)
            Keys.onEnterPressed: clicked()
            Keys.onReturnPressed: clicked()
            Keys.onEscapePressed: root.pageStack.currentIndex = 0
            Keys.onLeftPressed: if (LayoutMirroring.enabled) clicked(); else root.pageStack.currentIndex = 0
            Keys.onRightPressed: if (LayoutMirroring.enabled) root.pageStack.currentIndex = 0; else clicked()
        }
    }
}

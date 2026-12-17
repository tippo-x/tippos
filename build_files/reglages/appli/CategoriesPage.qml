// TippOS : recherche, puis les réglages par groupes
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.systemsettings

Kirigami.Page {
    id: mainColumn
    readonly property bool searchMode: searchField.text.length > 0
    readonly property real echelle: Kirigami.Theme.defaultFont.pointSize / 10
    readonly property string langue: Qt.locale().name.substring(0, 2)
    function t(en, fr, ja) { return langue === "fr" ? fr : langue === "ja" ? ja : en }

    padding: 0
    background: null
    globalToolBarStyle: Kirigami.ApplicationHeaderStyle.None

    T.TextField {
        id: searchField
        x: 12 * mainColumn.echelle
        y: Math.round(14 * mainColumn.echelle)
        width: parent.width - 2 * x
        height: Math.round(34 * mainColumn.echelle)
        leftPadding: 36 * mainColumn.echelle
        rightPadding: (effacer.visible ? 34 : 11) * mainColumn.echelle
        verticalAlignment: TextInput.AlignVCenter
        selectByMouse: true
        color: Kirigami.Theme.textColor
        selectionColor: Kirigami.Theme.highlightColor
        selectedTextColor: Kirigami.Theme.highlightedTextColor
        font: modele.font
        Accessible.name: invite.text
        Accessible.searchEdit: true

        focus: !Kirigami.InputMethod.willShowOnActive
        onTextChanged: systemsettings.searchModel.filterRegExp = text
        onActiveFocusChanged: if (activeFocus) systemsettings.giveFocus()

        KeyNavigation.down: categoryView
        KeyNavigation.tab: categoryView
        Keys.onDownPressed: event => {
            categoryView.currentIndex = 0;
            event.accepted = false; // Pass to KeyNavigation.down
        }
        Keys.onEscapePressed: event => {
            event.accepted = text.length > 0;
            clear();
        }

        background: Rectangle {
            radius: 11 * mainColumn.echelle
            color: Qt.alpha(Kirigami.Theme.textColor, .08)
            border.width: searchField.activeFocus && (mainColumn.searchMode || searchField.focusReason === Qt.TabFocusReason || searchField.focusReason === Qt.MouseFocusReason) ? 1 : 0
            border.color: Qt.alpha(Kirigami.Theme.highlightColor, .8)
        }
        Glyphe {
            x: 11 * mainColumn.echelle
            anchors.verticalCenter: parent.verticalCenter
            taille: 18 * mainColumn.echelle
            trace: "M4 10.5a6.5 6.5 0 1 0 13 0a6.5 6.5 0 1 0-13 0M15.3 15.3l4.7 4.7"
            opacity: .7
        }
        Mot { id: modele; taille: 14; visible: false }
        Mot {
            id: invite
            taille: 14
            x: searchField.leftPadding + 1
            width: searchField.width - x - searchField.rightPadding
            height: searchField.height
            verticalAlignment: Text.AlignVCenter
            opacity: .55
            visible: searchField.text.length === 0 && searchField.preeditText.length === 0
            text: mainColumn.t("Search", "Rechercher", "検索")
        }
        T.AbstractButton {
            id: effacer
            anchors { right: parent.right; rightMargin: 5 * mainColumn.echelle; verticalCenter: parent.verticalCenter }
            width: Math.round(24 * mainColumn.echelle)
            height: width
            visible: mainColumn.searchMode
            focusPolicy: Qt.NoFocus
            Accessible.name: mainColumn.t("Clear", "Effacer", "消去")
            onClicked: { searchField.clear(); searchField.forceActiveFocus() }
            contentItem: Item {
                Glyphe {
                    anchors.centerIn: parent
                    taille: 14 * mainColumn.echelle
                    trace: "M6 6l12 12M18 6L6 18"
                    trait: 2.4
                    opacity: effacer.hovered ? .9 : .55
                }
            }
        }
    }

    Mot {
        anchors { left: parent.left; right: parent.right; margins: 23 * mainColumn.echelle; top: searchField.bottom; topMargin: 26 * mainColumn.echelle }
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        taille: 14
        opacity: .6
        visible: categoryView.count === 0
        text: mainColumn.t("Nothing found", "Aucun réglage trouvé", "見つかりませんでした")
    }

    Binding {
        target: categoryView
        property: "currentIndex"
        value: mainColumn.searchMode ? systemsettings.activeSearchRow : systemsettings.activeCategoryRow
    }

    Liste {
        id: categoryView
        anchors { left: parent.left; right: parent.right; top: searchField.bottom; topMargin: Math.round(10 * mainColumn.echelle); bottom: parent.bottom }
        bottomMargin: 10 * mainColumn.echelle
        model: mainColumn.searchMode ? systemsettings.searchModel : systemsettings.categoryModel

        KeyNavigation.up: searchField
        KeyNavigation.backtab: searchField
        Keys.onUpPressed: event => {
            if (categoryView.currentIndex === 0) {
                categoryView.currentIndex = -1;
            }
            event.accepted = false; // Pass to KeyNavigation.up
        }
        Keys.onTabPressed: systemsettings.focusNext()

        section.property: "categoryDisplayRole"
        section.delegate: Item {
            id: intertitre
            required property string section
            width: ListView.view.width
            height: section.length > 0 ? Math.round(38 * mainColumn.echelle) : 0
            visible: section.length > 0
            Accessible.role: Accessible.Heading
            Accessible.name: section
            Mot {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 23 * mainColumn.echelle; rightMargin: 23 * mainColumn.echelle; bottomMargin: 6 * mainColumn.echelle }
                taille: 12.5
                font.weight: 650
                opacity: .5
                text: intertitre.section
            }
        }

        footer: Item { // le menu de l'appli : réglages modifiés, pages sans objet ici, à propos
            width: ListView.view.width
            height: mainColumn.searchMode ? 0 : Math.round(46 * mainColumn.echelle)
            visible: !mainColumn.searchMode
            T.AbstractButton {
                id: options
                y: Math.round(12 * mainColumn.echelle)
                width: parent.width
                height: Math.round(34 * mainColumn.echelle)
                activeFocusOnTab: true
                text: mainColumn.t("More options", "Plus d’options", "その他のオプション")
                Accessible.role: Accessible.ButtonMenu
                onClicked: systemsettings.showActionMenu(mapToGlobal(12 * mainColumn.echelle, 0))
                background: Item {
                    Rectangle {
                        anchors { fill: parent; leftMargin: 12 * mainColumn.echelle; rightMargin: 12 * mainColumn.echelle }
                        radius: 10 * mainColumn.echelle
                        color: Qt.alpha(Kirigami.Theme.textColor, options.down || systemsettings.actionMenuVisible ? .1 : options.hovered ? .055 : 0)
                        border.width: options.visualFocus ? 2 : 0
                        border.color: Kirigami.Theme.highlightColor
                    }
                }
                contentItem: Mot {
                    leftPadding: 23 * mainColumn.echelle
                    verticalAlignment: Text.AlignVCenter
                    taille: 13.5
                    opacity: .6
                    text: options.text
                }
            }
        }

        delegate: CategoryItem {
            id: delegate

            required property int index
            required property var model
            required property bool isCategory
            required property int depth
            required property bool isKCM
            required property string iconName
            // Dans la recherche, seulement des pages que l'on peut ouvrir
            readonly property bool cache: isCategory && mainColumn.searchMode

            text: model.display
            icon.name: iconName
            height: cache ? 0 : implicitHeight
            visible: !cache
            enabled: !cache
            showArrow: {
                if (!isCategory) {
                    return false;
                }
                const modelIndex = delegate.ListView.view.model.index(index, 0)
                return delegate.ListView.view.model.rowCount(modelIndex) > 1
            }
            highlighted: ListView.isCurrentItem

            onClicked: {
                if (!enabled) { return; }
                if (isKCM || mainColumn.searchMode || systemsettings.activeCategoryRow !== index) {
                    systemsettings.loadModule(categoryView.model.index(index, 0));
                }
                if (!mainColumn.searchMode && root.pageStack.depth > 1) {
                    root.pageStack.currentIndex = 1;
                }
            }
            onFocusChanged: if (focus && !cache) categoryView.positionViewAtIndex(index, ListView.Contain)
            Keys.onEnterPressed: clicked()
            Keys.onReturnPressed: clicked()
            Keys.onLeftPressed: if (LayoutMirroring.enabled) clicked()
            Keys.onRightPressed: if (!LayoutMirroring.enabled) clicked()
        }
    }
}

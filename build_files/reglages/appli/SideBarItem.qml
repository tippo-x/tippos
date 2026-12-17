// TippOS : une seule colonne, toujours de la même largeur ; un groupe s'ouvre par-dessus la liste
import QtQuick
import org.kde.kirigami as Kirigami

Kirigami.ApplicationItem {
    id: root

    wideScreen: false
    pageStack.initialPage: mainColumn
    pageStack.defaultColumnWidth: root.width
    pageStack.separatorVisible: false
    pageStack.globalToolBar.style: Kirigami.ApplicationHeaderStyle.None

    property alias searchMode: mainColumn.searchMode

    CategoriesPage {
        id: mainColumn
        focus: true
    }
    SubCategoryPage {
        id: subCategoryColumn
        enabled: root.pageStack.visibleItems.includes(subCategoryColumn)
    }
}

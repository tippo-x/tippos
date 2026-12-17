// TippOS : une ligne de carte (titre, précision, et ce qu'on met à droite)
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.AbstractButton {
    id: ligne
    readonly property real echelle: Kirigami.Theme.defaultFont.pointSize / 10
    property string precision
    property string valeur
    property bool chevron: true
    property bool trait: false
    property Item droite: null
    Layout.fillWidth: true
    implicitHeight: Math.round(64 * echelle)
    leftPadding: 16 * echelle
    rightPadding: 16 * echelle
    hoverEnabled: true
    opacity: enabled ? 1 : .4
    Accessible.name: text
    Accessible.description: precision

    background: Item {
        Rectangle {
            anchors { fill: parent; margins: 4 }
            radius: 12 * ligne.echelle
            color: Qt.alpha(Kirigami.Theme.textColor, ligne.down ? .08 : ligne.hovered ? .045 : 0)
            border.width: ligne.visualFocus ? 2 : 0
            border.color: Kirigami.Theme.highlightColor
        }
        Rectangle {
            visible: ligne.trait
            anchors { left: parent.left; right: parent.right; leftMargin: ligne.leftPadding; rightMargin: ligne.rightPadding }
            height: 1
            color: Qt.alpha(Kirigami.Theme.textColor, .08)
        }
    }
    contentItem: RowLayout {
        spacing: 12 * ligne.echelle
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Mot { Layout.fillWidth: true; taille: 15.5; font.weight: 620; font.letterSpacing: -.08; text: ligne.text }
            Mot { Layout.fillWidth: true; taille: 13.5; opacity: .6; text: ligne.precision; visible: text.length > 0 }
        }
        Mot { taille: 14; opacity: .6; text: ligne.valeur; visible: text.length > 0 }
        Item {
            visible: ligne.droite !== null
            implicitWidth: ligne.droite?.width ?? 0
            implicitHeight: ligne.droite?.height ?? 0
            children: ligne.droite ? [ligne.droite] : []
        }
        Kirigami.Icon {
            visible: ligne.chevron
            Layout.preferredWidth: Math.round(18 * ligne.echelle)
            Layout.preferredHeight: Layout.preferredWidth
            roundToIconSize: false
            source: LayoutMirroring.enabled ? "go-next-symbolic-rtl" : "go-next-symbolic"
        }
    }
}

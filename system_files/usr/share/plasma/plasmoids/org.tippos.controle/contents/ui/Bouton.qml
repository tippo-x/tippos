import QtQuick
import QtQuick.Templates as T
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
// Bouton en gélule : pictogramme et texte, ou rond s'il n'a pas de texte. « plein » : fond visible au repos.
T.Button {
    id: b
    property string nom
    property string bulle
    property bool plein: true
    property int hauteur: 40
    property int taille: 18
    implicitHeight: hauteur
    implicitWidth: text === "" ? hauteur : Math.ceil(rang.implicitWidth) + 32
    focusPolicy: Qt.TabFocus
    hoverEnabled: true
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Accessible.name: text || bulle
    PC3.ToolTip.text: bulle
    PC3.ToolTip.visible: bulle !== "" && hovered
    PC3.ToolTip.delay: 700
    background: Rectangle {
        radius: height / 2
        color: Qt.alpha(Kirigami.Theme.textColor, b.plein ? .09 : 0)
        border { width: b.visualFocus ? 2 : 0; color: "#6a8dff" }
        Rectangle { anchors.fill: parent; radius: height / 2; color: Kirigami.Theme.textColor; opacity: b.down ? .14 : b.hovered ? .08 : 0; Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } } }
    }
    contentItem: Item {
        Row {
            id: rang
            anchors.centerIn: parent
            spacing: 9
            Icone { nom: b.nom; taille: b.taille; anchors.verticalCenter: parent.verticalCenter }
            Texte { visible: b.text !== ""; text: b.text; px: 14; font.weight: 600; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}

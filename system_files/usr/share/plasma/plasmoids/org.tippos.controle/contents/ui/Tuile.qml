import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
// Une commande : rond bleu = actif. Deux formes : une rangée (rond, nom, détail) ou « ronde » (grand rond, nom dessous).
// Clic sur le rond = activer ; clic sur le reste de la rangée = ouvrir les réglages, s'il y en a.
Item {
    id: t
    property string titre
    property string detail
    property string icone
    property bool actif: false
    property bool compacte: false
    property bool ronde: false
    property bool absente: false         // matériel introuvable
    signal bascule()
    signal details()
    readonly property bool clair: Kirigami.Theme.textColor.hslLightness < .5
    readonly property int cote: Math.round((ronde ? 56 : 42) * Math.min(1.25, legende.echelle))
    implicitWidth: 64
    implicitHeight: ronde ? cote + 8 + legende.implicitHeight : Math.max(58, textes.implicitHeight + 16)

    Rectangle {
        anchors.fill: parent; radius: 14; visible: !t.ronde
        color: Kirigami.Theme.textColor
        opacity: zone.containsMouse ? (t.clair ? .06 : .08) : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
    }
    MouseArea { id: zone; anchors.fill: parent; hoverEnabled: true; onClicked: t.compacte ? t.bascule() : t.details() }
    Item {
        id: cercle
        width: t.cote; height: t.cote
        x: t.ronde ? Math.round((t.width - width) / 2) : 10
        y: t.ronde ? 0 : Math.round((t.height - height) / 2)
        scale: rond.pressed || (t.compacte && zone.pressed) ? .93 : 1
        Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
        Image { anchors { centerIn: parent; verticalCenterOffset: 4 } width: Math.round(parent.width * 1.6); height: width; source: "../icones/lueur.svg"; sourceSize: Qt.size(width, height); visible: opacity > 0; opacity: plein.opacity }
        Rectangle {
            anchors.fill: parent; radius: width / 2
            color: Kirigami.Theme.textColor
            opacity: rond.containsMouse || (t.compacte && zone.containsMouse) ? (t.clair ? .15 : .20) : t.clair ? .09 : .12
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }
        Rectangle {
            id: plein
            anchors.fill: parent; radius: width / 2
            gradient: Gradient { GradientStop { position: 0; color: rond.containsMouse ? "#7a9aff" : "#6a8dff" } GradientStop { position: 1; color: rond.containsMouse ? "#5f7bff" : "#4f6dff" } }
            opacity: t.actif ? 1 : 0
            Behavior on opacity { enabled: t.Window.active; NumberAnimation { duration: Kirigami.Units.shortDuration * 1.5 } }      // pas pendant l'ouverture
        }
        Rectangle { anchors { fill: parent; margins: -4 } radius: width / 2; color: "transparent"; border { width: 2; color: "#6a8dff" } visible: cercle.activeFocus }
        Icone { anchors.centerIn: parent; nom: t.icone; taille: t.ronde ? 25 : 21; color: t.actif ? "white" : Kirigami.Theme.textColor; opacity: t.absente ? .45 : t.actif ? 1 : .88 }
        MouseArea { id: rond; anchors.fill: parent; hoverEnabled: true; onClicked: t.bascule() }
        activeFocusOnTab: true
        Keys.onSpacePressed: t.bascule()
        Keys.onReturnPressed: t.bascule()
        Accessible.role: Accessible.CheckBox; Accessible.name: t.titre; Accessible.description: t.detail; Accessible.focusable: true; Accessible.checkable: true; Accessible.checked: t.actif; Accessible.onPressAction: t.bascule()
    }
    Texte {
        id: legende
        visible: t.ronde
        anchors { top: cercle.bottom; topMargin: 8; left: parent.left; right: parent.right }
        text: t.titre.replace(/ (?=[^ ]*$)/, "\n")      // toujours deux lignes : les quatre noms restent alignés
        px: 13; font.weight: 600; lineHeight: .98
        horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
        opacity: t.actif ? 1 : t.clair ? .84 : .78
    }
    Column {
        id: textes
        visible: !t.ronde
        anchors { left: cercle.right; leftMargin: 13; right: fleche.visible ? fleche.left : parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 1
        Texte { width: parent.width; text: t.titre; px: 15; font.weight: 650; wrapMode: Text.Wrap }
        Texte { width: parent.width; visible: text.length > 0; text: t.detail; px: 13; second: true; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
    }
    Icone { id: fleche; visible: !t.ronde && !t.compacte; nom: "chevron"; taille: 18; opacity: zone.containsMouse ? .8 : t.clair ? .5 : .35; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } }
}

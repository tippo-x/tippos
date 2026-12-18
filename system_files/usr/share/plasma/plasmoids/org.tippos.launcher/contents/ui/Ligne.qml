import QtQuick
import org.kde.kirigami as Kirigami

// Une ligne de résultat. « grand » : le meilleur résultat ; « reponse » : le résultat d'un calcul ou d'une conversion.
Item {
    id: ligne
    property string titre
    property string sous
    property var icone
    property string glyphe               // pictogramme TippOS (actions, web), posé sur une pastille
    property bool grand: false
    property bool reponse: false
    property bool courant: false
    property string aide
    // Lecteur d'écran : une ligne de liste, nommée par son titre et sa précision
    Accessible.role: Accessible.ListItem
    Accessible.name: titre + (sous !== "" ? ", " + sous : "")
    Accessible.selected: courant
    Accessible.onPressAction: active()
    signal active()
    signal montrer(var item)
    signal devient()
    signal part()

    readonly property int cote: grand ? 56 : 36
    readonly property color encre: courant ? "white" : Kirigami.Theme.textColor
    implicitHeight: Math.max(grand ? 88 : 56, textes.implicitHeight + (grand ? 32 : 16))
    height: implicitHeight
    onCourantChanged: if (courant) { devient(); montrer(ligne); }
    Component.onCompleted: if (courant) devient()
    Component.onDestruction: part()

    Rectangle {
        anchors.fill: parent
        radius: ligne.grand ? 18 : 14
        color: Kirigami.Theme.textColor
        opacity: zone.containsMouse ? (Kirigami.Theme.textColor.hslLightness > .5 ? .10 : .07) : (ligne.grand ? .06 : 0)
    }
    Rectangle {
        anchors.fill: parent
        radius: ligne.grand ? 18 : 14
        visible: ligne.courant
        gradient: Gradient { GradientStop { position: 0; color: "#5676fb" } GradientStop { position: 1; color: "#3c59ee" } }
    }
    Item {
        id: image
        readonly property bool la: ligne.glyphe !== "" || vignette.valid
        anchors { left: parent.left; leftMargin: ligne.grand ? 16 : 12; verticalCenter: parent.verticalCenter }
        width: la ? ligne.cote : 0; height: ligne.cote
        Kirigami.Icon { id: vignette; width: ligne.cote; height: width; visible: ligne.glyphe === ""; source: ligne.glyphe === "" ? ligne.icone : ""; roundToIconSize: false; animated: false }
        Rectangle {
            anchors.fill: parent; visible: ligne.glyphe !== ""
            radius: Math.round(width * .28)
            color: Qt.alpha(ligne.encre, ligne.courant ? .22 : .11)
            Icone { anchors.centerIn: parent; nom: ligne.glyphe; taille: ligne.grand ? 28 : 20; color: ligne.encre }
        }
    }
    Column {
        id: textes
        anchors { left: image.right; leftMargin: !image.la ? 4 : ligne.grand ? 16 : 14; right: touche.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: ligne.grand ? 3 : 1
        Texte {
            width: parent.width
            text: ligne.titre
            color: ligne.encre
            elide: Text.ElideRight; maximumLineCount: ligne.grand ? 2 : 1; wrapMode: ligne.grand ? Text.Wrap : Text.NoWrap
            px: ligne.reponse ? (ligne.grand ? 34 : 18) : (ligne.grand ? 21 : 15)
            font.weight: ligne.reponse || ligne.grand ? 700 : 600
        }
        Texte { width: parent.width; visible: text.length > 0; text: ligne.sous; color: ligne.encre; opacity: ligne.courant ? .92 : Kirigami.Theme.textColor.hslLightness > .5 ? .8 : .72; elide: Text.ElideRight; maximumLineCount: 1; px: ligne.grand ? 14 : 13 }
    }
    // Ce que fait Entrée sur la ligne choisie ; sa place est réservée, rien ne bouge quand la sélection change.
    Row {
        id: touche
        anchors { right: parent.right; rightMargin: ligne.grand ? 18 : 14; verticalCenter: parent.verticalCenter }
        spacing: 8
        opacity: ligne.courant ? 1 : 0
        Texte { visible: ligne.grand && text !== ""; text: ligne.aide; color: "white"; px: 13; font.weight: 600; anchors.verticalCenter: parent.verticalCenter }
        Icone { nom: "entree"; taille: 18; color: "white"; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: zone; anchors.fill: parent; hoverEnabled: true; onClicked: ligne.active() }
}

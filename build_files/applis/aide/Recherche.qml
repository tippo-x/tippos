import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl

// Champ de recherche : verre arrondi, loupe, et une croix pour effacer
TextField {
    id: champ
    property var pal
    property string effacer
    implicitHeight: 44; leftPadding: 46; rightPadding: 48; topPadding: 0; bottomPadding: 0
    verticalAlignment: TextInput.AlignVCenter
    color: pal.texte; placeholderTextColor: Qt.alpha(pal.texte, pal.texte.hslLightness > .5 ? .64 : .78); selectByMouse: true; selectionColor: Qt.alpha(pal.accent, .55); selectedTextColor: pal.texte
    font { pixelSize: 15; weight: Font.Medium; hintingPreference: Font.PreferNoHinting }
    Keys.onEscapePressed: text = ""
    Accessible.searchEdit: true; Accessible.name: placeholderText
    background: Rectangle {
        readonly property bool sombre: champ.pal.texte.hslLightness > .5
        radius: height / 2
        color: Qt.alpha("white", sombre ? (champ.activeFocus ? .11 : .08) : champ.activeFocus ? .85 : .65)
        border { width: champ.activeFocus ? 1.5 : 1; color: champ.activeFocus ? Qt.alpha("#6a8dff", .75) : Qt.alpha(champ.pal.texte, .12) }
        Behavior on color { ColorAnimation { duration: Systeme.sortie } }
        IconImage { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 19; height: 19; source: "glyphes/loupe.svg"; sourceSize: Qt.size(38, 38); color: champ.pal.texte; opacity: .6 }
    }
    BoutonRond { pal: champ.pal; glyphe: "croix"; taille: 28; text: champ.effacer; visible: champ.text.length > 0; focusPolicy: Qt.NoFocus; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } onClicked: { champ.text = ""; champ.forceActiveFocus(); } }
}

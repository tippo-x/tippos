import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
// Petit bouton rond avec un seul dessin (supprimer, effacer…) ; `text` est son nom, montré au survol et lu par les lecteurs d'écran
Button {
    id: b
    property var pal
    property string glyphe
    property int taille: 34
    property color encre: pal.texte
    implicitWidth: taille; implicitHeight: taille; padding: 0
    Accessible.name: text
    ToolTip.visible: hovered; ToolTip.text: text; ToolTip.delay: 600
    contentItem: Item {
        IconImage { anchors.centerIn: parent; width: Math.round(b.taille * .53); height: width; source: "glyphes/" + b.glyphe + ".svg"; sourceSize: Qt.size(width * 2, width * 2); color: b.encre; opacity: b.enabled ? .82 : .35 }
    }
    background: Rectangle {
        radius: height / 2; color: Qt.alpha(b.pal.texte, b.hovered ? .17 : .11); border { width: 1; color: Qt.alpha(b.pal.texte, .08) }
        opacity: b.enabled ? (b.down ? .75 : 1) : .5
        Rectangle { visible: b.visualFocus; anchors { fill: parent; margins: -3 } radius: height / 2; color: "transparent"; border { width: 2; color: Qt.alpha(b.pal.accent, .8) } }
    }
    scale: down ? .95 : 1
    Behavior on scale { NumberAnimation { duration: Systeme.sortie } }
}

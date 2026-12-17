import QtQuick
import QtQuick.Controls.impl
import "dessins.js" as Des

// Un geste de la visite « Découvrir » : à essayer, puis à cocher (toute la ligne se clique)
Ligne {
    id: c
    property var app
    property var geste
    readonly property bool fait: app.faits.indexOf(geste.id) >= 0
    readonly property var dessin: Des.GESTES[geste.id] ?? ["etoile", "bleu"]
    pal: app.pal
    implicitHeight: 76
    glyphe: dessin[0]; teinte: dessin[1]
    titre: app.tr(geste.titre); detail: Des.COURT[geste.id] ? app.tr(Des.COURT[geste.id]) : app.tr(geste.texte)
    info: app.tr(geste.texte)
    cliquable: true
    Accessible.role: Accessible.CheckBox; Accessible.checkable: true; Accessible.checked: fait
    Accessible.description: info
    onClic: app.basculer(geste.id)
    Column { width: c.app.colonneTouches; spacing: 5; anchors.verticalCenter: parent.verticalCenter
        Repeater { model: c.geste.touches; delegate: Touches { required property string modelData; app: c.app; combo: modelData } } }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; radius: 14
        color: "transparent"; border { width: 1.5; color: Qt.alpha(c.app.pal.texte, c.fait ? 0 : .32) }
        Rectangle { anchors.fill: parent; radius: 14; color: Qt.alpha(c.app.pal.ok, .20); opacity: c.fait ? 1 : 0; scale: c.fait ? 1 : .6
            Behavior on opacity { NumberAnimation { duration: Systeme.entree } } Behavior on scale { NumberAnimation { duration: Systeme.entree; easing.type: Easing.OutCubic } }
            IconImage { anchors.centerIn: parent; width: 17; height: 17; source: "glyphes/coche.svg"; sourceSize: Qt.size(34, 34); color: c.app.pal.ok } }
    }
}

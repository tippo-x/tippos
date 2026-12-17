import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.impl
import "dessins.js" as Des

// Une fiche « Comment faire » : une ligne qui s'ouvre sur 2 à 5 étapes, et des boutons qui ouvrent le bon endroit
Item {
    id: c
    property var app
    property var fiche
    readonly property bool estLigne: true
    readonly property bool premiere: { for (const x of parent ? parent.children : []) if (x.estLigne && x.visible) return x === c; return true; }
    readonly property bool ouverte: app.ouverte === fiche.id
    readonly property var dessin: Des.FICHES[fiche.id] ?? ["document", "gris"]
    width: parent ? parent.width : 0
    implicitHeight: tete.height + corps.height
    Rectangle { visible: !c.premiere; height: 1; color: Qt.alpha(c.app.pal.texte, .08); anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: 70; rightMargin: 16 } }
    Item { id: tete; width: parent.width; height: ligne.height
        Ligne {
            id: ligne
            implicitHeight: 58
            pal: c.app.pal; glyphe: c.dessin[0]; teinte: c.dessin[1]; titre: c.app.tr(c.fiche.titre); cliquable: true
            Accessible.expandable: true; Accessible.expanded: c.ouverte
            onClic: c.app.ouverte = c.ouverte ? "" : c.fiche.id
            IconImage { width: 18; height: 18; source: "glyphes/chevron.svg"; sourceSize: Qt.size(36, 36); color: c.app.pal.texte; opacity: .5; rotation: c.ouverte ? 90 : 0; Behavior on rotation { NumberAnimation { duration: Systeme.entree; easing.type: Easing.OutCubic } } }
        }
    }
    Item {
        id: corps
        anchors.top: tete.bottom; width: parent.width; clip: true
        height: c.ouverte ? contenu.height : 0
        Behavior on height { NumberAnimation { duration: Systeme.entree; easing.type: Easing.OutCubic } }
        Loader {
            id: contenu
            width: parent.width; active: c.ouverte || corps.height > 0
            opacity: c.ouverte ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Systeme.entree } }
            sourceComponent: Column {
                leftPadding: 70; rightPadding: 16; topPadding: 2; bottomPadding: 18; spacing: 10
                Repeater {
                    model: c.app.tr(c.fiche.etapes)
                    delegate: RowLayout {
                        required property string modelData
                        required property int index
                        width: contenu.width - 86; spacing: 12
                        Rectangle { Layout.alignment: Qt.AlignTop; implicitWidth: 22; implicitHeight: 22; radius: 11; color: Qt.alpha(c.app.pal.texte, .10)
                            Text { anchors.centerIn: parent; text: index + 1; font { pixelSize: 12; weight: Font.Bold; hintingPreference: Font.PreferNoHinting } color: c.app.pal.texte } }
                        Text { Layout.fillWidth: true; Layout.topMargin: 2; Layout.alignment: Qt.AlignTop; text: modelData; wrapMode: Text.Wrap; color: Qt.alpha(c.app.pal.texte, .86); font { pixelSize: 14; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } }
                    }
                }
                Flow {
                    width: contenu.width - 86; topPadding: 4; spacing: 8
                    Repeater {
                        model: c.fiche.actions
                        delegate: Bouton {
                            required property var modelData
                            required property int index
                            pal: c.app.pal; principal: index === 0
                            text: c.app.tr(modelData.label)
                            onClicked: c.app.lancer(modelData.id)
                        }
                    }
                }
            }
        }
    }
}

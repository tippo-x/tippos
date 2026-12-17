import QtQuick
import QtQuick.Shapes
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
// Une rangée de vignettes de même taille, une seule active : l'aperçu dans le cadre, le nom dessous.
// options : [{ v, label, note, lettres, taille, famille }] ; ou curseur: taille en px ; ou couleurs: [rouge, vert, bleu] (faux = peu visible)
Row {
    id: c
    property var pal
    property var options: []
    property string courant: ""
    property string sujet                      // le nom du réglage, pour les lecteurs d'écran
    property int largeur: 112
    signal choisi(string v)
    spacing: 10; topPadding: 5; bottomPadding: 3
    Accessible.role: Accessible.Grouping; Accessible.name: sujet
    function aller(i) { const b = cases.itemAt(i); if (b) b.forceActiveFocus(Qt.TabFocusReason); }
    Repeater {
        id: cases
        model: c.options
        AbstractButton {
            id: b
            required property var modelData
            required property int index
            readonly property bool choisie: modelData.v === c.courant
            width: c.largeur; height: scene.height + 8 + noms.height
            padding: 0; text: modelData.label
            onClicked: c.choisi(modelData.v)
            Keys.onReturnPressed: click()
            Keys.onEnterPressed: click()
            Keys.onLeftPressed: c.aller(index - 1)
            Keys.onRightPressed: c.aller(index + 1)
            Accessible.role: Accessible.RadioButton; Accessible.name: [c.sujet, text, modelData.note ?? ""].filter(x => x).join(", "); Accessible.checkable: true; Accessible.checked: choisie
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            contentItem: Item {
                Rectangle {
                    id: scene
                    width: parent.width; height: 70; radius: 14
                    color: Qt.alpha(c.pal.texte, b.down ? .15 : b.hovered ? .11 : .07)
                    border { width: 1; color: Qt.alpha(c.pal.texte, .16) }
                    // Contour du choix courant : le dégradé d'accent, évidé pour laisser voir le verre
                    Shape {
                        anchors.fill: parent; opacity: b.choisie ? 1 : 0; visible: opacity > 0
                        preferredRendererType: Shape.CurveRenderer
                        Behavior on opacity { NumberAnimation { duration: Systeme.entree } }
                        ShapePath {
                            strokeWidth: -1; fillRule: ShapePath.OddEvenFill
                            fillGradient: LinearGradient { x1: 0; y1: 0; x2: 0; y2: scene.height; GradientStop { position: 0; color: "#7a9aff" } GradientStop { position: 1; color: "#4f6dff" } }
                            PathRectangle { x: 0; y: 0; width: scene.width; height: scene.height; radius: 14 }
                            PathRectangle { x: 3; y: 3; width: scene.width - 6; height: scene.height - 6; radius: 11 }
                        }
                    }
                    Rectangle { visible: b.visualFocus; anchors { fill: parent; margins: -5 } radius: 19; color: "transparent"; border { width: 2; color: c.pal.texte } }
                    // Coche : le choix se voit aussi sans la couleur
                    Rectangle {
                        anchors { right: parent.right; top: parent.top; margins: -5 } width: 22; height: 22; radius: 11
                        scale: b.choisie ? 1 : .5; opacity: b.choisie ? 1 : 0
                        Behavior on scale { NumberAnimation { duration: Systeme.entree; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: Systeme.entree } }
                        gradient: Gradient { GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
                        IconImage { anchors.centerIn: parent; width: 14; height: 14; source: "glyphes/coche.svg"; sourceSize: Qt.size(28, 28) }
                    }
                    Text { anchors.centerIn: parent; visible: !!b.modelData.lettres; text: b.modelData.lettres ?? ""; color: c.pal.texte
                        font { pixelSize: b.modelData.taille ?? 20; family: b.modelData.famille ?? Qt.application.font.family; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting } }
                    Image { anchors.centerIn: parent; visible: !!b.modelData.curseur; source: visible ? "curseur.svg" : ""; width: b.modelData.curseur ?? 0; height: width; sourceSize: Qt.size(width * 2, width * 2) }
                    Row { anchors.centerIn: parent; spacing: 7; visible: !!b.modelData.couleurs
                        Repeater { model: b.modelData.couleurs ?? []
                            Rectangle { required property var modelData; required property int index
                                readonly property color teinte: ["#f2554f", "#3fb768", "#4b86f5"][index]
                                width: 18; height: 18; radius: 9; color: modelData ? teinte : "transparent"
                                border { width: modelData ? 0 : 2; color: teinte } } }
                    }
                }
                Column {
                    id: noms
                    anchors { top: scene.bottom; topMargin: 8 } width: parent.width; spacing: 1
                    Text { width: parent.width; text: b.text; color: c.pal.texte; opacity: b.choisie ? 1 : .82; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter
                        font { pixelSize: 13; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting } }
                    Text { width: parent.width; visible: text !== ""; text: b.modelData.note ?? ""; color: Qt.alpha(c.pal.texte, .7); wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter
                        font { pixelSize: 12; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } }
                }
            }
        }
    }
}

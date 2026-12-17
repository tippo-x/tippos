import QtQuick
import QtQuick.Controls.impl
import "dessins.js" as Des

// Un raccourci écrit en petites touches : "Meta+Shift+T" donne Win, Maj, T
Row {
    id: r
    property var app
    property string combo: ""
    property bool allume: false
    spacing: 5
    Accessible.role: Accessible.StaticText; Accessible.name: combo.split("+").map(k => app.nomTouche(k)).join(" + ")
    Repeater {
        model: r.combo ? r.combo.split("+") : []
        delegate: Rectangle {
            id: k
            required property string modelData
            readonly property var signe: Des.SIGNES[modelData]
            readonly property bool sombre: r.app.pal.texte.hslLightness > .5
            height: 28; width: Math.max(28, signe ? 0 : Math.ceil(tx.implicitWidth) + 16); radius: 8
            // le bord du bas, plus épais, donne le relief d'une vraie touche
            color: r.allume ? "#3552d8" : sombre ? Qt.alpha("white", .10) : Qt.alpha(r.app.pal.texte, .20)
            Rectangle {
                anchors { fill: parent; bottomMargin: 2 } radius: 7
                gradient: r.allume ? vif : null
                color: k.sombre ? Qt.alpha("white", .13) : "white"
                border { width: 1; color: r.allume ? Qt.alpha("white", .28) : k.sombre ? Qt.alpha("white", .13) : Qt.alpha(r.app.pal.texte, .10) }
                Gradient { id: vif; GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
                Text { id: tx; anchors.centerIn: parent; visible: !k.signe; text: k.signe ? "" : r.app.nomTouche(k.modelData); font { pixelSize: 13; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting } color: r.allume ? "white" : r.app.pal.texte }
                IconImage { anchors.centerIn: parent; visible: !!k.signe; width: 17; height: 17; source: k.signe ? "glyphes/" + k.signe[0] + ".svg" : ""; sourceSize: Qt.size(34, 34); rotation: k.signe ? k.signe[1] : 0; color: r.allume ? "white" : r.app.pal.texte }
            }
        }
    }
}

import QtQuick

// Un raccourci écrit en petites touches : "Meta+Shift+T" donne Super, Maj, T
Row {
    id: r
    property var app
    property string combo: ""
    property bool allume: false
    spacing: 4
    Repeater {
        model: r.combo ? r.combo.split("+") : []
        delegate: Rectangle {
            required property string modelData
            height: 24; width: Math.max(24, tx.implicitWidth + 14); radius: 7
            color: r.allume ? Qt.alpha(r.app.pal.accent, .30) : Qt.alpha(r.app.pal.texte, .09)
            border { width: 1; color: r.allume ? r.app.pal.accent : Qt.alpha(r.app.pal.texte, .18) }
            Behavior on color { ColorAnimation { duration: 120 } }
            Text { id: tx; anchors.centerIn: parent; text: r.app.nomTouche(modelData); font.pixelSize: 12; font.weight: Font.DemiBold; color: r.app.pal.texte }
        }
    }
}

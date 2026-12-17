import QtQuick
import QtQuick.Controls.Basic
Button {
    id: b
    property bool principal: false
    property var pal
    implicitHeight: 34; leftPadding: 17; rightPadding: 17; topPadding: 0; bottomPadding: 0
    font { pixelSize: 14; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting }
    contentItem: Text { text: b.text; font: b.font; color: b.principal ? "white" : b.pal.texte; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; opacity: b.enabled ? 1 : .45 }
    background: Rectangle {
        radius: height / 2
        gradient: b.principal ? plein : null
        color: Qt.alpha(b.pal.texte, b.hovered ? .17 : .11)
        border { width: 1; color: b.principal ? Qt.alpha("white", .20) : Qt.alpha(b.pal.texte, .08) }
        opacity: b.enabled ? (b.down ? .75 : b.principal && b.hovered ? .92 : 1) : .5
        Gradient { id: plein; GradientStop { position: 0; color: "#5676fb" } GradientStop { position: 1; color: "#3c59ee" } }
        Rectangle { visible: b.visualFocus; anchors { fill: parent; margins: -3 } radius: height / 2; color: "transparent"; border { width: 2; color: Qt.alpha(b.pal.accent, .8) } }
    }
    scale: down ? .97 : 1
    Behavior on scale { enabled: Systeme.animations; NumberAnimation { duration: 90 } }
}

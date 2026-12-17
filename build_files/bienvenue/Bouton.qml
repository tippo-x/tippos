import QtQuick
import QtQuick.Controls.Basic
Button {
    id: b
    property bool principal: false
    property var pal
    implicitHeight: 40; implicitWidth: Math.max(96, implicitContentWidth + leftPadding + rightPadding)
    leftPadding: 22; rightPadding: 22; topPadding: 0; bottomPadding: 0
    font { pixelSize: 15; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting }
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    contentItem: Text { text: b.text; font: b.font; color: b.principal ? "white" : b.pal.texte; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; opacity: b.enabled ? 1 : .55 }
    background: Rectangle {
        radius: height / 2
        gradient: b.principal ? plein : null
        color: Qt.alpha(b.pal.texte, b.hovered ? .16 : .10)
        border { width: 1; color: b.principal ? Qt.alpha("white", .20) : Qt.alpha(b.pal.texte, .07) }
        opacity: b.enabled ? (b.down ? .78 : b.principal && b.hovered ? .92 : 1) : .45
        Gradient { id: plein; GradientStop { position: 0; color: "#5676fb" } GradientStop { position: 1; color: "#3c59ee" } }
        Rectangle { visible: b.visualFocus; anchors { fill: parent; margins: -4 } radius: height / 2; color: "transparent"; border { width: 2; color: Qt.alpha(b.pal.texte, .7) } }
    }
    scale: down ? .97 : 1
    Behavior on scale { ScaleAnimator { duration: b.pal.k * 120; easing.type: Easing.OutCubic } }
}

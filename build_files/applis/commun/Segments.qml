import QtQuick
// Choix entre quelques vues ou réglages : modele = ["Aperçu", "Essayer"], choix = numéro ; flèches du clavier comprises
Rectangle {
    id: s
    property var pal
    property var modele: []
    property int choix: 0
    signal choisi(int i)
    implicitWidth: rang.width + 6; implicitHeight: 38; radius: 19
    color: Qt.alpha(pal.texte, .07)
    function aller(i) { if (i >= 0 && i < modele.length && i !== choix) { choix = i; choisi(i); } }
    activeFocusOnTab: true
    Keys.onLeftPressed: aller(choix - 1)
    Keys.onRightPressed: aller(choix + 1)
    Accessible.role: Accessible.PageTabList
    Rectangle {
        readonly property Item cible: cases.count > s.choix ? cases.itemAt(s.choix) : null
        x: 3 + (cible ? cible.x : 0); y: 3; width: cible ? cible.width : 0; height: 32; radius: 16
        color: s.pal.texte.hslLightness > .5 ? Qt.alpha(s.pal.texte, .15) : Qt.alpha("white", .88); border { width: 1; color: Qt.alpha(s.pal.texte, .08) }
        Behavior on x { enabled: Systeme.animations; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on width { enabled: Systeme.animations; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    }
    Row { id: rang; x: 3; y: 3
        Repeater { id: cases; model: s.modele
            Item { width: txt.implicitWidth + 34; height: 32
                Text { id: txt; anchors.centerIn: parent; text: modelData; color: s.pal.texte; opacity: index === s.choix ? 1 : .68; font { pixelSize: 14; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { s.forceActiveFocus(Qt.MouseFocusReason); s.aller(index); } }
                Accessible.role: Accessible.PageTab; Accessible.name: modelData; Accessible.selected: index === s.choix; Accessible.onPressAction: s.aller(index)
            }
        }
    }
    Rectangle { visible: s.activeFocus && s.focusReason !== Qt.MouseFocusReason; anchors { fill: parent; margins: -3 } radius: height / 2; color: "transparent"; border { width: 2; color: Qt.alpha(s.pal.accent, .8) } }
}

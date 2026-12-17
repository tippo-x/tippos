import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
// Une ligne d'un Groupe : tuile, titre, une phrase courte, et à droite une valeur ou une action (Bouton, Interrupteur…)
//   icone : vraie icône d'appli ; glyphe + teinte : dessin TippOS ; info : l'explication longue, au survol et au clavier
//   dessous : contenu en plus sous le texte (barre d'avancement, message d'erreur)
Item {
    id: l
    property var pal
    property string icone
    property string glyphe
    property string teinte: "bleu"
    property string titre
    property string detail
    property color couleurDetail: Qt.alpha(pal.texte, pal.texte.hslLightness > .5 ? .6 : .72)
    property string valeur
    property string info
    property bool cliquable: false
    signal clic()
    default property alias action: droite.data
    property alias dessous: bas.data
    readonly property bool estLigne: true
    readonly property bool avecTuile: icone !== "" || glyphe !== ""
    readonly property bool premiere: { for (const c of parent ? parent.children : []) if (c.estLigne && c.visible) return c === l; return true; }
    width: parent ? parent.width : 0
    implicitHeight: Math.max(64, rang.implicitHeight + 22)
    activeFocusOnTab: cliquable || info !== ""
    Keys.onReturnPressed: if (cliquable) clic()
    Keys.onSpacePressed: if (cliquable) clic()
    Accessible.role: cliquable ? Accessible.Button : Accessible.StaticText
    Accessible.name: titre; Accessible.description: [detail, valeur, info].filter(x => x).join(". ")
    Accessible.onPressAction: if (cliquable) clic()
    Rectangle { visible: !l.premiere; height: 1; color: Qt.alpha(l.pal.texte, .08); anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: l.avecTuile ? 70 : 16; rightMargin: 16 } }
    Rectangle { anchors { fill: parent; margins: 5 } radius: 11; color: Qt.alpha(l.pal.texte, zone.pressed ? .10 : .06); opacity: l.activeFocus || l.cliquable && survol.hovered ? 1 : 0; border { width: l.activeFocus ? 2 : 0; color: Qt.alpha(l.pal.accent, .8) } Behavior on opacity { enabled: Systeme.animations; NumberAnimation { duration: 110 } } }
    HoverHandler { id: survol }
    MouseArea { id: zone; anchors.fill: parent; enabled: l.cliquable; cursorShape: Qt.PointingHandCursor; onClicked: l.clic() }
    ToolTip.visible: info !== "" && (survol.hovered || activeFocus); ToolTip.text: info; ToolTip.delay: 600
    RowLayout {
        id: rang
        anchors { left: parent.left; right: parent.right; leftMargin: 16; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 14
        Tuile { visible: l.avecTuile; icone: l.icone; glyphe: l.glyphe; teinte: l.teinte; Layout.alignment: Qt.AlignVCenter }
        ColumnLayout { spacing: 2; Layout.fillWidth: true
            Text { text: l.titre; color: l.pal.texte; Layout.fillWidth: true; wrapMode: Text.Wrap; font { pixelSize: 15; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting } }
            Text { text: l.detail; visible: text !== ""; color: l.couleurDetail; Layout.fillWidth: true; wrapMode: Text.Wrap; font { pixelSize: 13; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } }
            Column { id: bas; Layout.fillWidth: true; visible: children.length > 0; topPadding: childrenRect.height > 0 ? 6 : 0 }
        }
        Row { spacing: 14; Layout.alignment: Qt.AlignVCenter
        // Row ignore ce qui est vide ou masqué : la valeur reste collée au bord quand il n'y a pas de bouton
        Text { text: l.valeur; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, l.width * .5); visible: text !== ""; color: Qt.alpha(l.pal.texte, l.pal.texte.hslLightness > .5 ? .62 : .72); horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; font { pixelSize: 14; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } }
        Row { id: droite; anchors.verticalCenter: parent.verticalCenter; spacing: 8 }
        }
    }
}

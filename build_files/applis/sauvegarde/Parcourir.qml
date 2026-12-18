import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
// Une sauvegarde ouverte : ses dossiers et ses fichiers, pour en reprendre un. La liste est paresseuse : un dossier peut contenir des milliers de fichiers.
ListView {
    id: v
    property var f                              // la fenêtre (Main.qml)
    readonly property var pal: f.pal
    function reculer() { if (f.rchemin === "") { f.rid = ""; f.rmessage = ""; } else f.parcourir(f.rid, f.parent(f.rchemin)); }
    property Item avant: null                   // le bouton qui a ouvert cette page : le clavier y revient en sortant
    function viser() { const i = visible ? headerItem?.retour : avant; if (i) i.forceActiveFocus(Qt.OtherFocusReason); }
    onVisibleChanged: Qt.callLater(viser)
    Keys.onEscapePressed: reculer()
    clip: true; boundsBehavior: Flickable.StopAtBounds
    model: f.entrees; keyNavigationEnabled: false
    // Sans « ligne courante », qui prendrait le clavier à chaque nouvelle liste
    onCurrentIndexChanged: currentIndex = -1
    onCountChanged: { currentIndex = -1; if (visible) Qt.callLater(viser); }
    ScrollBar.vertical: ScrollBar { id: sb; policy: ScrollBar.AsNeeded; padding: 3; width: 11
        contentItem: Rectangle { radius: 3; color: v.pal.texte; opacity: sb.active && sb.size < 1 ? .32 : 0; Behavior on opacity { NumberAnimation { duration: Systeme.entree } } } }

    // Le cadre commun, derrière les lignes
    Groupe { parent: v.contentItem; z: -1; pal: v.pal; x: 28; width: v.width - 56; visible: v.count > 0
        y: v.headerItem ? v.headerItem.y + v.headerItem.height : 0; height: v.contentHeight - (v.headerItem ? v.headerItem.height : 0) - 28 }

    header: Item {
        width: v.width; height: haut.height + 18
        property alias retour: retour
        Column { id: haut; x: 28; y: 8; width: parent.width - 56; spacing: 14
            Row { spacing: 16; width: parent.width
                Button { id: retour; width: 40; height: 40; anchors.verticalCenter: parent.verticalCenter; padding: 0
                    text: v.f.rchemin === "" ? v.f.t("Back", "Retour", "戻る") : v.f.t("Up", "Dossier parent", "上の階層")
                    onClicked: v.reculer()
                    Keys.onReturnPressed: click()
                    ToolTip.visible: hovered; ToolTip.text: text; ToolTip.delay: 600
                    background: Rectangle { radius: 20; color: Qt.alpha(v.pal.texte, retour.down ? .22 : retour.hovered ? .17 : .11); border { width: 1; color: Qt.alpha(v.pal.texte, .08) }
                        Rectangle { visible: retour.visualFocus; anchors { fill: parent; margins: -3 } radius: height / 2; color: "transparent"; border { width: 2; color: Qt.alpha(v.pal.accent, .8) } } }
                    contentItem: Item { IconImage { anchors.centerIn: parent; width: 20; height: 20; source: "glyphes/precedent.svg"; sourceSize: Qt.size(40, 40); color: v.pal.texte } }
                }
                Column { width: parent.width - 56; spacing: 3
                    Text { width: parent.width; text: v.f.rchemin === "" ? v.f.t("Home", "Dossier personnel", "ホーム") : v.f.rchemin.split("/").pop(); color: v.pal.texte; elide: Text.ElideMiddle
                        font { pixelSize: 27; weight: Font.Bold; letterSpacing: -.6; hintingPreference: Font.PreferNoHinting } Accessible.role: Accessible.Heading; Accessible.name: text }
                    Text { width: parent.width; elide: Text.ElideMiddle; color: Qt.alpha(v.pal.texte, v.pal.texte.hslLightness > .5 ? .64 : .78); font { pixelSize: 14; weight: Font.Medium; hintingPreference: Font.PreferNoHinting }
                        text: v.f.t("As it was on %1", "Tel qu’il était %1", "%1 の状態").arg(v.f.l === 1 ? v.f.leJour(v.f.rdate) : v.f.jourTexte(v.f.rdate))
                            + (v.f.rchemin.includes("/") ? "  ·  " + v.f.rchemin.split("/").slice(0, -1).join(" › ") : "") }
                }
            }
            Groupe { pal: v.pal; width: parent.width; visible: v.f.rmessage !== ""
                Ligne { pal: v.pal; visible: v.f.rmessage === "ok"; glyphe: "coche"; teinte: "lagon"; titre: v.f.t("It’s back", "C’est restauré", "復元しました")
                    detail: v.f.t("Next to the original: “%1”", "À côté de l’original : « %1 »", "元の場所の横：「%1」").arg(v.f.rcopie); couleurDetail: Qt.alpha(v.pal.texte, .72); Accessible.role: Accessible.AlertMessage
                    Bouton { pal: v.pal; visible: v.f.rdossier !== "" || v.f.demo !== ""; text: v.f.t("Show it", "Voir le fichier", "表示する"); onClicked: Systeme.detacher(["xdg-open", v.f.rdossier]) } }
                Ligne { pal: v.pal; visible: v.f.rmessage === "erreur"; glyphe: "alerte"; teinte: "orange"; titre: v.f.t("That didn’t work", "Ça n’a pas marché", "うまくいきませんでした")
                    detail: v.f.t("Nothing was changed.", "Rien n’a été modifié.", "何も変更されていません。"); couleurDetail: v.pal.alerte; Accessible.role: Accessible.AlertMessage }
                Ligne { pal: v.pal; visible: v.f.rmessage === "attente"; titre: v.f.t("Copying…", "Copie en cours…", "コピー中…")
                    Attente { pal: v.pal } }
            }
            Text { visible: v.count === 0 && !v.f.lecture; width: parent.width; topPadding: 40; horizontalAlignment: Text.AlignHCenter; color: Qt.alpha(v.pal.texte, v.pal.texte.hslLightness > .5 ? .64 : .78); text: v.f.t("This folder is empty", "Ce dossier est vide", "このフォルダーは空です")
                font { pixelSize: 15; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } }
        }
    }
    footer: Item { width: 1; height: 28 }
    delegate: Item {
        id: d
        required property var modelData
        required property int index
        readonly property bool dossier: modelData.type === "dossier"
        width: v.width; height: lg.height
        Rectangle { visible: d.index > 0; height: 1; color: Qt.alpha(v.pal.texte, .08); anchors { left: parent.left; right: parent.right; leftMargin: 98; rightMargin: 44 } }
        Item { x: 28; width: parent.width - 56; Ligne { id: lg; pal: v.pal; glyphe: d.dossier ? "dossier" : "document"; teinte: d.dossier ? "bleu" : "gris"; titre: d.modelData.nom; cliquable: d.dossier
            valeur: d.dossier ? "" : v.f.taille(d.modelData.taille)
            onClic: v.f.parcourir(v.f.rid, v.f.joindre(v.f.rchemin, d.modelData.nom))
            Bouton { pal: v.pal; text: v.f.t("Restore", "Restaurer", "復元"); Accessible.name: text + " " + d.modelData.nom; onClicked: v.f.restaurer(v.f.joindre(v.f.rchemin, d.modelData.nom)) } } }
    }
}

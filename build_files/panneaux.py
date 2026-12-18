"""Panneaux TippOS : zone d'icônes, réseau, volume, Bluetooth, presse-papiers, batterie, aperçus du Dock. Mêmes programmes que KDE, autre dessin.
  panneaux.py panneaux <dossier des sources> <version de Plasma>      (voir panneaux.sh)
  panneaux.py presse-papiers <copie du module org.kde.plasma.private.clipboard>
  panneaux.py dock <sources de plasma-desktop>                        (après dock.py)
Si KDE a modifié un passage visé, on s'arrête avec son nom et l'image garde les panneaux d'origine."""
import re, sys
sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(__file__)))
try: import mesures as M
except Exception as e: sys.exit(f"mesures.py illisible ({e}) : les panneaux gardent ceux de KDE")

def lire(f):
    try: return open(f, encoding="utf-8").read()
    except OSError: sys.exit(f"{f} introuvable : KDE a déplacé ce fichier")
def ecrire(f, s): open(f, "w", encoding="utf-8", newline="\n").write(s)
def changer(f, *paires):
    """(ancien, nouveau) : présent une seule fois ; (ancien, nouveau, n) : exactement n fois. « ancien » peut être un motif compilé."""
    s = lire(f)
    for p in paires:
        a, b, n = (*p, 1)[:3]
        vu = len(a.findall(s)) if isinstance(a, re.Pattern) else s.count(a)
        if vu != n: sys.exit(f"{f} a changé : {(a.pattern if isinstance(a, re.Pattern) else a)[:90]!r} trouvé {vu} fois au lieu de {n}")
        s = a.sub(lambda m, b=b: b, s) if isinstance(a, re.Pattern) else s.replace(a, b)
    ecrire(f, s)
def souple(f, *paires):
    """Comme changer, pour un détail de finition : si KDE a changé le passage, avertissement bruyant et le panneau garde le dessin d'origine (rien n'est écrit)."""
    try: changer(f, *paires)
    except SystemExit as e: print(f"::warning title=TippOS::{e} : ce détail garde le dessin d'origine")
def exiger(f, noms):                                 # ce que nos dessins attendent du programme d'origine
    s = lire(f)
    for n in noms.split():
        if not re.search(rf"(?<!\w){re.escape(n)}(?!\w)", s): sys.exit(f"{f} a changé : {n!r} introuvable")

# ======================================================================== Pièces communes, copiées dans chaque panneau
P = {}
P["TipTexte"] = '''import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
// Texte TippOS : taille en pixels à 100 %, suivie par le grand texte de « Confort ».
Text {
    property real px: 14
    property bool second: false
    readonly property real echelle: Math.max(1, Math.min(1.5, Kirigami.Theme.defaultFont.pointSize / 10))
    color: Kirigami.Theme.textColor
    opacity: second ? .6 : 1
    textFormat: Text.PlainText
    font.family: Kirigami.Theme.defaultFont.family
    font.pixelSize: Math.round(px * 2 * echelle) / 2
    font.weight: 500
    font.letterSpacing: -(px >= 17 ? .022 : .006) * px * echelle
    property bool chiffres: /^[\\d\\s.,:]+$/.test(text)
    font.features: chiffres ? ({ "tnum": 1 }) : ({})
    font.hintingPreference: Font.PreferNoHinting
    renderType: Screen.devicePixelRatio % 1 === 0 ? Text.NativeRendering : Text.QtRendering
    verticalAlignment: Text.AlignVCenter
}
'''
P["TipTrace"] = '''import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
// Pictogramme au trait (24 px, trait de 1,9) choisi d'après le nom d'icône ; un nom inconnu vient du thème, en une seule couleur.
Item {
    id: i
    property var nom
    property real taille: 18
    property color couleur: Kirigami.Theme.textColor
    readonly property string court: typeof nom === "string" ? nom.replace(/-(rtl|ltr|symbolic)(?=-|$)/g, "") : ""
    readonly property string trace: {
        const n = court;
        if (n === "go-previous") return "M14.5 6l-6 6 6 6";
        if (n === "configure") return "M18.82 13.05L20.83 14.19L19.79 16.70L17.56 16.08L16.08 17.56L16.70 19.79L14.19 20.83L13.05 18.82L10.95 18.82L9.81 20.83L7.30 19.79L7.92 17.56L6.44 16.08L4.21 16.70L3.17 14.19L5.18 13.05L5.18 10.95L3.17 9.81L4.21 7.30L6.44 7.92L7.92 6.44L7.30 4.21L9.81 3.17L10.95 5.18L13.05 5.18L14.19 3.17L16.70 4.21L16.08 6.44L17.56 7.92L19.79 7.30L20.83 9.81L18.82 10.95ZM9.1 12a2.9 2.9 0 1 0 5.8 0a2.9 2.9 0 1 0 -5.8 0";
        if (n === "application-menu" || n === "view-more") return "M5.5 12h.01M12 12h.01M18.5 12h.01";
        if (n === "expand") return "M6.5 9.5l5.5 5.5l5.5 -5.5";
        if (n === "collapse") return "M6.5 14.5l5.5 -5.5l5.5 5.5";
        if (n === "network-disconnect" || n === "window-close" || n.startsWith("edit-clear-locationbar")) return "M7 7l10 10M17 7L7 17";
        if (n === "network-connect") return "M9 7.5V4M15 7.5V4M6.5 7.5h11v3.5a5.5 5.5 0 0 1 -11 0zM12 16.5v4";
        if (n === "list-add") return "M12 5.5v13M5.5 12h13";
        if (n === "edit-clear-history" || n.startsWith("edit-delete")) return "M4.5 7h15M9.5 7V4.5h5V7M6.5 7l1 13h9l1 -13";
        if (n === "view-barcode-qr") return "M4.5 4.5h5v5h-5zM14.5 4.5h5v5h-5zM4.5 14.5h5v5h-5zM14.5 14.5h1.5M19.5 14.5v5h-5v-1.5";
        if (n === "folder") return "M3.5 7.5a2 2 0 0 1 2 -2h3.8l2 2.5h7.2a2 2 0 0 1 2 2v7a2 2 0 0 1 -2 2h-13a2 2 0 0 1 -2 -2z";
        if (n === "document-share") return "M12 15V4M8 7.5l4 -4l4 4M5.5 12v7.5h13V12";
        if (n === "document-edit") return "M5 19l1 -4L15.5 5.5l3 3L9 18zM13.5 7.5l3 3";
        if (n === "edit-copy") return "M9 9h10.5v10.5H9zM15 9V4.5H4.5V15H9";
        if (n === "window-pin") return "M9 4h6l-.8 6l3.3 3.5h-11L9.8 10zM12 13.5V20";
        if (n === "search") return "M4.5 11a6.5 6.5 0 1 0 13 0a6.5 6.5 0 1 0 -13 0M16 16l4 4";
        if (n === "system-run") return "M9 6l8.5 6L9 18z";
        if (n === "dialog-ok") return "M6 12.5l4 4l8 -9";
        if (n === "starred" || n === "non-starred") return "M12 4l2.5 5.2l5.6 .7l-4.1 3.9l1.1 5.6L12 16.7l-5.1 2.7L8 13.8L3.9 9.9l5.6 -.7z";
        if (n === "audio-headset" || n === "audio-headphones") return "M4.5 17v-4a7.5 7.5 0 0 1 15 0v4M4.5 14.5h3v5h-3zM16.5 14.5h3v5h-3z";
        if (n === "input-gaming") return "M7.5 8h9a4.5 4.5 0 0 1 4.4 5.5l-.7 3a2 2 0 0 1 -3.5 .8L15 15H9l-1.7 2.3a2 2 0 0 1 -3.5 -.8l-.7 -3A4.5 4.5 0 0 1 7.5 8zM8 10v3M6.5 11.5h3M16 11.5h.01";
        if (n === "input-mouse") return "M12 3.5a5.5 5.5 0 0 1 5.5 5.5v6a5.5 5.5 0 0 1 -11 0V9A5.5 5.5 0 0 1 12 3.5zM12 7v3";
        if (n === "input-keyboard") return "M3 6.5h18v11H3zM7 10.5h.01M10.5 10.5h.01M14 10.5h.01M17.5 10.5h.01M8 14h8";
        if (n === "phone" || n === "smartphone") return "M9 3h6a2 2 0 0 1 2 2v14a2 2 0 0 1 -2 2H9a2 2 0 0 1 -2 -2V5a2 2 0 0 1 2 -2zM11 18h2";
        if (n === "computer" || n === "laptop" || n === "computer-laptop") return "M5.5 5.5h13v10h-13zM3 18.5h18";
        if (n === "audio-card" || n === "audio-speakers") return "M7 3.5h10v17H7zM9 14a3 3 0 1 0 6 0a3 3 0 1 0 -6 0M12 7h.01";
        if (n === "audio-input-microphone") return "M12 3.5a3 3 0 0 1 3 3v5a3 3 0 0 1 -6 0v-5a3 3 0 0 1 3 -3zM5.5 11.5a6.5 6.5 0 0 0 13 0M12 18v3";
        if (n === "tippos-essai-micro") return "M4 10.5v3M8 7.5v9M12 4.5v15M16 8v8M20 10.5v3";
        if (n === "tippos-tasse") return "M4.5 9.5h12v5.3a4.2 4.2 0 0 1 -4.2 4.2H8.7a4.2 4.2 0 0 1 -4.2 -4.2zM16.5 11h1.1a2.3 2.3 0 0 1 0 4.6h-1.3M8.4 3.7v2.5M12.6 3.7v2.5";
        if (n === "edit-paste" || n === "klipper") return "M8.5 5.5h-2v15h11v-15h-2M9 3.5h6v4H9z";
        if (n === "network-wireless-hotspot") return "M12 13.5v7M12 12h.01M8.5 15.5a5 5 0 1 1 7 0M5.8 18.2a9 9 0 1 1 12.4 0";
        if (n === "emblem-pause") return "M9 6v12M15 6v12";
        return "";
    }
    readonly property bool points: court === "application-menu" || court === "view-more"
    implicitWidth: taille; implicitHeight: taille
    Loader {
        anchors.centerIn: parent
        active: i.trace !== ""
        sourceComponent: Shape {
            width: 24; height: 24
            scale: i.taille / 24
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: i.couleur; strokeWidth: i.points ? 3 : 1.9
                fillColor: i.court === "starred" ? i.couleur : "transparent"
                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathSvg { path: i.trace }
            }
        }
    }
    Loader {
        anchors.fill: parent
        active: i.trace === "" && !!i.nom
        sourceComponent: Kirigami.Icon {
            source: i.court !== "" ? i.court + "-symbolic" : i.nom
            fallback: i.court !== "" ? i.court : "application-x-executable-symbolic"
            isMask: i.court !== ""; color: i.couleur; roundToIconSize: false; animated: false
        }
    }
}
'''
P["TipRond"] = '''import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
// Bouton rond : cible de 32 px, rond visible de 30. « nu » : sans fond au repos, plus pâle.
T.Button {
    id: b
    property bool nu: false
    property int cote: 32
    property real taille: 18
    implicitWidth: cote; implicitHeight: cote
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    opacity: enabled ? 1 : .3
    Accessible.name: text.replace(/&(?!&)/g, "")
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    background: Item {
        Rectangle {
            anchors { fill: parent; margins: 1 }
            radius: height / 2
            color: Qt.alpha(Kirigami.Theme.textColor, (b.nu ? 0 : .10) + (b.down || b.checked ? .12 : b.hovered ? .08 : 0))
            border { width: b.visualFocus ? 2 : 0; color: (Kirigami.Theme.textColor.hslLightness > .5 ? "#9bb0ff" : "#3b5bdb") }
        }
    }
    contentItem: Item { TipTrace { anchors.centerIn: parent; nom: b.icon.name; taille: b.taille; opacity: b.nu && !b.hovered && !b.visualFocus && !b.checked ? .45 : 1 } }
}
'''
P["TipCarte"] = '''import QtQuick
import org.kde.kirigami as Kirigami
// Même carte que dans le centre de contrôle : un voile blanc en clair, jamais du gris
Rectangle {
    readonly property bool clair: Kirigami.Theme.textColor.hslLightness < .5
    radius: 18
    color: clair ? Qt.rgba(1, 1, 1, .5) : Qt.alpha(Kirigami.Theme.textColor, .06)
    border { width: clair ? 1 : 0; color: Qt.rgba(.915, .916, .92, .525) }
}
'''
P["TipSurbrillance"] = '''import QtQuick
import org.kde.kirigami as Kirigami
// Rangée survolée ou choisie
Rectangle {
    property bool hovered: false
    property bool pressed: false
    radius: 14
    color: Qt.alpha(Kirigami.Theme.textColor, pressed ? .13 : .08)
}
'''
P["TipSection"] = '''import QtQuick
import QtQuick.Templates as T
// Titre de groupe
T.Control {
    id: s
    property alias text: t.text
    leftPadding: 10; rightPadding: 10; topPadding: 14; bottomPadding: 4
    implicitWidth: 100
    implicitHeight: visible ? topPadding + bottomPadding + t.implicitHeight : 0
    Accessible.role: Accessible.Heading; Accessible.name: text
    contentItem: TipTexte { id: t; px: 12; font.weight: 600; opacity: .5; elide: Text.ElideRight }
}
'''
P["TipEntete"] = '''import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
// Haut ou bas d'un panneau, sans fond ; « carte » : posé sur une surface claire
T.ToolBar {
    id: e
    property bool carte: false
    padding: carte ? 6 : 0; leftPadding: 0; rightPadding: 0          // mêmes marges à gauche que les rangées sous la carte
    implicitWidth: contentWidth + leftPadding + rightPadding
    implicitHeight: contentHeight > 0 ? contentHeight + topPadding + bottomPadding : 0
    background: TipCarte { visible: e.carte }
}
'''
P["TipInterrupteur"] = '''import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
// Rangée avec interrupteur : pictogramme dans un rond (bleu = actif), nom, interrupteur
T.Switch {
    id: s
    property string titre: text
    property string sous
    readonly property bool rangee: icon.name !== ""
    implicitWidth: 240
    implicitHeight: Math.max(rangee ? 52 : 44, textes.implicitHeight + 12)
    leftPadding: rangee ? 58 : 10; rightPadding: 64
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    opacity: enabled ? 1 : .45
    Accessible.name: titre
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    background: Rectangle { radius: 14; color: Qt.alpha(Kirigami.Theme.textColor, s.down ? .10 : s.hovered ? .05 : 0); border { width: s.visualFocus ? 2 : 0; color: (Kirigami.Theme.textColor.hslLightness > .5 ? "#9bb0ff" : "#3b5bdb") } }
    contentItem: Item {
        Column {
            id: textes
            width: parent.width
            anchors.verticalCenter: parent.verticalCenter
            TipTexte { width: parent.width; text: s.titre; px: 14.5; font.weight: 600; elide: Text.ElideRight; wrapMode: Text.Wrap; maximumLineCount: 2 }
            TipTexte { width: parent.width; text: s.sous; visible: text !== ""; px: 13; second: true; elide: Text.ElideRight; wrapMode: Text.Wrap; maximumLineCount: 3 }
        }
    }
    Rectangle {
        visible: s.rangee
        x: s.mirrored ? s.width - width - 10 : 10; anchors.verticalCenter: parent.verticalCenter
        width: 36; height: 36; radius: 18
        color: Qt.alpha(Kirigami.Theme.textColor, .12)
        Rectangle {
            anchors.fill: parent; radius: 18; opacity: s.checked ? 1 : 0
            gradient: Gradient { GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }
        TipTrace { anchors.centerIn: parent; nom: s.icon.name; taille: 20; couleur: s.checked ? "white" : Kirigami.Theme.textColor }
    }
    indicator: Rectangle {
        x: s.mirrored ? 10 : s.width - width - 10; y: Math.round((s.height - height) / 2)
        implicitWidth: 42; implicitHeight: 26; radius: 13
        color: Qt.alpha(Kirigami.Theme.textColor, .18)
        Rectangle {
            anchors.fill: parent; radius: 13; opacity: s.checked ? 1 : 0
            gradient: Gradient { GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }
        Rectangle { x: bouton.x; y: 4; width: 20; height: 20; radius: 10; color: Qt.rgba(0, 0, .08, .22) }
        Rectangle {
            id: bouton
            x: s.visualPosition > .5 ? 19 : 3; y: 3; width: 20; height: 20; radius: 10; color: "white"
            Behavior on x { NumberAnimation { duration: Kirigami.Units.shortDuration * 1.2; easing.type: Easing.OutCubic } }
        }
    }
}
'''
P["TipOnglets"] = '''import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
// Choix entre deux ou trois vues : une gélule qui glisse
T.TabBar {
    id: o
    implicitWidth: 200; implicitHeight: 36
    padding: 3; spacing: 0
    contentItem: ListView {
        model: o.contentModel
        currentIndex: o.currentIndex
        spacing: 0; interactive: false; orientation: ListView.Horizontal; boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: Kirigami.Units.longDuration; highlightResizeDuration: 0
        highlight: Rectangle { radius: height / 2; color: Kirigami.Theme.textColor.hslLightness > .5 ? Qt.alpha(Kirigami.Theme.textColor, .17) : Qt.rgba(1, 1, 1, .85) }
    }
    background: Rectangle { radius: height / 2; color: Qt.alpha(Kirigami.Theme.textColor, .08) }
}
'''
P["TipOnglet"] = '''import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
T.TabButton {
    id: t
    implicitWidth: 60; implicitHeight: 30
    padding: 6
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    Accessible.name: text.replace(/&(?!&)/g, "")
    background: Rectangle { radius: height / 2; color: "transparent"; border { width: t.visualFocus ? 2 : 0; color: (Kirigami.Theme.textColor.hslLightness > .5 ? "#9bb0ff" : "#3b5bdb") } }
    contentItem: TipTexte { text: t.text; px: 13.5; font.weight: 600; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; elide: Text.ElideRight; opacity: t.checked ? 1 : t.hovered ? .85 : .7 }
}
'''
P["TipRadio"] = '''import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
T.RadioButton {
    id: r
    implicitWidth: 28 + Math.ceil(nom.implicitWidth) + 2; implicitHeight: 28
    leftPadding: mirrored ? 0 : 28; rightPadding: mirrored ? 28 : 0
    hoverEnabled: true
    indicator: Rectangle {
        x: r.mirrored ? r.width - width : 0; y: Math.round((r.height - height) / 2)
        implicitWidth: 18; implicitHeight: 18; radius: 9
        color: "transparent"
        border { width: 1.9; color: r.checked ? "transparent" : Qt.alpha(Kirigami.Theme.textColor, r.hovered ? .6 : .4) }
        Rectangle {
            anchors.fill: parent; radius: 9; visible: r.checked
            gradient: Gradient { GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
            Rectangle { anchors.centerIn: parent; width: 7; height: 7; radius: 3.5; color: "white" }
        }
    }
    contentItem: TipTexte { id: nom; text: r.text.replace(/&&/g, "&").replace(/<[^>]*>/g, "").replace(/&amp;/g, "&"); px: 14.5; font.weight: 600; elide: Text.ElideRight }
}
'''
P["TipMuet"] = '''import QtQuick
import QtQuick.Templates as T
// Le haut-parleur, au bout du curseur : couper ou remettre le son
T.Button {
    id: b
    x: parent && parent.mirrored ? parent.width - width : 0
    z: 2
    width: 28; height: parent ? parent.height : 32
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    Accessible.name: text !== "" ? text : i18nd("plasma_applet_org.kde.plasma.volume", "Mute")
    Accessible.checkable: true; Accessible.checked: b.checked
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    background: null
    contentItem: Item { TipTrace { x: 7; anchors.verticalCenter: parent.verticalCenter; nom: b.icon.name; taille: 16; couleur: "white"; opacity: b.hovered || b.visualFocus ? 1 : .92 } }
}
'''
P["TipRecherche"] = '''import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
T.TextField {
    id: c
    implicitWidth: 200; implicitHeight: 36
    leftPadding: 40; rightPadding: 36
    verticalAlignment: TextInput.AlignVCenter
    font.family: Kirigami.Theme.defaultFont.family; font.pixelSize: Math.round(14 * propre.echelle); font.weight: 500
    color: Kirigami.Theme.textColor
    selectionColor: "#4f6dff"; selectedTextColor: "white"
    selectByMouse: true
    placeholderText: i18nd("libplasma6", "Search…")
    inputMethodHints: Qt.ImhNoPredictiveText
    opacity: enabled ? 1 : .5
    Accessible.name: i18nd("libplasma6", "Search"); Accessible.searchEdit: true
    Shortcut { sequences: [StandardKey.Find]; onActivated: { c.forceActiveFocus(Qt.ShortcutFocusReason); c.selectAll(); } }
    background: Rectangle {
        radius: height / 2
        color: Qt.alpha(Kirigami.Theme.textColor, c.activeFocus ? .12 : .08)
    }
    TipTrace { x: 13; anchors.verticalCenter: parent.verticalCenter; taille: 17; nom: "search"; opacity: .6 }
    TipTexte { id: propre; x: c.leftPadding; width: c.width - 76; height: c.height; text: c.placeholderText; visible: c.text === "" && c.preeditText === ""; opacity: .55; elide: Text.ElideRight }
    TipRond { nu: true; anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter } visible: c.text !== ""; icon.name: "window-close"; text: i18nd("libplasma6", "Clear search"); taille: 15; onClicked: { c.clear(); c.accepted(); } }
}
'''
P["TipDefilement"] = '''import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
// Liste qui défile : la barre, fine, n'apparaît que pendant le mouvement
T.ScrollView {
    id: v
    clip: true
    contentWidth: availableWidth
    T.ScrollBar.vertical: T.ScrollBar {
        id: b
        parent: v
        x: v.mirrored ? 0 : v.width - width
        height: v.height
        visible: size < 1
        padding: 1
        implicitWidth: 7
        contentItem: Rectangle {
            implicitWidth: 5; radius: 2.5
            color: Qt.alpha(Kirigami.Theme.textColor, b.pressed ? .5 : .32)
            opacity: b.active ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
        }
    }
}
'''
P["TipVide"] = '''import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
// Rien à montrer : dessin, phrase, et le geste utile s'il y en a un
Column {
    id: v
    property string iconName
    property string text
    property string explanation
    property T.Action helpfulAction: null
    spacing: 6
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 56; height: 56; radius: 28
        color: Qt.alpha(Kirigami.Theme.textColor, .10)
        TipTrace { anchors.centerIn: parent; taille: 26; nom: v.iconName === "edit-none" ? "search" : v.iconName; opacity: .8 }
    }
    Item { width: 1; height: 4 }
    TipTexte { width: parent.width; text: v.text; px: 15; font.weight: 600; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap }
    TipTexte { width: parent.width; visible: text !== ""; text: v.explanation; px: 13; second: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap }
    Item { width: 1; height: 4; visible: geste.visible }
    TipBouton { id: geste; anchors.horizontalCenter: parent.horizontalCenter; visible: v.helpfulAction !== null && v.helpfulAction.enabled; action: v.helpfulAction }
}
'''
P["TipBouton"] = '''import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
// Bouton en gélule, texte seul
T.Button {
    id: b
    implicitWidth: Math.ceil(nom.implicitWidth) + 28; implicitHeight: 34
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    Accessible.name: text.replace(/&(?!&)/g, "")
    Keys.onReturnPressed: click()
    background: Rectangle { radius: height / 2; color: Qt.alpha(Kirigami.Theme.textColor, b.down ? .22 : b.hovered ? .17 : .10); border { width: b.visualFocus ? 2 : 0; color: (Kirigami.Theme.textColor.hslLightness > .5 ? "#9bb0ff" : "#3b5bdb") } }
    contentItem: TipTexte { id: nom; text: b.text.replace(/&(?=\\S)/g, ""); px: 13.5; font.weight: 600; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
}
'''
P["TipAction"] = '''import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
// Geste secondaire d'une rangée ouverte
T.Button {
    id: b
    implicitWidth: 200; implicitHeight: 34
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    Accessible.name: text.replace(/&(?!&)/g, "")
    Keys.onReturnPressed: click()
    background: Rectangle { radius: 10; color: Qt.alpha(Kirigami.Theme.textColor, b.down ? .13 : b.hovered || b.visualFocus ? .08 : 0); border { width: b.visualFocus ? 2 : 0; color: (Kirigami.Theme.textColor.hslLightness > .5 ? "#9bb0ff" : "#3b5bdb") } }
    contentItem: Item {
        TipTrace { id: p; x: 13; anchors.verticalCenter: parent.verticalCenter; nom: b.icon.name; taille: 18; opacity: .75 }
        TipTexte { anchors { left: p.right; leftMargin: 17; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: b.text; px: 14; elide: Text.ElideRight }
    }
}
'''
# Rangée qui s'ouvre (réseau, Bluetooth) : le programme de PlasmaExtras.ExpandableListItem, avec ce dessin
RANGEE = '''            RowLayout {
                id: mainRowLayout

                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.rightMargin: 4
                Layout.minimumHeight: Math.max(52, textes.implicitHeight + 12)
                spacing: 2

                Item {
                    id: listItemIcon
                    property var source
                    Layout.rightMargin: 10
                    implicitWidth: 36; implicitHeight: 36
                    Rectangle { anchors.fill: parent; radius: 18; color: Qt.alpha(Kirigami.Theme.textColor, .12) }
                    Rectangle {
                        anchors.fill: parent; radius: 18; opacity: listItem.actif ? 1 : 0
                        gradient: Gradient { GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
                        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                    }
                    TipTrace { anchors.centerIn: parent; taille: 20; nom: listItemIcon.source; couleur: listItem.actif ? "white" : Kirigami.Theme.textColor }
                    Kirigami.Icon { id: iconEmblem; visible: valid; anchors { right: parent.right; bottom: parent.bottom } width: 14; height: 14 }
                }
                ColumnLayout {
                    id: textes
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0
                    TipTexte {
                        id: listItemTitle
                        visible: text.length > 0
                        Layout.fillWidth: true
                        px: 14.5; font.weight: 600
                        textFormat: listItem.allowStyledText ? Text.StyledText : Text.PlainText
                        elide: Text.ElideRight; maximumLineCount: 1
                    }
                    TipTexte {
                        id: listItemSubtitle
                        visible: text.length > 0
                        Layout.fillWidth: true
                        px: 13; second: true
                        textFormat: listItem.allowStyledText ? Text.StyledText : Text.PlainText
                        elide: Text.ElideRight
                        maximumLineCount: listItem.subtitleCanWrap ? (listItem.subtitleMaximumLineCount === -1 ? 9 : listItem.subtitleMaximumLineCount) : 1
                        wrapMode: listItem.subtitleCanWrap ? Text.Wrap : Text.NoWrap
                    }
                }
                PlasmaComponents3.BusyIndicator { id: busyIndicator; visible: listItem.isBusy; Layout.maximumHeight: 22; Layout.maximumWidth: 22 }
                TipRond {
                    id: defaultActionButton
                    visible: listItem.defaultActionButtonAction && listItem.defaultActionButtonVisible && (!busyIndicator.visible || listItem.showDefaultActionButtonWhenBusy)
                    readonly property bool montre: listItem.ListView.isCurrentItem || listItem.expanded || hovered || visualFocus
                    opacity: montre ? (enabled ? 1 : .3) : 0
                    taille: 17
                    KeyNavigation.tab: expandToggleButton
                    KeyNavigation.right: expandToggleButton
                    KeyNavigation.down: expandToggleButton.KeyNavigation.down
                    Keys.onUpPressed: event => listItem.Keys.upPressed(event)
                    Accessible.name: action !== null ? action.text : ""
                    PlasmaComponents3.ToolTip { text: defaultActionButton.text }
                }
                TipRond {
                    id: expandToggleButton
                    nu: true
                    visible: listItem.hasExpandableContent
                    text: expandedView.expanded ? i18ndc("libplasma6", "@action:button", "Collapse") : i18ndc("libplasma6", "@action:button", "Expand")
                    icon.name: expandedView.expanded ? "collapse" : "expand"
                    Keys.onUpPressed: event => listItem.Keys.upPressed(event)
                    onClicked: listItem.toggleExpanded()
                    PlasmaComponents3.ToolTip { text: expandToggleButton.text }
                }
            }


            Item {
                id: expandedView
'''
def rangee(libplasma, vers):
    ecrire(vers, lire(f"{libplasma}/src/declarativeimports/plasmaextracomponents/qml/ExpandableListItem.qml"))
    exiger(vers, "listItemIcon iconEmblem listItemTitle listItemSubtitle defaultActionButton busyIndicator expandToggleButton expandedView hasExpandableContent isBusy subtitleCanWrap subtitleMaximumLineCount showDefaultActionButtonWhenBusy")
    changer(vers,
        (re.compile(r"            RowLayout \{\n\s*id: mainRowLayout\n.*?\n            Item \{\n\s*id: expandedView\n", re.S), RANGEE),
        ("    id: listItem\n", "    id: listItem\n    property bool actif: false          // TippOS : rond bleu\n"),
        ("delegate: PlasmaComponents3.ToolButton {", "delegate: TipAction {"),
        ("anchors.leftMargin: Kirigami.Units.gridUnit\n", "anchors.leftMargin: 0\n"), ("anchors.rightMargin: Kirigami.Units.gridUnit\n", "anchors.rightMargin: 0\n"),
        ("visible: actionsListLoader.visible && customContentLoader.visible\n", "visible: false\n"))

def pieces(dossier, cmake, prefixe, noms):
    """Copie les pièces dans un panneau et les ajoute à sa liste de fichiers."""
    for n in noms.split():
        if n in P: ecrire(f"{dossier}/{n}.qml", P[n])
    r = "    QML_SOURCES\n"; changer(cmake, (r, r + "".join(f"        {prefixe}{n}.qml\n" for n in noms.split())))
BASE = "TipTexte TipTrace TipRond TipCarte TipSurbrillance TipSection TipEntete TipInterrupteur TipOnglets TipOnglet TipRecherche TipDefilement TipVide TipBouton TipAction"

# ======================================================================== Zone d'icônes : le cadre de tous les panneaux
def zone(S):
    D = f"{S}/plasma-workspace/applets/systemtray"; Q = f"{D}/qml"
    pieces(Q, f"{D}/CMakeLists.txt", "qml/", "TipTexte TipTrace TipRond")
    exiger(f"{Q}/ExpandedRepresentation.qml", "hiddenLayout plasmoidContainer backAction setActiveApplet internalAction contextualActions HighPriority NormalPriority alwaysShowAsMenu configuration.pin footerHeight")
    exiger(f"{Q}/main.qml", "popupWindow hiddenLayout plasmoidContainer preloadedStorage systemTrayState")
    ecrire(f"{Q}/ExpandedRepresentation.qml", ZONE_CADRE)
    # Ordre des icônes : Plasma trie par catégorie puis par NOM AFFICHÉ (SortedSystemTrayModel::lessThanSystemTray) ; le nom de la batterie
    # change avec son état, donc sa place changeait d'un démarrage à l'autre. Rang fixe, à droite : batterie, réseau, son.
    changer(f"{D}/sortedsystemtraymodel.cpp",
        ("        return true;\n    }\n\n    const int categoriesComparison = compareCategoriesOrderly(left, right);\n    if (categoriesComparison == 0) {\n        return QSortFilterProxyModel::lessThan(left, right);",
         """        return true;
    }

    // TippOS : à droite, toujours dans cet ordre
    static const QStringList fin = {QStringLiteral("org.kde.plasma.battery"), QStringLiteral("org.kde.plasma.networkmanagement"), QStringLiteral("org.kde.plasma.volume")};
    const int leftRank = fin.indexOf(itemIdLeft.toString());
    const int rightRank = fin.indexOf(itemIdRight.toString());
    if (leftRank != rightRank) {
        return rightRank == -1 ? false : leftRank == -1 ? true : leftRank < rightRank;     // les autres d'abord, ces trois-là en dernier
    }

    const int categoriesComparison = compareCategoriesOrderly(left, right);
    if (categoriesComparison == 0) {
        return QSortFilterProxyModel::lessThan(left, right);"""))
    # Du son au réseau : la fenêtre et le titre changeaient d'un coup pendant que l'ancien contenu glissait encore dedans. Tout change ensemble.
    changer(f"{Q}/PlasmoidPopupsContainer.qml", ("const isTransitionEnabled = systemTrayState.expanded;", "const isTransitionEnabled = false; // TippOS"))
    # « Fermer la fenêtre contextuelle » s'affichait par-dessus le panneau à peine ouvert
    changer(f"{Q}/ExpanderArrow.qml", ("    activeFocusOnTab: true\n", "    activeFocusOnTab: true\n    active: !systemTrayState.expanded // TippOS\n"))
    # « Réseaux » (et chaque applet) était deux arrêts de tabulation : l'icône de la zone et l'applet qu'elle contient. L'icône reste le seul arrêt, dans la grille comme dans la barre.
    changer(f"{Q}/PlasmoidItem.qml", ("        target: plasmoidContainer.applet?.compactRepresentationItem ?? null\n        when: plasmoidContainer?.applet && plasmoidContainer.inHiddenLayout\n", "        target: plasmoidContainer.applet?.compactRepresentationItem ?? null\n        when: plasmoidContainer?.applet // TippOS\n"))
    exiger(f"{Q}/HiddenItemsView.qml", "ItemLoader hiddenModel itemCount layout")
    ecrire(f"{Q}/HiddenItemsView.qml", ZONE_GRILLE)
    changer(f"{Q}/main.qml",
        ("visualParent: root\n", "visualParent: root.vertical ? root : repere\n"),
        (re.compile(r"margin: \(Plasmoid\.containmentDisplayHints & PlasmaCore\.Types\.ContainmentPrefersFloatingApplets\) \? Kirigami\.Units\.largeSpacing : 0\n\s*Behavior on margin \{.*?\n            \}\n", re.S), "margin: Plasmoid.location === PlasmaCore.Types.Floating ? 0 : 12      // TippOS : détaché de la barre\n"),
        ("        Timer {\n            id: expandedSync\n", """        // TippOS : le panneau se centre sous la zone et s'arrête à 14 px du bord de l'écran (Plasma s'arrêterait à « margin »)
        Item {
            id: repere
            parent: root
            height: root.height
            function placer(): void {
                const f = root.Window.window;
                if (!f || root.vertical) return;
                const demi = expandedRepresentation.largeur / 2, milieu = root.mapToItem(null, root.width / 2, 0).x + f.x - root.Screen.virtualX;
                x = root.width / 2 + Math.max(14 + demi, Math.min(root.Screen.width - 14 - demi, milieu)) - milieu;
            }
        }
        Connections { target: systemTrayState; function onExpandedChanged() { repere.placer(); } function onActiveAppletChanged() { repere.placer(); } }
        Connections { target: root; function onWidthChanged() { Qt.callLater(repere.placer); } }

        Timer {
            id: expandedSync
"""),
        (re.compile(r"^import QtQuick\n", re.M), "import QtQuick\nimport QtQuick.Window\n"))
    # Icône d'appli masquée : rond de 48 px, nom dessous
    changer(f"{Q}/AbstractItem.qml",
        (re.compile(r"    RowLayout \{\n        anchors\.fill: abstractItem\n        anchors\.margins: abstractItem\.inHiddenLayout \? abstractItem\.margins : 0\n\s*spacing: Kirigami\.Units\.smallSpacing\n"),
         "    GridLayout {\n        anchors.fill: abstractItem\n        columns: abstractItem.inHiddenLayout ? 1 : 2\n        rowSpacing: 0; columnSpacing: Kirigami.Units.smallSpacing\n"),
        ("            id: iconContainer\n", """            id: iconContainer

            Rectangle {          // TippOS
                visible: abstractItem.inHiddenLayout
                z: -1; anchors.centerIn: parent; width: 48; height: 48; radius: 24
                color: Qt.alpha(Kirigami.Theme.textColor, iconContainer.pressed ? .24 : mouseArea.containsMouse || iconContainer.activeFocus ? .20 : .12)
                Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
            }
"""),
        ("abstractItem.inVisibleLayout ? root.itemSize : Kirigami.Units.iconSizes.medium\n", "abstractItem.inVisibleLayout ? root.itemSize : 22\n            Layout.topMargin: abstractItem.inHiddenLayout ? 13 : 0\n            Layout.bottomMargin: abstractItem.inHiddenLayout ? 20 : 0\n"),
        ("property alias text: label.text\n", "property string text\n"),
        ("        PlasmaComponents3.Label {\n            id: label\n", NOMS_COURTS + "        TipTexte {\n            id: label\n            text: abstractItem.inHiddenLayout ? mesure.nomCourt(abstractItem.text, abstractItem.itemId, abstractItem.width - 12) : abstractItem.text\n            px: 12.5; font.weight: 600; lineHeight: .95\n            horizontalAlignment: Text.AlignHCenter\n            Layout.fillHeight: true\n            Layout.leftMargin: 4; Layout.rightMargin: 4\n"),
        ("            verticalAlignment: Text.AlignVCenter\n", "            verticalAlignment: Text.AlignTop\n"),
        ("            textFormat: Text.PlainText\n            wrapMode: Text.Wrap\n", "            wrapMode: Text.NoWrap\n            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10\n"))

# Noms de la grille « Icônes masquées » : un nom court TippOS pour les outils du système ; les autres passent à la ligne entre les mots (jamais au milieu), deux lignes au plus.
NOMS_COURTS = '''        TextMetrics { id: mesure; font: label.font
        function nomCourt(nom, id, largeur) {
            const l = Qt.locale().name.slice(0, 2), i = l === "fr" ? 0 : l === "ja" ? 1 : 2, cle = id + " " + nom;
            const connus = [
                [/kscreen/i, ["Écran", "画面", "Display"]],
                [/devicenotifier/i, ["Disques", "ディスク", "Disks"]],
                [/kde ?connect/i, ["Téléphone", "スマホ", "Phone"]],
                [/drkonqi|crash|plantage|Configurer le rapport|クラッシュ/i, ["Rapports", "レポート", "Reports"]]];
            for (const c of connus) if (c[0].test(cle)) return c[1][i];
            mesure.text = nom;
            if (!nom.includes(" ") && mesure.advanceWidth > largeur && nom.includes("-")) return nom.replace("-", "-\\n");      // « Presse-papiers » : au trait d'union, plutôt qu'en plus petit
            let lignes = [""], mots = nom.replace(/\\s+/g, " ").trim().split(" "), coupe = false;
            for (let k = 0; k < mots.length; k++) {
                const dernier = lignes[lignes.length - 1], essai = dernier === "" ? mots[k] : dernier + " " + mots[k];
                mesure.text = essai;
                if (dernier === "" || mesure.advanceWidth <= largeur) lignes[lignes.length - 1] = essai;
                else if (lignes.length < 2) lignes.push(mots[k]);
                else { coupe = true; break; }
            }
            return lignes.join("\\n") + (coupe ? "…" : "");
        }
        }
'''

ZONE_GRILLE = '''pragma ComponentBehavior: Bound

import QtQuick
import org.kde.kirigami as Kirigami

// TippOS : les icônes masquées, quatre par rangée
Item {
    id: hiddenTasksView
    property alias layout: hiddenTasks
    readonly property real naturelle: Math.ceil(hiddenTasks.count / hiddenTasks.columns) * hiddenTasks.cellHeight - 8

    GridView {
        id: hiddenTasks
        readonly property int columns: 4
        readonly property int minimumColumns: 4
        readonly property int itemCount: model.count
        anchors { fill: parent; leftMargin: -8; rightMargin: -8 }
        Accessible.description: i18nc("@info:whatsthis accessible description for popup grid", "Grid with %1 items in %2 columns", hiddenTasks.count, columns)
        cellWidth: Math.floor(width / columns)
        cellHeight: 98
        currentIndex: -1
        interactive: contentHeight > height + 12
        clip: interactive
        pixelAligned: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.hiddenModel
        delegate: ItemLoader {
            width: hiddenTasks.cellWidth
            height: hiddenTasks.cellHeight
            Accessible.role: Accessible.ListItem
        }
        keyNavigationEnabled: true
        activeFocusOnTab: true
        KeyNavigation.up: hiddenTasksView.KeyNavigation.up
        onActiveFocusChanged: {
            if (activeFocus && currentIndex === -1) {
                currentIndex = 0
            } else if (!activeFocus && currentIndex >= 0) {
                currentIndex = -1
            }
        }
    }
}
'''
ZONE_CADRE = '''pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Window

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid

// TippOS : un seul cadre pour tous les panneaux. Marge de 20, titre de 27, boutons ronds, largeur de 360, hauteur du contenu.
Item {
    id: popup

    property alias hiddenLayout: hiddenItemsView.layout
    property alias plasmoidContainer: container

    readonly property Item appli: systemTrayState.activeApplet
    readonly property Item contenu: appli?.fullRepresentationItem ?? null
    readonly property int marge: Math.max(0, 20 - dialog.leftPadding)
    readonly property int margeHaut: Math.max(0, 20 - dialog.topPadding)
    readonly property int margeBas: Math.max(0, 20 - dialog.bottomPadding)
    // Un panneau qui n'est pas de TippOS garde la place qu'il demande
    readonly property bool deTippos: contenu !== null && contenu.tipposHauteur !== undefined
    readonly property int largeur: Math.round(Math.max(360 * titre.echelle, deTippos || contenu === null ? 0 : Math.min(520, contenu.Layout.minimumWidth + 40)))
    readonly property int utile: largeur - dialog.leftPadding - dialog.rightPadding
    readonly property real corps: contenu === null ? hiddenItemsView.naturelle
        : deTippos ? contenu.tipposHauteur
        : Math.max(260, Math.min(480, Math.max(contenu.Layout.minimumHeight, contenu.Layout.preferredHeight, contenu.implicitHeight)))
    readonly property int hauteur: Math.round(Math.min(margeHaut + 48 + corps + margeBas, 640 * titre.echelle, Screen.height - 110))

    Layout.preferredWidth: utile; Layout.minimumWidth: utile; Layout.maximumWidth: utile
    Layout.preferredHeight: hauteur; Layout.minimumHeight: hauteur; Layout.maximumHeight: hauteur

    readonly property string langue: Qt.locale().name.slice(0, 2)
    readonly property bool retourInterne: typeof systemTrayState.activeApplet?.backAction !== "undefined" && systemTrayState.activeApplet.backAction.enabled
    // La flèche de retour n'a de sens que si l'on vient de la grille
    property bool depuisGrille: false
    Connections {
        target: systemTrayState
        function onExpandedChanged() {
            if (!systemTrayState.expanded) popup.depuisGrille = false;
            else if (!systemTrayState.activeApplet) popup.depuisGrille = true;
        }
        function onActiveAppletChanged() { if (systemTrayState.expanded && !systemTrayState.activeApplet) popup.depuisGrille = true; }
    }

    RowLayout {
        id: trayHeading
        anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: popup.margeHaut; leftMargin: popup.marge; rightMargin: popup.marge }
        height: 32
        spacing: 4

        TipRond {
            id: backButton
            visible: systemTrayState.activeApplet && systemTrayState.activeApplet.expanded && (popup.hiddenLayout.itemCount > 0) && (popup.depuisGrille || popup.retourInterne)
            Layout.leftMargin: -1; Layout.rightMargin: 4
            icon.name: "go-previous"
            text: i18nc("@action:button", "Go Back")
            PlasmaComponents.ToolTip { text: backButton.text }
            KeyNavigation.down: hiddenItemsView.visible ? popup.hiddenLayout : container
            onClicked: if (popup.retourInterne) {
                systemTrayState.activeApplet?.backAction.trigger()
            } else {
                systemTrayState.setActiveApplet(null)
            }
        }

        TipTexte {
            id: titre
            Layout.fillWidth: true
            text: systemTrayState.activeApplet ? systemTrayState.activeApplet.plasmoid.title
                : popup.langue === "fr" ? "Icônes masquées" : popup.langue === "ja" ? "隠れているアイコン" : "Hidden icons"
            px: 27; font.weight: 700
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18
            maximumLineCount: 1
            elide: Text.ElideRight
            Accessible.role: Accessible.Heading; Accessible.name: text
        }

        Repeater {
            id: primaryActionButtons

            model: {
                if (actionsButton.applet === null) {
                    return [];
                }
                return actionsButton.applet.Plasmoid.contextualActions.filter(action => {
                    return !action.isSeparator && action.priority === PlasmaCore.Action.HighPriority;
                });
            }

            delegate: TipRond {
                id: actionButton
                required property int index
                required property PlasmaCore.Action modelData
                property PlasmaCore.Action qAction: modelData
                visible: qAction && qAction.visible
                enabled: qAction && qAction.enabled
                checkable: qAction && qAction.checkable
                checked: qAction && qAction.checked
                icon.name: qAction ? qAction.icon.name : ""
                text: qAction ? qAction.text : ""
                KeyNavigation.down: backButton.KeyNavigation.down
                PlasmaComponents.ToolTip { text: actionButton.text }
                onClicked: {
                    if (qAction) {
                        qAction.trigger();
                    }
                }
            }
        }

        TipRond {
            id: actionsButton
            visible: visibleActions > 0
            enabled: showAsMenu || (singleAction && singleAction.enabled)
            checked: showAsMenu ? configMenu.status !== PlasmaExtras.Menu.Closed : singleAction && singleAction.checked

            property QtObject applet: systemTrayState.activeApplet || root
            property int visibleActions: actions.length
            property PlasmaCore.Action singleAction: visibleActions === 1 && menuItemFactory.object ? menuItemFactory.object.action : null
            property bool showAsMenu: visibleActions > 1 || (singleAction !== null && singleAction.alwaysShowAsMenu === true)

            readonly property var actions: {
                if (!applet) {
                    return [];
                }
                return applet.plasmoid.contextualActions
                    .filter(action => {
                        return action.visible &&
                        action.priority === PlasmaCore.Action.NormalPriority &&
                        action !== applet.plasmoid.internalAction("configure");
                    })
                    .reduce((dstActions, action, i, srcActions) => {
                        if (!action.isSeparator) {
                            const prevAction = srcActions[i - 1];
                            if (prevAction?.isSeparator && dstActions.length > 0) {
                                dstActions.push(prevAction);
                            }
                            dstActions.push(action);
                        }
                        return dstActions;
                    }, []);
            }

            icon.name: singleAction && !showAsMenu ? singleAction.icon.name : "application-menu"
            checkable: showAsMenu || (singleAction && singleAction.checkable)
            text: (actionsButton.singleAction && !showAsMenu) ? actionsButton.singleAction.text : i18n("More actions")

            Accessible.role: (singleAction && !showAsMenu) ? Accessible.Button : Accessible.ButtonMenu
            KeyNavigation.down: backButton.KeyNavigation.down

            onToggled: {
                if (showAsMenu) {
                    if (checked) {
                        configMenu.openRelative();
                    } else {
                        configMenu.close();
                    }
                }
            }
            onClicked: {
                if (singleAction && !showAsMenu) {
                    singleAction.trigger();
                }
            }
            PlasmaComponents.ToolTip { text: actionsButton.text }
            PlasmaExtras.Menu {
                id: configMenu
                visualParent: actionsButton
                placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
            }
            Instantiator {
                id: menuItemFactory
                model: actionsButton.actions
                delegate: PlasmaExtras.MenuItem {
                    id: menuItem
                    required property PlasmaCore.Action modelData
                    action: modelData
                }
                onObjectAdded: (index, object) => {
                    configMenu.addMenuItem(object);
                }
                onObjectRemoved: (index, object) => {
                    configMenu.removeMenuItem(object)
                }
            }
        }
        TipRond {
            id: configureButton
            icon.name: "configure"
            visible: actionsButton.applet && actionsButton.applet.plasmoid.internalAction("configure")
            text: actionsButton.applet?.plasmoid.internalAction("configure")?.text ?? ""
            KeyNavigation.down: backButton.KeyNavigation.down
            PlasmaComponents.ToolTip { text: configureButton.visible ? configureButton.text.replace(/&(?=\\S)/g, "") : "" }
            onClicked: actionsButton.applet.plasmoid.internalAction("configure").trigger();
        }
        // « Garder ouvert » n'apparaît que s'il a déjà été choisi : il faut pouvoir revenir en arrière
        TipRond {
            id: pinButton
            visible: Plasmoid.configuration.pin
            checkable: true
            checked: Plasmoid.configuration.pin
            onToggled: Plasmoid.configuration.pin = checked
            icon.name: "window-pin"
            text: i18n("Keep Open")
            KeyNavigation.down: backButton.KeyNavigation.down
            PlasmaComponents.ToolTip { text: pinButton.text }
        }
    }

    Item {
        anchors { top: trayHeading.bottom; topMargin: 16; left: trayHeading.left; right: trayHeading.right; bottom: parent.bottom; bottomMargin: popup.margeBas }

        HiddenItemsView {
            id: hiddenItemsView
            anchors.fill: parent
            visible: !systemTrayState.activeApplet
            KeyNavigation.up: configureButton
            onVisibleChanged: {
                if (visible) {
                    layout.forceActiveFocus();
                    systemTrayState.oldVisualIndex = systemTrayState.newVisualIndex = -1;
                }
            }
        }

        PlasmoidPopupsContainer {
            id: container
            anchors.fill: parent
            clip: busy
            visible: systemTrayState.activeApplet
            KeyNavigation.up: configureButton
            KeyNavigation.backtab: configureButton
            onVisibleChanged: {
                if (visible) {
                    forceActiveFocus();
                }
            }
        }
    }
}
'''

# ======================================================================== Réseau
def reseau(S):
    D = f"{S}/plasma-nm/applet"
    pieces(D, f"{D}/CMakeLists.txt", "", BASE + " TipLigne"); rangee(f"{S}/libplasma", f"{D}/TipLigne.qml")
    changer(f"{D}/ConnectionItem.qml",
        ("PlasmaExtras.ExpandableListItem {\n    id: connectionItem\n", "TipLigne {\n    id: connectionItem\n    actif: model.ConnectionState === PlasmaNM.Enums.Activated\n"),
        ("PlasmaComponents3.TabBar {", "TipOnglets {"), ("PlasmaComponents3.TabButton {", "TipOnglet {", 2), ("implicitHeight: contentHeight\n", "implicitHeight: 36\n"),
        ("sourceComponent: PlasmaExtras.Highlight {", "sourceComponent: TipSurbrillance {", 2),
        # Affichage seulement : le nom enregistré (ItemUniqueName) ne change pas ; un nom choisi par la personne reste tel quel
        ("    title: model.ItemUniqueName\n", "    title: model.Type === PlasmaNM.Enums.Wired && /^(Wired connection|Connexion filaire|有線接続) \\d+$/.test(model.ItemUniqueName) ? \"Ethernet\" : model.ItemUniqueName\n"),
        ("        } else if (model.ConnectionState === PlasmaNM.Enums.Activated && showSpeed) {\n",
         "        } else if (model.ConnectionState === PlasmaNM.Enums.Activated && showSpeed && rxSpeed < 1024 && txSpeed < 1024) {\n            const l = Qt.locale().name.slice(0, 2);          // rien ne passe : « 0 o/s » n'apprend rien\n            return l === \"fr\" ? \"Connecté\" : l === \"ja\" ? \"接続済み\" : \"Connected\"\n        } else if (model.ConnectionState === PlasmaNM.Enums.Activated && showSpeed) {\n"),
        ("Layout.leftMargin: Kirigami.Units.gridUnit\n", "Layout.leftMargin: 0\n"), ("Layout.rightMargin: Kirigami.Units.gridUnit\n", "Layout.rightMargin: 0\n"))
    changer(f"{D}/DetailsText.qml", ("font: Kirigami.Theme.smallFont", "font.pixelSize: 13", 2), ("rowSpacing: Kirigami.Units.smallSpacing / 4", "rowSpacing: 2"))
    changer(f"{D}/ConnectionListPage.qml",
        ("    property alias count: connectionView.count\n", "    property alias count: connectionView.count\n    readonly property real tipposContenu: connectionView.contentHeight + (connectivityMessage.visible ? connectivityMessage.height : 0)\n"),
        ("PlasmaComponents3.ScrollView {", "TipDefilement {"), (re.compile(r"\n\s*PlasmaComponents3\.ScrollBar\.horizontal\.policy:[^\n]*"), ""),
        ("Margin: Kirigami.Units.smallSpacing * 2\n", "Margin: 0\n", 3), ("            spacing: Kirigami.Units.smallSpacing\n", "            spacing: 0\n"),
        ("section.delegate: PlasmaExtras.ListSectionHeader {", "section.delegate: TipSection {"), ("highlight: PlasmaExtras.Highlight { }", "highlight: TipSurbrillance { }"),
        ("width: connectionView.width - Kirigami.Units.smallSpacing * 4", "width: connectionView.width"), ("sourceComponent: PlasmaExtras.PlaceholderMessage {", "sourceComponent: TipVide {"))
    # « Connecté » ne s'écrit plus deux fois (titre de groupe puis ligne) ; la liste est posée sur une carte, comme celles du centre de contrôle et du volume
    souple(f"{D}/ConnectionListPage.qml",
        ("section.delegate: TipSection {\n", "section.delegate: TipSection {\n                visible: connectionView.count > 1\n"),
        ("            property int currentVisibleButtonIndex: -1\n", "            property int currentVisibleButtonIndex: -1\n            header: Item { implicitHeight: 6 }\n            footer: Item { implicitHeight: 6 }\n"
         "            TipCarte { parent: connectionView; z: -1; anchors.fill: parent; visible: connectionView.count > 0 }\n"))
    changer(f"{D}/PopupDialog.qml",
        ("    collapseMarginsHint: true\n", """    collapseMarginsHint: true

    // TippOS : hauteur du contenu, gardée entre deux ouvertures pour que le panneau ne change pas de taille pendant la recherche des réseaux
    property real tipposVue: 320
    readonly property real tipposListe: connectionListPage.tipposContenu
    onTipposListeChanged: if (mainWindow.expanded && connectionListPage.count > 0) tipposVue = tipposListe
    readonly property real tipposHauteur: stack.depth > 1 ? 360 : toolbar.implicitHeight + Math.max(60, tipposVue)
"""),
        ("    header: PlasmaExtras.PlasmoidHeading {", "    header: TipEntete {"), ("PlasmaComponents3.ToolButton {", "TipRond {"))
    exiger(f"{D}/Toolbar.qml", "displayWifiOffMessage displayWifiConnectingMessage displayWwanMessage displayplaneModeMessage hasConnections searchTextField EnabledConnections QrcaHandler administrativelyEnabled enableWireless enableWwan enableAirplaneMode airplaneModeEnabled hotspotSupported hotspotActive createHotspot stopHotspot hotspotConnectionPath setFilterFixedString wirelessHwEnabled wwanHwEnabled handler.scanning ContainmentDrawsPlasmoidHeading kcmAuthorized")
    ecrire(f"{D}/Toolbar.qml", RESEAU_HAUT)
RESEAU_HAUT = '''import QtQuick
import QtQuick.Layouts
import org.kde.kcmutils as KCMUtils
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.plasma.plasmoid

// TippOS : les interrupteurs en rangées sur une carte, la recherche seulement quand la liste est longue
ColumnLayout {
    id: toolbar

    readonly property var displayWifiOffMessage: !wifiSwitchButton.checked && wifiSwitchButton.visible
    readonly property var displayWifiConnectingMessage: wifiSwitchButton.checked && wifiSwitchButton.visible && searchTextField.text.length === 0
    readonly property var displayWwanMessage: !wwanSwitchButton.checked && wwanSwitchButton.visible
    readonly property var displayplaneModeMessage: planeModeSwitchButton.checked && planeModeSwitchButton.visible
    property bool hasConnections
    property alias searchTextField: searchTextField
    readonly property bool sansFil: availableDevices.wirelessDeviceAvailable || availableDevices.modemDeviceAvailable
    readonly property string langue: Qt.locale().name.slice(0, 2)
    function t(en, fr, ja) { return langue === "fr" ? fr : langue === "ja" ? ja : en; }
    // Une fois montré, le champ reste : taper ne doit pas le faire disparaître
    property int nombre: 0
    readonly property int vus: connectionListPage.count
    onVusChanged: if (searchTextField.text.length === 0) nombre = vus

    spacing: 12

    PlasmaNM.EnabledConnections {
        id: enabledConnections
        onWirelessEnabledChanged: wifiSwitchButton.checked = Qt.binding(() => wifiSwitchButton.administrativelyEnabled && enabledConnections.wirelessEnabled);
        onWwanEnabledChanged: wwanSwitchButton.checked = Qt.binding(() => wwanSwitchButton.administrativelyEnabled && enabledConnections.wwanEnabled);
    }
    PlasmaNM.QrcaHandler { id: qrca }

    TipCarte {
        Layout.fillWidth: true
        visible: toolbar.sansFil
        implicitHeight: rangs.implicitHeight + 12
        ColumnLayout {
            id: rangs
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
            spacing: 0
            TipInterrupteur {
                id: wifiSwitchButton
                Layout.fillWidth: true
                readonly property bool administrativelyEnabled: !PlasmaNM.Configuration.airplaneModeEnabled && availableDevices.wirelessDeviceAvailable && enabledConnections.wirelessHwEnabled
                checked: administrativelyEnabled && enabledConnections.wirelessEnabled
                enabled: administrativelyEnabled
                titre: "Wi-Fi"
                text: i18n("Enable Wi-Fi")
                icon.name: checked ? "network-wireless-on" : "network-wireless-off"
                visible: availableDevices.wirelessDeviceAvailable
                onToggled: handler.enableWireless(checked);
                PlasmaComponents3.BusyIndicator {
                    parent: wifiSwitchButton
                    anchors { right: parent.right; rightMargin: 62; verticalCenter: parent.verticalCenter }
                    width: 18; height: 18
                    visible: running
                    running: handler.scanning
                }
            }
            TipInterrupteur {
                id: wwanSwitchButton
                Layout.fillWidth: true
                readonly property bool administrativelyEnabled: !PlasmaNM.Configuration.airplaneModeEnabled && availableDevices.modemDeviceAvailable && enabledConnections.wwanHwEnabled
                checked: administrativelyEnabled && enabledConnections.wwanEnabled
                enabled: administrativelyEnabled
                titre: toolbar.t("Mobile data", "Données mobiles", "モバイルデータ")
                text: i18n("Enable mobile data")
                icon.name: administrativelyEnabled ? "network-mobile-on" : "network-mobile-off"
                visible: availableDevices.modemDeviceAvailable
                onToggled: handler.enableWwan(checked);
            }
            TipInterrupteur {
                id: planeModeSwitchButton
                Layout.fillWidth: true
                checked: PlasmaNM.Configuration.airplaneModeEnabled
                titre: toolbar.t("Airplane mode", "Mode avion", "機内モード")
                icon.name: "network-flightmode-on"
                visible: toolbar.sansFil
                onToggled: {
                    handler.enableAirplaneMode(checked);
                    PlasmaNM.Configuration.airplaneModeEnabled = checked;
                }
            }
            TipInterrupteur {
                id: hotspotButton
                Layout.fillWidth: true
                visible: availableDevices.wirelessDeviceAvailable && (handler.hotspotSupported || handler.hotspotActive)
                checked: handler.hotspotActive
                titre: i18n("Hotspot")
                icon.name: "network-wireless-hotspot"
                onToggled: {
                    if (PlasmaNM.Configuration.hotspotConnectionPath) {
                        handler.stopHotspot()
                    } else {
                        handler.createHotspot()
                    }
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        visible: cherche.montre || qr.montre || openEditorButton.montre
        TipRecherche {
            id: searchTextField
            Layout.fillWidth: true
            visible: cherche.montre
            onTextChanged: appletProxyModel.setFilterFixedString(text)
        }
        Item { id: cherche; readonly property bool montre: searchTextField.text.length > 0 || toolbar.nombre > 8; Layout.fillWidth: true; visible: !montre }
        TipRond {
            id: qr
            readonly property bool montre: availableDevices.wirelessDeviceAvailable && qrca.available
            icon.name: "view-barcode-qr"
            text: i18nc("@action:button", "Scan Wi-Fi QR Code")
            visible: montre
            PlasmaComponents3.ToolTip { text: i18nc("@info:tooltip", "Scan QR Code to connect to a Wi-Fi network") }
            onClicked: qrca.launch()
        }
        TipRond {
            id: openEditorButton
            readonly property bool montre: mainWindow.kcmAuthorized && !(Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentDrawsPlasmoidHeading)
            visible: montre
            icon.name: "configure"
            text: i18n("Configure network connections…")
            PlasmaComponents3.ToolTip { text: openEditorButton.text }
            onClicked: KCMUtils.KCMLauncher.openSystemSettings(mainWindow.kcm)
        }
    }
}
'''

# ======================================================================== Volume
def volume(S):
    D = f"{S}/plasma-pa/applet"
    pieces(D, f"{D}/CMakeLists.txt", "", BASE + " TipRadio TipMuet")
    carte = "                        header: Item {{ implicitHeight: 6 }}\n                        footer: Item {{ implicitHeight: 6 }}\n                        TipCarte {{ parent: {0}; z: -1; anchors.fill: parent }}\n"
    changer(f"{D}/main.qml",
        ("        collapseMarginsHint: true\n", """        collapseMarginsHint: true
        readonly property real tipposHauteur: main.micTestActive ? 380 : header.implicitHeight + footer.implicitHeight + (tipposListe > 40 ? tipposListe : 170)      // 170 : la phrase « rien à régler »
        readonly property real tipposListe: contentView.currentItem?.contentItem?.contentHeight ?? 0
"""),
        (re.compile(r"header: PlasmaExtras\.PlasmoidHeading \{.*?visible: !micTestActive\n", re.S), "header: TipEntete {\n            visible: !micTestActive\n"),
        ("PC3.TabBar {\n", "TipOnglets {\n"), ("PC3.TabButton {", "TipOnglet {", 2), ("PC3.ToolButton {", "TipRond {", 3),
        ("component TwoPartView : PC3.ScrollView {", "component TwoPartView : TipDefilement {"), (re.compile(r"\n\s*PC3\.ScrollBar\.horizontal\.policy:[^\n]*"), ""),
        ("sourceComponent: PlasmaExtras.PlaceholderMessage {", "sourceComponent: TipVide {"),
        ("PlasmaExtras.ListSectionHeader {", "TipSection {", 2), (re.compile(r"\n\s*topPadding: Kirigami\.Units\.(?:small|medium)Spacing(?=\n\s*leftPadding: !mirrored)"), "", 2),
        (re.compile(r"\n\s*leftPadding: !mirrored \? 2 \* Kirigami[^\n]*"), "", 2), (re.compile(r"\n\s*rightPadding: mirrored \? 2 \* Kirigami[^\n]*"), "", 2),
        (re.compile(r"\s*&& \(upperSection\.count > 1 \|\| lowerSection\.count > 1\)"), "", 2),
        ("highlight: PlasmaExtras.Highlight {", "highlight: TipSurbrillance {", 2),
        ("visible: upperSection.visible && lowerSection.visible && upperSection.count === 1 && lowerSection.count === 1", "visible: false"),
        ("                        id: upperSection\n", "                        id: upperSection\n" + carte.format("upperSection")),
        ("                        id: lowerSection\n", "                        id: lowerSection\n" + carte.format("lowerSection")),
        ("footer: PlasmaExtras.PlasmoidHeading {", "footer: TipEntete {\n            topPadding: 8"), ("readonly property int margins: Kirigami.Units.smallSpacing", "readonly property int margins: 0"), ("PC3.Switch {", "TipInterrupteur {"))
    exiger(f"{D}/ListItemBase.qml", "defaultButton contextMenuButton muteButton friendlyDescriptionLabel longDescriptionLabel percentText otherViewHasRadioButtons")
    changer(f"{D}/ListItemBase.qml",
        ("    background.visible: highlighted\n", "    background.visible: highlighted\n    leftPadding: 12; rightPadding: 12; topPadding: 4; bottomPadding: 6\n"),
        ("PC3.RadioButton {", "TipRadio {"),
        (re.compile(r"SmallToolButton \{\n\s*id: contextMenuButton\n"), "TipRond {\n                    id: contextMenuButton\n                    nu: true; cote: 28; taille: 17; Layout.rightMargin: -5\n"),
        (re.compile(r"SmallToolButton \{\n\s*id: muteButton\n"), "TipMuet {\n                    id: muteButton\n                    parent: slider\n"),
        (re.compile(r"\n\s*Layout\.(?:left|right)Margin: !?mirrored \? Math\.round\(\(muteButton\.width[^\n]*"), "", 2),
        (re.compile(r"\n\s*spacing: Kirigami\.Units\.smallSpacing \+ Math\.round\(\(muteButton\.width[^\n]*"), ""),
        (re.compile(r"\n\s*Layout\.leftMargin: \(item\.ListView\.view\.otherViewHasRadioButtons && !item\.isStream\)\n[^\n]*\n\s*: Layout\.margins"), ""),
        (re.compile(r"\n\s*Layout\.leftMargin:\s+\(defaultButton\.visible\s+\|\|[^\n]*\n[^\n]*Layout\.margins"), ""),
        (re.compile(r"PC3\.Label \{\n\s*id: friendlyDescriptionLabel\n"), "TipTexte {\n                        id: friendlyDescriptionLabel\n                        px: 14.5; font.weight: 600\n"),
        (re.compile(r"PC3\.Label \{\n\s*id: longDescriptionLabel\n"), "TipTexte {\n                        id: longDescriptionLabel\n                        px: 13\n"),
        ("opacity: labelHoverHandler.hovered ? 1 : 0", "opacity: labelHoverHandler.hovered ? .6 : 0"),
        (re.compile(r"PC3\.Label \{\n\s*id: percentText\n"), "TipTexte {\n                    id: percentText\n                    px: 13; second: displayValue <= AudioIcon.HIGH_UPPER_BOUND; chiffres: true\n"),
        ('text: i18nc("volume percentage", "%1%", displayValue)', 'text: displayValue + (Qt.locale().name.startsWith("fr") ? "\\u00a0%" : "%")      // français : espace insécable avant le signe'),
        (re.compile(r"\n\s*font\.features: Object\.assign\(\{\}, Kirigami\.Theme\.defaultFont\.features, \{ \"tnum\": 1 \}\)"), ""),
        (re.compile(r"PC3\.Button \{\n\s*visible: item\.type === \"source\""), "TipRond {\n                    cote: 28; taille: 17\n                    visible: item.type === \"source\"\n                    PC3.ToolTip { text: parent.text }"),
        ('icon.name: "audio-input-microphone-symbolic"', 'icon.name: "tippos-essai-micro"'))
    changer(f"{D}/VolumeSlider.qml",
        (re.compile(r"    background: KSvg\.FrameSvgItem \{.*\Z", re.S), CURSEUR),
        ("    wheelEnabled: false\n", "    wheelEnabled: false\n    leftPadding: mirrored ? 2 : 28; rightPadding: mirrored ? 28 : 2; topPadding: 0; bottomPadding: 0\n    implicitHeight: 32\n"))
CURSEUR = '''    // TippOS : piste de 24 px, pictogramme dans la partie remplie, bouton blanc
    background: Rectangle {
        implicitWidth: 120; implicitHeight: 24
        x: 0; y: Math.round((control.height - height) / 2); width: control.width; height: 24; radius: 12
        color: Qt.alpha(Kirigami.Theme.textColor, .13)
        Rectangle {
            x: control.mirrored ? control.handle.x - 2 : 0
            width: control.mirrored ? parent.width - x : control.handle.x + control.handle.width + 2
            height: 24; radius: 12
            gradient: Gradient { GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
        }
        // Niveau du son en cours, en filigrane
        Rectangle {
            visible: control.showVolumeIndicator && meter.available && control.volume > 0
            x: control.mirrored ? parent.width - width : 0
            width: Math.max(24, Math.round(control.volume * (control.handle.x + control.handle.width + 2)))
            height: 24; radius: 12
            color: "white"; opacity: .22
        }
        Rectangle { anchors { fill: parent; margins: -3 } radius: 15; color: "transparent"; border { width: 2; color: (Kirigami.Theme.textColor.hslLightness > .5 ? "#9bb0ff" : "#3b5bdb") } visible: control.visualFocus }
    }
    handle: Item {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: Math.round((control.height - height) / 2)
        implicitWidth: 20; implicitHeight: 20
        Rectangle { y: 1; width: 20; height: 20; radius: 10; color: Qt.rgba(0, 0, .08, .25) }
        Rectangle { width: 20; height: 20; radius: 10; color: "white"; scale: control.pressed ? 1.1 : 1; Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } } }
    }
}
'''

# ======================================================================== Bluetooth
def bluetooth(S):
    D = f"{S}/bluedevil/src/applet"; Q = f"{D}/qml"
    pieces(Q, f"{D}/CMakeLists.txt", "qml/", BASE + " TipLigne"); rangee(f"{S}/libplasma", f"{Q}/TipLigne.qml")
    changer(f"{Q}/DeviceItem.qml",
        ("PlasmaExtras.ExpandableListItem {\n    id: root\n", "TipLigne {\n    id: root\n    actif: model.Connected\n"), ("font: Kirigami.Theme.smallFont", "font.pixelSize: 13"),
        ("sourceComponent: PlasmaExtras.Highlight {", "sourceComponent: TipSurbrillance {"))
    changer(f"{Q}/DeviceItem.qml",          # « Joystick » (traduction de KDE) : on dit « Manette »
        ('labels.push(i18n("Joypad"));', 'labels.push(Qt.locale().name.startsWith("fr") ? "Manette" : Qt.locale().name.startsWith("ja") ? "コントローラー" : "Game controller");'))
    changer(f"{Q}/Toolbar.qml",
        ("PlasmaExtras.PlasmoidHeading {\n", "TipEntete {\n    carte: true\n"), (re.compile(r"\n    (?:left|right)Padding: mirrored[^\n]*"), "", 2),
        ("PlasmaComponents3.Switch {", 'TipInterrupteur {\n            titre: "Bluetooth"\n            Layout.fillWidth: true'),
        (re.compile(r"\n        Item \{\n            Layout\.fillWidth: true\n        \}\n"), "\n"), ("PlasmaComponents3.ToolButton {", "TipRond {", 3),
        (re.compile(r"\n\s*display: PlasmaComponents3\.AbstractButton\.IconOnly"), "", 3))
    changer(f"{Q}/FullRepresentation.qml",
        ("    collapseMarginsHint: true\n", "    collapseMarginsHint: true\n    readonly property real tipposHauteur: (header.visible ? header.implicitHeight : 0) + (listView.count > 0 ? listView.contentHeight : 210)\n"),
        ("PlasmaComponents3.ScrollView {", "TipDefilement {"), (re.compile(r"\n\s*PlasmaComponents3\.ScrollBar\.horizontal\.policy:[^\n]*"), ""),
        ("Margin: Kirigami.Units.largeSpacing\n", "Margin: 0\n", 3), ("            spacing: Kirigami.Units.smallSpacing\n", "            spacing: 0\n"),
        ("section.delegate: PlasmaExtras.ListSectionHeader {", "section.delegate: TipSection {"), ("highlight: PlasmaExtras.Highlight {}", "highlight: TipSurbrillance {}"),
        ("sourceComponent: PlasmaExtras.PlaceholderMessage {", "sourceComponent: TipVide {"))

# ======================================================================== Presse-papiers
def presse_applet(S):
    changer(f"{S}/plasma-workspace/applets/clipboard/qml/main.qml", ("        collapseMarginsHint: true\n",
        "        collapseMarginsHint: true\n        readonly property real tipposHauteur: Math.max(230, Math.min(470, 46 + (stack.initialItem?.view?.contentHeight ?? 0)))\n"))
def presse_papiers(D):
    noms = "TipTexte TipTrace TipRond TipCarte TipEntete TipRecherche TipOnglets TipOnglet TipVide TipBouton TipSurbrillance TipDefilement".split()
    for n in noms: ecrire(f"{D}/{n}.qml", P[n])
    # Le module lit ses fichiers dans le programme (« prefer ») ; sans cette ligne, il lit ceux du disque
    q = re.sub(r"(?m)^prefer .*\n", "", lire(f"{D}/qmldir"))
    ecrire(f"{D}/qmldir", q.rstrip("\n") + "\n" + "".join(f"internal {n} {n}.qml\n" for n in noms))
    changer(f"{D}/ClipboardMenu.qml",
        (re.compile(r"^PlasmaComponents3\.ScrollView \{", re.M), "TipDefilement {"), (re.compile(r"\n\s*PlasmaComponents3\.ScrollBar\.horizontal\.policy:[^\n]*"), ""),
        ("property PlasmaExtras.PlasmoidHeading header: PlasmaExtras.PlasmoidHeading {", "property Item header: TipEntete {"),
        ("bottomPadding: tabBar.visible ? 0 : metricsPlasmoidHeading.bottomPadding", "bottomPadding: 10\n        leftPadding: clipboardMenu.tipposMarge; rightPadding: clipboardMenu.tipposMarge; topPadding: clipboardMenu.tipposMarge"),
        ("    property bool showHeader: true\n", "    property bool showHeader: true\n    property int tipposMarge: 0      // Win+V : le cadre de la fenêtre laisse 10 px ; les autres panneaux posent leurs 20 eux-mêmes\n"),
        ("PlasmaExtras.SearchField {", "TipRecherche {"), (re.compile(r"PlasmaComponents3\.ToolButton \{\n\s*id: clearHistoryButton\n"), "TipRond {\n                    id: clearHistoryButton\n"),
        ("PlasmaComponents3.TabBar {", "TipOnglets {\n                Layout.topMargin: 8"), ("PlasmaComponents3.TabButton {", "TipOnglet {", 2),
        ("Margin: Kirigami.Units.largeSpacing\n", "Margin: 0\n", 3), ("header: Item { implicitHeight: Kirigami.Units.largeSpacing }", "header: null"), ("sourceComponent: PlasmaExtras.PlaceholderMessage {", "sourceComponent: TipVide {"))
    changer(f"{D}/KlipperPopup.qml",          # Win+V : à la taille de son contenu, pas une demi-hauteur d'écran vide
        ("dialogItem.implicitWidth = Math.max(Kirigami.Units.gridUnit * 15, Math.min(screenSize.width / 4, Kirigami.Units.gridUnit * 40));", "dialogItem.implicitWidth = Math.min(screenSize.width - 40, 420);"),
        ("dialogItem.implicitHeight = Math.min(screenSize.height / 2, Kirigami.Units.gridUnit * 40);", "dialogItem.width = dialogItem.implicitWidth; (clipboardMenu.view as ListView).forceLayout(); // la hauteur des textes dépend de la largeur\n        dialogItem.implicitHeight = Math.min(screenSize.height / 2, Math.max(120, (dialogItem.header?.implicitHeight ?? 56) + (clipboardMenu.view as ListView).contentHeight + clipboardMenu.tipposMarge));"),
        ("            barcodeType: \"QRCode\"\n", "            barcodeType: \"QRCode\"\n            tipposMarge: %d\n" % (M.MARGE_PANNEAU - 10)))      # 10 : marge que le cadre de la fenêtre pose déjà
    souple(f"{D}/ClipboardMenu.qml",         # les marges de la liste suivent celles de l'en-tête (la première passe les a mises à 0)
        ("        leftMargin: 0\n", "        leftMargin: clipboardMenu.tipposMarge\n"), ("        rightMargin: 0\n", "        rightMargin: clipboardMenu.tipposMarge\n"), ("        bottomMargin: 0\n", "        bottomMargin: clipboardMenu.tipposMarge\n"))
    souple(f"{D}/ClipboardItemDelegate.qml",     # hauteurs de lignes entières : sinon une ligne sur deux gagne un pixel
        ("    height: Math.max(label.height, Math.round(Kirigami.Units.gridUnit * 1.6))", "    height: Math.round(Math.max(label.height, Math.round(Kirigami.Units.gridUnit * 1.6)))"))
    changer(f"{D}/ClipboardItemDelegate.qml", ("background: PlasmaExtras.Highlight {", "background: TipSurbrillance {\n        visible: hovered"))
    changer(f"{D}/TextItemDelegate.qml", (re.compile(r"PlasmaComponents3\.Label \{\n\s*id: mainLabel\n"), "TipTexte {\n        id: mainLabel\n        px: 14; lineHeight: 1.06\n"))
    changer(f"{D}/DelegateToolButtons.qml", (re.compile(r"PlasmaComponents3?\.ToolButton \{"), "TipRond {\n            cote: 28; taille: 17"), (re.compile(r"\n\s*display: [^\n]*"), ""))

# ======================================================================== Batterie et énergie
def batterie(S):
    D = f"{S}/powerdevil/applets/batterymonitor"
    pieces(D, f"{D}/CMakeLists.txt", "", BASE)
    exiger(f"{D}/BatteryItem.qml", "batteryPercent batteryPercentKnown batteryCapacity batteryEnergy batteryPluggedIn batteryIsPowerSupply batteryChargeState batteryPrettyName batteryType remainingTime chargeStopThreshold isBroken BatteryControlModel.Charging")
    exiger(f"{D}/PowerProfileItem.qml", "profilesInstalled profilesAvailable activeProfile activeProfileError inhibitionReason degradationReason profileHolds isTlpInstalled activateProfileRequested canBeInhibited")
    s = lire(f"{D}/BatteryItem.qml"); i = s.find("\nPlasmaComponents3.ItemDelegate {")
    if i < 0: sys.exit(f"{D}/BatteryItem.qml a changé : ItemDelegate introuvable")
    ecrire(f"{D}/BatteryItem.qml", s[:i + 1] + BATTERIE)
    changer(f"{D}/PowerProfileItem.qml", (re.compile(r"    contentItem: GridLayout \{\n\s*id: grid\n.*\Z", re.S), PROFILS), ("    Keys.forwardTo: [slider]\n", """    leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0; leftInset: 0; rightInset: 0
    function choisir(i: int): void {
        const p = profileData[i];
        if (p && !(p.canBeInhibited && root.inhibited) && p.profile !== root.activeProfile) root.activateProfileRequested(p.profile);
    }
    Keys.onLeftPressed: choisir(Math.max(0, activeProfileIndex - 1))
    Keys.onRightPressed: choisir(Math.min(2, activeProfileIndex + 1))
"""))
    changer(f"{D}/InhibitionItem.qml",
        (re.compile(r"        Kirigami\.Icon \{\n\s*id: inhibitionIcon\n.*?\n        \}\n\n", re.S), ""), ("    highlighted: activeFocus\n", "    highlighted: activeFocus\n    leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0; leftInset: 0; rightInset: 0\n"),
        (re.compile(r"PlasmaComponents3\.Switch \{\n\s*id: inhibitionSwitch\n"), """TipInterrupteur {
                id: inhibitionSwitch
                icon.name: "tippos-tasse"
                readonly property string langue: Qt.locale().name.slice(0, 2)
                titre: langue === "fr" ? "Rester éveillé" : langue === "ja" ? "スリープ防止" : "Stay awake"
                sous: langue === "fr" ? "Ni veille, ni verrouillage" : langue === "ja" ? "スリープもロックもしません" : "No sleep, no screen lock"
"""),
        ("PlasmaComponents3.Button {", "TipBouton {", 2))
    changer(f"{D}/InhibitionHint.qml", ("PlasmaComponents3.Label {", "TipTexte {\n        px: 13; second: true"), ("        font: Kirigami.Theme.smallFont\n", ""), ("        textFormat: Text.PlainText\n", ""))
    f = f"{D}/PopupDialog.qml"; s = lire(f)                # la batterie d'abord, puis le profil et la veille
    h = re.search(r"            header: Column \{\n.*?(                PowerProfileItem \{\n.*?\n                \}\n)            \}\n", s, re.S)
    b = re.search(r"            footer: InhibitionItem \{\n(.*?\n)            \}\n", s, re.S)
    if not h or not b: sys.exit(f"{f} a changé : PowerProfileItem ou InhibitionItem introuvable")
    s = s.replace(b[0], "            footer: Column {\n                width: scrollView.availableWidth\n                topPadding: batteryRepeater.count > 0 ? 14 : 0\n                spacing: 8\n" + h[1] + "                InhibitionItem {\n" + b[1] + "                }\n            }\n").replace(h[0], "")
    ecrire(f, s)
    changer(f, ("    collapseMarginsHint: true\n", "    collapseMarginsHint: true\n    readonly property real tipposHauteur: batteryRepeater.contentHeight\n"),
        ("contentItem: PlasmaComponents3.ScrollView {", "contentItem: TipDefilement {"), ("spacing: Kirigami.Units.smallSpacing * 2", "spacing: 12"))

BATTERIE = '''PlasmaComponents3.ItemDelegate {
    id: root

    property int batteryPercent: 0
    readonly property bool batteryPercentKnown: root.batteryPercent >= 0
    property int batteryCapacity: 0
    property real batteryEnergy: 0.0
    property bool batteryPluggedIn: false
    property bool batteryIsPowerSupply: false
    property int batteryChargeState: 0
    property string batteryPrettyName: ""
    property string batteryType: ""
    readonly property bool isBroken: root.batteryCapacity > 0 && root.batteryCapacity < 50
    property bool pluggedIn: false
    property int remainingTime: 0
    property int chargeStopThreshold: 0

    readonly property bool enCharge: batteryChargeState === BatteryControlModel.Charging
    readonly property bool faible: batteryPercentKnown && batteryPercent <= 15 && !enCharge
    readonly property bool verte: enCharge || batteryChargeState === BatteryControlModel.FullyCharged
    readonly property string etat: {
        if (!root.batteryPluggedIn) return i18nc("Battery is currently not present in the bay", "Not present");
        switch (root.batteryChargeState) {
        case BatteryControlModel.Charging: return i18n("Charging");
        case BatteryControlModel.Discharging: return i18n("Discharging");
        case BatteryControlModel.FullyCharged: return i18n("Fully Charged");
        default: return i18n("Not Charging");
        }
    }
    hoverEnabled: false
    text: batteryPrettyName
    padding: 16; topPadding: 14; bottomPadding: 14
    Accessible.description: `${percent.text} ${etatTexte.text}`
    background: TipCarte { border { width: root.activeFocus ? 2 : 0; color: (Kirigami.Theme.textColor.hslLightness > .5 ? "#9bb0ff" : "#3b5bdb") } }

    // TippOS : une carte par batterie. Celle de l'ordinateur montre son chiffre en grand, les autres leur nom.
    contentItem: ColumnLayout {
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            TipTexte { visible: !root.batteryIsPowerSupply; Layout.fillWidth: true; text: root.text; px: 14.5; font.weight: 600; elide: Text.ElideRight }
            TipTexte {
                id: percent
                visible: root.batteryPluggedIn
                objectName: "percentageLabel"
                chiffres: false
                px: root.batteryIsPowerSupply ? 27 : 14.5; font.weight: root.batteryIsPowerSupply ? 700 : 600
                text: root.batteryPercentKnown ? i18nc("Placeholder is battery percentage", "%1%", root.batteryPercent) : i18nc("@info Battery percentage is unknown", "Unknown")
            }
            TipTexte {
                id: etatTexte
                objectName: "statusLabel"
                visible: root.batteryIsPowerSupply || !root.batteryPluggedIn
                Layout.fillWidth: true; Layout.alignment: Qt.AlignBottom; Layout.bottomMargin: 5
                text: root.etat; px: 13; second: true; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight
            }
        }
        Rectangle {
            objectName: "chargeBar"
            Layout.fillWidth: true; Layout.topMargin: 10
            visible: root.batteryPluggedIn && root.batteryPercentKnown
            implicitHeight: 8; radius: 4
            color: Qt.alpha(Kirigami.Theme.textColor, .13)
            Rectangle {
                x: root.mirrored ? parent.width - width : 0
                width: Math.max(8, parent.width * Math.min(100, Math.max(0, root.batteryPercent)) / 100); height: 8; radius: 4
                gradient: Gradient {
                    GradientStop { position: 0; color: root.faible ? "#ff7a86" : root.verte ? "#5ee0a4" : "#6a8dff" }
                    GradientStop { position: 1; color: root.faible ? "#f0485a" : root.verte ? "#36c487" : "#4f6dff" }
                }
            }
        }
        component Detail: RowLayout {
            property alias nom: n.text
            property alias valeur: v.text
            Layout.fillWidth: true
            spacing: 12
            TipTexte { id: n; Layout.fillWidth: true; px: 13; second: true; elide: Text.ElideRight }
            TipTexte { id: v; px: 13 }
        }
        Item { implicitHeight: 8; visible: temps.visible || sante.visible || casse.visible || limite.visible }
        Detail {
            id: temps
            readonly property bool estime: root.batteryIsPowerSupply && root.remainingTime === 0 && root.batteryChargeState === BatteryControlModel.Discharging
            visible: estime || (root.remainingTime > 0 && root.batteryIsPowerSupply && [BatteryControlModel.Discharging, BatteryControlModel.Charging].includes(root.batteryChargeState))
            nom: (root.enCharge ? i18n("Time To Full:") : i18n("Remaining Time:")).replace(/[\\s\\u00a0\\u202f]*[:：]\\s*$/, "")
            valeur: estime ? i18nc("@info", "Estimating…") : KCoreAddons.Format.formatDuration(root.remainingTime, KCoreAddons.FormatTypes.HideSeconds)
        }
        Detail {
            id: sante
            visible: root.batteryIsPowerSupply && root.batteryCapacity > 0 && !root.isBroken
            nom: i18n("Battery Health:").replace(/[\\s\\u00a0\\u202f]*[:：]\\s*$/, "")
            valeur: i18nc("Placeholder is battery health percentage", "%1%", root.batteryCapacity)
        }
        TipTexte {
            id: casse
            visible: root.isBroken
            Layout.fillWidth: true
            text: root.isBroken ? i18n("This battery's health is at only %1% and it should be replaced. Contact the manufacturer.", root.batteryCapacity) : ""
            px: 13; color: Kirigami.Theme.neutralTextColor; wrapMode: Text.WordWrap
        }
        TipTexte {
            id: limite
            visible: root.pluggedIn && root.batteryIsPowerSupply && root.batteryType === "Battery" && root.chargeStopThreshold > 0 && root.chargeStopThreshold < 100
            Layout.fillWidth: true
            text: i18n("Battery is configured to charge up to approximately %1%.", root.chargeStopThreshold)
            px: 13; second: true; wrapMode: Text.WordWrap
        }
    }
}
'''
PROFILS = '''    // TippOS : trois choix côte à côte au lieu d'un curseur
    contentItem: ColumnLayout {
        spacing: 0
        TipSection { Layout.fillWidth: true; topPadding: 0; bottomPadding: 6; text: root.text }
        TipTexte {
            visible: !root.profilesAvailable
            Layout.leftMargin: 10
            px: 14; second: true
            text: root.isTlpInstalled ? i18nc("Power profile", "Automatic") : i18nc("Power profile", "Not available")
        }
        Rectangle {
            id: choix
            visible: root.profilesAvailable
            Layout.fillWidth: true
            implicitHeight: 36; radius: 18
            color: Qt.alpha(Kirigami.Theme.textColor, .08)
            readonly property real part: (width - 6) / 3
            Rectangle {
                visible: root.activeProfileIndex >= 0
                x: 3 + choix.part * (root.mirrored ? 2 - root.activeProfileIndex : root.activeProfileIndex); y: 3
                width: choix.part; height: 30; radius: 15
                color: Kirigami.Theme.textColor.hslLightness > .5 ? Qt.alpha(Kirigami.Theme.textColor, .17) : Qt.rgba(1, 1, 1, .85)
                Behavior on x { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
            }
            Row {
                x: 3; y: 3
                Repeater {
                    model: root.profileData
                    TipOnglet {
                        required property int index
                        required property var modelData
                        width: choix.part; height: 30
                        autoExclusive: false; checkable: false
                        checked: index === root.activeProfileIndex
                        enabled: !(modelData.canBeInhibited && root.inhibited)
                        opacity: enabled ? 1 : .35
                        text: index === 0 && Qt.locale().name.startsWith("fr") ? "Économie" : modelData.label          // « Économie d'énergie » ne tient pas
                        onClicked: root.choisir(index)
                    }
                }
            }
        }
        Connections {
            target: root
            function onActiveProfileErrorChanged() {
                if (root.activeProfileError !== "") {
                    powerProfileError.text = i18n("Failed to activate %1 mode", root.activeProfileError);
                    powerProfileError.sendEvent();
                    root.activeProfileError = "";
                }
            }
        }
        TipTexte {
            visible: text !== ""
            Layout.fillWidth: true; Layout.topMargin: 8; Layout.leftMargin: 10; Layout.rightMargin: 10
            px: 13; second: true; wrapMode: Text.WordWrap
            text: {
                if (root.inhibited) switch (root.inhibitionReason) {
                    case "lap-detected": return i18n("Performance mode has been disabled to reduce heat generation because the computer has detected that it may be sitting on your lap.");
                    case "high-operating-temperature": return i18n("Performance mode is unavailable because the computer is running too hot.");
                    default: return i18n("Performance mode is unavailable.");
                }
                if (root.activeProfile === "performance" && root.degradationReason !== "") switch (root.degradationReason) {
                    case "lap-detected": return i18n("Performance may be lowered to reduce heat generation because the computer has detected that it may be sitting on your lap.");
                    case "high-operating-temperature": return i18n("Performance may be reduced because the computer is running too hot.");
                    default: return i18n("Performance may be reduced.");
                }
                return root.activeHolds.map(h => `${h.name} : ${h.reason}`).join("\\n");
            }
        }
    }
}
'''

# ======================================================================== Aperçus de fenêtres du Dock
def dock(S):
    Q = f"{S}/applets/taskmanager/qml"; C = f"{S}/applets/taskmanager/CMakeLists.txt"
    noms = "TipTexte TipTrace TipRond TipSurbrillance".split()
    for x in noms: ecrire(f"{Q}/{x}.qml", P[x])
    m = re.search(r"\n([ \t]*)qml/ToolTipInstance\.qml\n", lire(C))
    if not m: sys.exit(f"{C} a changé : qml/ToolTipInstance.qml introuvable")
    changer(C, (m[0], m[0] + "".join(f"{m[1]}qml/{x}.qml\n" for x in noms)))
    changer(f"{Q}/ToolTipInstance.qml",
        # menus.py a pu passer avant : ses deux lignes de police laissent la place aux nôtres
        (re.compile(r"Kirigami\.Heading \{\n\s*id: appNameHeading\n\s*level: 3\n(?:\s*font\.(?:pointSize|weight):[^\n]*\n)*"), "TipTexte {\n                    id: appNameHeading\n                    px: toolTipDelegate.isWin ? 14 : 13.5; font.weight: toolTipDelegate.isWin ? 600 : 500\n"),
        (re.compile(r"\n\s*lineHeight: toolTipDelegate\.isWin && Plasmoid\.configuration\.showToolTips \? 1 : appNameHeading\.lineHeight"), ""),
        (re.compile(r"PlasmaComponents3\.Label \{\n\s*id: winTitle\n"), "TipTexte {\n                    id: winTitle\n                    px: 13\n"),
        (re.compile(r"PlasmaComponents3\.Label \{\n\s*id: subtext\n"), "TipTexte {\n                    id: subtext\n                    px: 12.5\n"),
        (re.compile(r"\n\s*font\.bold: toolTipDelegate\.isGroup && [^\n]*"), ""),
        (re.compile(r"\n\s*Layout\.preferredHeight: root\.orientation === ListView\.Horizontal && lineCount === 1\n\s*\? implicitHeight \* 2\n\s*: implicitHeight"), "", 2),
        ("maximumLineCount: 2\n", "maximumLineCount: 1\n", 2),      # une seule ligne, coupée proprement : toutes les vignettes sont à la même hauteur
        ("opacity: 0.75\n", "opacity: .6\n", 2),
        (re.compile(r"PlasmaComponents3\.ToolButton \{\n\s*id: closeButton\n"), "TipRond {\n                id: closeButton\n                cote: 26; taille: 15\n"),
        ("PlasmaExtras.Highlight {", "TipSurbrillance {\n            radius: 10", 2),
        # L'image de la fenêtre arrive après l'ouverture : l'icône de l'appli tient sa place, le cadre n'est jamais vide et ne change pas de taille
        ("        Loader {\n            id: pipeWireLoader\n", """        Kirigami.Icon {
            anchors.centerIn: pipeWireLoader
            width: 64; height: 64
            source: toolTipDelegate.icon
            visible: !albumArtImage.visible && !((pipeWireLoader.item as PipeWireThumbnail)?.hasThumbnail ?? false)
        }

        Loader {
            id: pipeWireLoader
"""),
        ("Layout.preferredHeight: Kirigami.Units.gridUnit * 8\n", "Layout.preferredHeight: Math.round(toolTipDelegate.tooltipInstanceMaximumWidth * .6)\n"))
    changer(f"{Q}/ToolTipDelegate.qml", ("tooltipInstanceMaximumWidth: Kirigami.Units.gridUnit * 16", "tooltipInstanceMaximumWidth: 248"),
        ("spacing: Plasmoid.configuration.showToolTips ? Kirigami.Units.gridUnit : 0", "spacing: Plasmoid.configuration.showToolTips ? 8 : 0"))

CMAKE = '''cmake_minimum_required(VERSION 3.16)
project(tippos-panneaux)
set(PROJECT_VERSION "%s")
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(ECM 6.30 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(ECMQtDeclareLoggingCategory)
include(ECMQmlModule)
find_package(Qt6 6.11 CONFIG REQUIRED COMPONENTS Core Gui Quick Qml DBus Widgets)
find_package(Qt6GuiPrivate 6.11 REQUIRED NO_MODULE)
find_package(KF6 6.30 REQUIRED COMPONENTS Config I18n KIO IconThemes Service ItemModels WindowSystem XmlGui CoreAddons JobWidgets Package Svg)
find_package(Plasma REQUIRED)
find_package(PlasmaQuick REQUIRED)
add_definitions(-DQT_NO_URL_CAST_FROM_STRING)
set(plasma-workspace_SOURCE_DIR ${CMAKE_CURRENT_SOURCE_DIR}/plasma-workspace)
set(KSTATUSNOTIFIERITEM_DBUS_INTERFACES_DIR ${CMAKE_CURRENT_SOURCE_DIR}/dbus)
file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/config-X11.h "#define HAVE_X11 0\\n")
include_directories(${CMAKE_CURRENT_BINARY_DIR})
add_subdirectory(plasma-workspace/libdbusmenuqt)
add_subdirectory(plasma-workspace/applets/systemtray)
add_subdirectory(plasma-workspace/applets/clipboard)
add_subdirectory(plasma-nm/applet)
add_subdirectory(plasma-pa/applet)
add_subdirectory(bluedevil/src/applet)
add_subdirectory(powerdevil/applets/batterymonitor)
'''
def seulement_le_panneau(c):       # les modules C++ voisins restent ceux de l'image
    t = lire(c); i = t.find("plasma_add_applet("); j = t.find("\n)\n", i)
    if i < 0 or j < 0: sys.exit(f"{c} a changé : plasma_add_applet introuvable")
    ecrire(c, t[i:j + 3])
def panneaux(S, V):
    zone(S); reseau(S); volume(S); bluetooth(S); presse_applet(S); batterie(S)
    seulement_le_panneau(f"{S}/bluedevil/src/applet/CMakeLists.txt"); seulement_le_panneau(f"{S}/powerdevil/applets/batterymonitor/CMakeLists.txt")
    changer(f"{S}/plasma-workspace/libdbusmenuqt/CMakeLists.txt", ("add_subdirectory(test)", ""))
    ecrire(f"{S}/CMakeLists.txt", CMAKE % V)

if __name__ == "__main__":
    if len(sys.argv) < 3: sys.exit(__doc__)
    quoi, *a = sys.argv[1:]
    {"panneaux": panneaux, "presse-papiers": presse_papiers, "dock": dock}[quoi](*a)
    print(f"Panneaux TippOS ({quoi}) : sources prêtes")

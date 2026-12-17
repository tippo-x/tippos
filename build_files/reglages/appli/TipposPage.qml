// TippOS : habille la page ouverte à droite (titre de 27 px, pas de filet au repos, barres de défilement discrètes).
// Ne touche qu'à l'apparence, de l'extérieur : ce qui n'est pas reconnu reste comme KDE l'a dessiné.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    id: habit
    required property Item cible
    readonly property Item rangee: cible?.pageStack ?? null
    readonly property Item page: rangee?.currentItem ?? null
    readonly property real echelle: Kirigami.Theme.defaultFont.pointSize / 10
    property var barres: []

    function parcourir(objet, faire) {
        if (!objet) return;
        faire(objet);
        const enfants = objet.children;
        for (let i = 0; i < (enfants?.length ?? 0); ++i) parcourir(enfants[i], faire);
    }
    function habiller() {
        for (let i = 0; i < (rangee?.depth ?? 0); ++i) {
            const p = rangee.get(i);
            const entete = p?.globalToolBarItem;
            if (!entete) continue;
            let origine = false;
            parcourir(entete, o => { if (o.toString().startsWith("DefaultPageTitleDelegate")) origine = true });
            if (origine) p.titleDelegate = titre;
            if (entete.background) entete.background.color = "transparent";
            for (const o of entete.children) if (o.toString().startsWith("Separator")) o.visible = false; // filet sous la barre de titre
        }
        parcourir(cible, o => {
            if (o.visualSize !== undefined && o.policy !== undefined && o.orientation !== undefined && !barres.includes(o)) {
                barres.push(o);
                discret.createObject(o, { barre: o });
            }
        });
    }
    onPageChanged: { Qt.callLater(habiller); plusTard.restart() }
    Component.onCompleted: {
        if (!rangee) return;
        rangee.globalToolBar.preferredHeight = Math.round(50 * echelle);
        rangee.globalToolBar.titleLeftPadding = Math.round(28 * echelle);
        rangee.globalToolBar.separatorVisible = Qt.binding(() => !(page?.flickable?.atYBeginning ?? true));
        habiller();
    }
    Timer { id: plusTard; interval: 400; onTriggered: habit.habiller() } // les listes chargées un peu après

    Component {
        id: titre
        Item {
            id: boite
            readonly property Item entete: { let p = parent; while (p && p.pageRow === undefined) p = p.parent; return p }
            readonly property bool retour: (entete?.page?.Kirigami.ColumnView.index ?? 0) > 0
            readonly property real marge: retour ? 4 : 28 * habit.echelle - (entete?.leftPadding ?? 0)
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.maximumWidth: implicitWidth
            implicitWidth: Math.ceil(mot.implicitWidth + marge) + 1
            implicitHeight: mot.implicitHeight
            Mot {
                id: mot
                anchors { fill: parent; leftMargin: boite.marge }
                verticalAlignment: Text.AlignVCenter
                taille: boite.retour ? 20 : 27
                font.weight: Font.Bold
                text: boite.entete?.page?.title ?? ""
            }
        }
    }
    Component {
        id: discret
        Item {
            id: d
            required property Item barre
            property bool eveil: false
            property real niveau: eveil || barre.pressed || barre.hovered || (barre.background?.containsMouse ?? false) ? 1 : 0
            Behavior on niveau { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
            Binding { target: d.barre; property: "opacity"; value: d.niveau }
            Connections {
                target: d.barre
                function onPositionChanged() { if (!debut.running) { d.eveil = true; repos.restart() } }
            }
            Timer { id: debut; interval: 700; running: true }
            Timer { id: repos; interval: 900; onTriggered: d.eveil = false }
        }
    }
}

import QtQuick
// Une étape : un titre, une phrase, et une seule idée dessous. L’ancienne s’efface, la nouvelle glisse à sa place.
Item {
    id: p
    required property var f                      // la fenêtre
    required property int n
    property string titre
    property string phrase
    readonly property bool active: f.page === n
    readonly property int haut: f.serre ? 10 : 26
    readonly property int debut: haut + 100      // où commence le contenu, sous le titre
    default property alias contenu: corps.data
    width: 824; height: f.hauteurPage
    enabled: active
    visible: active || sortie.running
    onActiveChanged: {
        if (f.pal.k === 0) { opacity = 1; return; }
        if (active) { sortie.stop(); opacity = 0; entree.start(); } else { entree.stop(); glisse.x = 0; sortie.start(); }
    }
    SequentialAnimation {
        id: entree
        PauseAnimation { duration: p.f.pal.k * 60 }          // l'ancienne page est presque partie : deux textes ne se lisent jamais l'un sur l'autre
        ParallelAnimation {
            OpacityAnimator { target: p; from: 0; to: 1; duration: p.f.pal.k * 200; easing.type: Easing.OutCubic }
            XAnimator { target: glisse; from: 8 * p.f.sens; to: 0; duration: p.f.pal.k * 200; easing.type: Easing.OutCubic }
        }
    }
    OpacityAnimator { id: sortie; target: p; from: 1; to: 0; duration: p.f.pal.k * 120; easing.type: Easing.OutCubic }
    Item {
        id: glisse
        width: parent.width; height: parent.height
        Texte { visible: p.titre !== ""; pal: p.f.pal; y: p.haut - 1; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: p.titre; px: 34; h: 40; font.weight: Font.Bold; Accessible.role: Accessible.Heading }
        Texte { visible: p.titre !== ""; pal: p.f.pal; second: true; y: p.haut + 46; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: p.phrase; px: 16; h: 22 }
        Item { id: corps; y: p.debut; width: parent.width; height: parent.height - y }
    }
}

import QtQuick
// Le logo, deux phrases, un bouton
Etape {
    id: p
    signal commencer()
    function entrer() { bouton.forceActiveFocus(); }
    readonly property int dy: f.serre ? -34 : 0
    // À l’ouverture, les quatre éléments montent l’un après l’autre, une seule fois
    component Monte: Item {
        id: m
        property int rang
        property int place
        y: place; width: parent.width
        opacity: p.f.arrivee ? 0 : 1
        SequentialAnimation { running: p.f.arrivee; PauseAnimation { duration: 120 + m.rang * 70 }
            ParallelAnimation { OpacityAnimator { target: m; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic } YAnimator { target: m; from: m.place + 18; to: m.place; duration: 620; easing.type: Easing.OutCubic } } }
    }
    Item { y: -p.debut; width: parent.width; height: p.height
        Image { x: (parent.width - width) / 2; height: 2 * (196 + p.dy); width: height * 4 / 3; source: "dessins/halo.svg"; sourceSize: Qt.size(640, 480) }      // s’éteint juste avant le haut de la fenêtre
        Image { x: 262; y: 124 + p.dy; width: 300; height: 200; source: "dessins/ombre.svg"; sourceSize: Qt.size(300, 200); opacity: p.f.sombre ? 1 : .45 }
        Monte { rang: 0; place: 132 + p.dy
            Image { x: 348; width: 128; height: 128; source: "file:///usr/share/icons/hicolor/scalable/apps/tippos.svg"; sourceSize: Qt.size(256, 256) } }
        Monte { rang: 1; place: 292 + p.dy
            Texte { pal: p.f.pal; width: parent.width; horizontalAlignment: Text.AlignHCenter; px: 46; h: 56; font { weight: Font.Bold; letterSpacing: -1.35 } Accessible.role: Accessible.Heading
                text: p.f.t("Welcome to TippOS", "Bienvenue dans TippOS", "TippOS へようこそ") } }
        Monte { rang: 2; place: 360 + p.dy
            Texte { pal: p.f.pal; second: true; width: parent.width; horizontalAlignment: Text.AlignHCenter; px: 17; h: 26
                text: p.f.t("Your hardware is already set up.\nThree quick choices and you’re ready.", "Ton matériel est déjà configuré.\nTrois choix rapides, et c’est prêt.", "ハードウェアの設定は完了しています。\nあと3つ選ぶだけで準備完了です。") } }
        Monte { rang: 3; place: 444 + p.dy
            Bouton { id: bouton; anchors.horizontalCenter: parent.horizontalCenter; pal: p.f.pal; principal: true; implicitHeight: 46; leftPadding: 34; rightPadding: 34; font.pixelSize: 16; text: p.f.t("Get started", "Commencer", "はじめる"); onClicked: p.commencer() } }
    }
}

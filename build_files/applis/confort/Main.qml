import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

ApplicationWindow {
    id: f
    visible: true
    width: 700; height: 820; minimumWidth: 560; minimumHeight: 560
    title: t("Comfort", "Confort", "見やすさ・聞きやすさ")
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window })
    color: Qt.alpha(systeme.window, .72)
    font.family: Qt.application.font.family; font.weight: Font.Medium; font.pixelSize: 15

    readonly property int l: Qt.locale().name.startsWith("fr") ? 1 : Qt.locale().name.startsWith("ja") ? 2 : 0
    function t(en, fr, ja) { return l === 1 ? fr : l === 2 ? ja : en; }

    // --demo <cas> --capture <fichier> : montre un état avec de fausses données, sans toucher au système
    function arg(n) { const i = Qt.application.arguments.indexOf(n); return i > 0 ? Qt.application.arguments[i + 1] : ""; }
    readonly property string demo: arg("--demo")
    readonly property string programme: "/usr/libexec/tippos/confort"
    property var e: null                 // dernier état connu (voir `confort etat`)
    property bool occupe: false
    property string message: ""          // "", "erreur", "absente", "illisible"

    readonly property var vide: ({ texte: "normal", curseur: "normal", daltonisme: "aucun", animations: "normales", police: "defaut", polices: { atkinson: true, opendyslexic: true },
                                   loupe: true, lecteur: { disponible: true, actif: false }, modifie: false })
    function cas(c) {
        const x = Object.assign({}, vide); message = ""; occupe = false;
        if (c === "grand") { x.texte = "enorme"; x.curseur = "tres-grand"; x.animations = "reduites"; x.modifie = true; }
        else if (c === "daltonien") { x.daltonisme = "deuteranopie"; x.police = "atkinson"; x.texte = "grand"; x.modifie = true; }
        else if (c === "bas") { x.loupe = true; x.lecteur = { disponible: true, actif: true }; x.modifie = true; }
        else if (c === "absente") { x.polices = { atkinson: false, opendyslexic: false }; x.lecteur = { disponible: false, actif: false }; }
        else if (c === "erreur") { message = "erreur"; x.texte = "grand"; x.modifie = true; }
        else if (c === "occupe") occupe = true;
        e = x;
    }
    function lire() { occupe = true; Systeme.executer("etat", [programme, "etat"]); }
    function regler(nom, valeur) {
        message = "";
        if (demo) { const x = Object.assign({}, e); x[nom] = nom === "lecteur" ? { disponible: true, actif: valeur === "oui" } : nom === "loupe" ? valeur === "oui" : valeur; x.modifie = true; e = x; return; }
        occupe = true; Systeme.executer("regler", [programme, "regler", nom, valeur]);
    }
    function toutRemettre() {
        message = "";
        if (demo) { cas("normal"); return; }
        occupe = true; Systeme.executer("defaut", [programme, "defaut"]);
    }

    Component.onCompleted: {
        Systeme.verre(f);
        if (demo) { cas(demo); if (arg("--capture")) minuteur.start(); if (demo === "bas") bas.start(); } else lire();
    }
    Timer { id: bas; interval: 500; onTriggered: defil.contentY = Math.max(0, defil.contentHeight - defil.height) }
    Timer { id: minuteur; interval: 1400; onTriggered: { Systeme.capturer(f, f.arg("--capture")); Qt.quit(); } }

    Connections {
        target: Systeme
        function onFini(id, code, sortie) {
            f.occupe = false;
            if (id !== "etat" && id !== "regler" && id !== "defaut") return;
            if (code === 4 && id === "regler") { f.message = "absente"; f.lire(); return; }
            if (code !== 0 && id !== "etat") { f.message = "erreur"; f.lire(); return; }
            try { f.e = JSON.parse(sortie); } catch (x) { f.message = "illisible"; }
            if (code !== 0) f.message = "illisible";
        }
    }

    component Etiquette: Text { color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12; font.weight: Font.DemiBold; font.capitalization: Font.AllUppercase; font.letterSpacing: .6 }
    component Aide: Text { Layout.fillWidth: true; wrapMode: Text.Wrap; color: Qt.alpha(f.pal.texte, .78); font.pixelSize: 14 }
    component Touche: Rectangle {
        property alias texte: tt.text
        implicitWidth: tt.implicitWidth + 20; implicitHeight: 30; radius: 8
        color: Qt.alpha(f.pal.texte, .10); border { width: 1; color: Qt.alpha(f.pal.texte, .18) }
        Text { id: tt; anchors.centerIn: parent; color: f.pal.texte; font.pixelSize: 14; font.weight: Font.DemiBold }
    }
    // Une rubrique : titre, explication, puis son contenu
    component Rubrique: Carte {
        id: r
        property string titre: ""
        property string aide: ""
        default property alias contenu: corps.data
        pal: f.pal
        Layout.fillWidth: true
        implicitHeight: cl.implicitHeight + 36
        ColumnLayout { id: cl; anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 } spacing: 10
            Etiquette { text: r.titre }
            Aide { visible: r.aide !== ""; text: r.aide }
            ColumnLayout { id: corps; Layout.fillWidth: true; spacing: 10 }
        }
    }

    ColumnLayout {
        anchors { fill: parent; margins: 28; bottomMargin: 20 }
        spacing: 12
        RowLayout { spacing: 14; Layout.fillWidth: true
            Image { source: "file:///usr/share/icons/hicolor/scalable/apps/tippos.svg"; sourceSize: Qt.size(112, 112); Layout.preferredWidth: 48; Layout.preferredHeight: 48 }
            ColumnLayout { spacing: 0; Layout.fillWidth: true
                Text { text: f.title; color: f.pal.texte; font.pixelSize: 28; font.weight: Font.Bold; Layout.fillWidth: true; wrapMode: Text.Wrap }
                Text { text: f.t("Easier to see, read and hear. Every change applies right now.", "Voir, lire et entendre mieux. Chaque réglage s'applique tout de suite.", "見やすく、読みやすく、聞きやすく。変更はすぐに反映されます。")
                    color: Qt.alpha(f.pal.texte, .78); font.pixelSize: 15; Layout.fillWidth: true; wrapMode: Text.Wrap }
            }
        }

        Carte { pal: f.pal; Layout.fillWidth: true; visible: f.message !== "" && !f.occupe; border.color: "#ff6b6b"; implicitHeight: txt.implicitHeight + 28
            Text { id: txt; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 18 } wrapMode: Text.Wrap; color: f.pal.texte
                text: ({
                    erreur: f.t("That didn't work. Try again in a moment.", "Ça n'a pas marché. Réessaie dans un instant.", "うまくいきませんでした。しばらくしてからもう一度お試しください。"),
                    absente: f.t("This font is not on this computer, so nothing was changed.", "Cette police n'est pas sur cet ordinateur, donc rien n'a changé.", "このフォントはこのコンピューターにないため、何も変更していません。"),
                    illisible: f.t("Can't read the current settings. You can still try a change.", "Impossible de lire les réglages actuels. Tu peux quand même essayer un changement.", "現在の設定を読み取れません。変更はお試しいただけます。")
                })[f.message] ?? "" }
        }

        BusyIndicator { visible: f.occupe && !f.e; running: visible; Layout.alignment: Qt.AlignHCenter }

        Flickable {
            id: defil
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; contentWidth: width; contentHeight: pile.implicitHeight + 4
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            visible: !!f.e
            ColumnLayout { id: pile; width: defil.width - 12; spacing: 12; enabled: !f.occupe; opacity: f.occupe ? .6 : 1

                Rubrique { titre: f.t("Text size", "Taille du texte", "文字の大きさ")
                    aide: f.t("Makes the text of the system and of most apps bigger. A few apps need to be closed and opened again.", "Agrandit le texte du système et de la plupart des applis. Quelques applis demandent d'être fermées puis rouvertes.", "システムとほとんどのアプリの文字を大きくします。一部のアプリは、いったん閉じて開き直す必要があります。")
                    Choix { pal: f.pal; Layout.fillWidth: true; courant: f.e ? f.e.texte : ""; onChoisi: v => f.regler("texte", v)
                        options: [{ v: "normal", label: f.t("Normal", "Normal", "ふつう"), apercu: "Aa", taille: 18 }, { v: "grand", label: f.t("Large", "Grand", "大きい"), apercu: "Aa", taille: 23 },
                                  { v: "tres-grand", label: f.t("Very large", "Très grand", "とても大きい"), apercu: "Aa", taille: 29 }, { v: "enorme", label: f.t("Huge", "Énorme", "特大"), apercu: "Aa", taille: 37 }] }
                }

                Rubrique { titre: f.t("Mouse pointer", "Curseur de la souris", "マウスカーソル")
                    aide: f.t("Easier to find on the screen. Apps that are already open may keep the old size until you reopen them.", "Plus facile à retrouver sur l'écran. Les applis déjà ouvertes gardent parfois l'ancienne taille jusqu'à leur réouverture.", "画面で見つけやすくなります。すでに開いているアプリは、開き直すまで前の大きさのままのことがあります。")
                    Choix { pal: f.pal; Layout.fillWidth: true; courant: f.e ? f.e.curseur : ""; onChoisi: v => f.regler("curseur", v)
                        options: [{ v: "normal", label: f.t("Normal", "Normal", "ふつう"), apercu: "↖", taille: 24 }, { v: "grand", label: f.t("Large", "Grand", "大きい"), apercu: "↖", taille: 36 },
                                  { v: "tres-grand", label: f.t("Very large", "Très grand", "とても大きい"), apercu: "↖", taille: 48 }] }
                }

                Rubrique { titre: f.t("Colors for color blindness", "Couleurs pour les daltoniens", "色覚のための色補正")
                    aide: f.t("Changes the colors of the whole screen so that they are easier to tell apart. Pick the kind that fits you, and look at the colors below.", "Change les couleurs de tout l'écran pour mieux les distinguer. Choisis celle qui te convient, et regarde les couleurs ci-dessous.", "画面全体の色を、見分けやすい色に変えます。合うものを選び、下の色を見て確かめてください。")
                    Choix { pal: f.pal; Layout.fillWidth: true; courant: f.e ? f.e.daltonisme : ""; onChoisi: v => f.regler("daltonisme", v)
                        options: [{ v: "aucun", label: f.t("None", "Aucune", "なし") }, { v: "protanopie", label: f.t("Little red (protanopia)", "Peu de rouge (protanopie)", "赤が弱い（1型）") },
                                  { v: "deuteranopie", label: f.t("Little green (deuteranopia)", "Peu de vert (deutéranopie)", "緑が弱い（2型）") }, { v: "tritanopie", label: f.t("Little blue (tritanopia)", "Peu de bleu (tritanopie)", "青が弱い（3型）") }] }
                    RowLayout { Layout.fillWidth: true; spacing: 6
                        Repeater { model: [{ c: "#e53935", n: f.t("Red", "Rouge", "赤") }, { c: "#fb8c00", n: f.t("Orange", "Orange", "橙") }, { c: "#fdd835", n: f.t("Yellow", "Jaune", "黄") }, { c: "#43a047", n: f.t("Green", "Vert", "緑") },
                                            { c: "#00acc1", n: f.t("Cyan", "Cyan", "水色") }, { c: "#1e5bd8", n: f.t("Blue", "Bleu", "青") }, { c: "#8e24aa", n: f.t("Purple", "Violet", "紫") }, { c: "#ec407a", n: f.t("Pink", "Rose", "ピンク") }]
                            ColumnLayout { required property var modelData; Layout.fillWidth: true; Layout.preferredWidth: 1; spacing: 4
                                Rectangle { Layout.fillWidth: true; implicitHeight: 40; radius: 10; color: modelData.c; border { width: 1; color: Qt.alpha("white", .25) } }
                                Text { Layout.fillWidth: true; text: modelData.n; horizontalAlignment: Text.AlignHCenter; color: f.pal.texte; font.pixelSize: 12; elide: Text.ElideRight }
                            }
                        }
                    }
                }

                Rubrique { titre: f.t("Animations", "Animations", "アニメーション")
                    aide: f.t("Fewer movements on the screen, calmer for the eyes. Windows then appear at once.", "Moins de mouvements à l'écran, plus calme pour les yeux. Les fenêtres apparaissent alors d'un coup.", "画面の動きを減らして、目にやさしくします。ウィンドウはすぐに表示されます。")
                    Choix { pal: f.pal; Layout.fillWidth: true; courant: f.e ? f.e.animations : ""; onChoisi: v => f.regler("animations", v)
                        options: [{ v: "normales", label: f.t("As usual", "Comme d'habitude", "いつも通り") }, { v: "reduites", label: f.t("Reduced", "Réduites", "減らす") }] }
                }

                Rubrique { titre: f.t("Font that is easier to read", "Police plus facile à lire", "読みやすいフォント")
                    visible: !!f.e && (f.e.polices.atkinson || f.e.polices.opendyslexic)
                    aide: f.t("Helps with dyslexia and poor eyesight. It applies to the text of the system and of most apps.", "Aide en cas de dyslexie ou de vue fatiguée. Elle s'applique au texte du système et de la plupart des applis.", "ディスレクシアや見えにくさを助けます。システムとほとんどのアプリの文字に使われます。")
                    Choix { pal: f.pal; Layout.fillWidth: true; courant: f.e ? f.e.police : ""; onChoisi: v => f.regler("police", v)
                        options: [{ v: "defaut", label: f.t("Usual", "Habituelle", "いつもの"), apercu: "Abc 123", taille: 20 }]
                            .concat(f.e && f.e.polices.atkinson ? [{ v: "atkinson", label: "Atkinson Hyperlegible", apercu: "Abc 123", taille: 20, famille: "Atkinson Hyperlegible Next" }] : [])
                            .concat(f.e && f.e.polices.opendyslexic ? [{ v: "opendyslexic", label: "OpenDyslexic", apercu: "Abc 123", taille: 20, famille: "OpenDyslexic" }] : []) }
                }

                Rubrique { titre: f.t("Screen magnifier", "Loupe de l'écran", "画面拡大鏡")
                    aide: f.t("Zooms into a part of the screen. Turn it on, then use these keys:", "Agrandit une partie de l'écran. Active-la, puis utilise ces touches :", "画面の一部を拡大します。オンにして、次のキーを使います。")
                    RowLayout { Layout.fillWidth: true; spacing: 8; visible: !!f.e && f.e.loupe
                        Touche { texte: "Win  +" } Text { text: f.t("zoom in", "agrandir", "拡大"); color: f.pal.texte }
                        Touche { texte: "Win  −" } Text { text: f.t("zoom out", "réduire", "縮小"); color: f.pal.texte }
                        Touche { texte: "Win  0" } Text { text: f.t("back to normal", "taille normale", "元に戻す"); color: f.pal.texte }
                        Item { Layout.fillWidth: true }
                    }
                    Bouton { pal: f.pal; principal: !!f.e && !f.e.loupe; text: f.e && f.e.loupe ? f.t("Turn the magnifier off", "Désactiver la loupe", "拡大鏡をオフにする") : f.t("Turn the magnifier on", "Activer la loupe", "拡大鏡をオンにする")
                        onClicked: f.regler("loupe", f.e.loupe ? "non" : "oui") }
                }

                Rubrique { titre: f.t("Screen reader", "Lecteur d'écran", "スクリーンリーダー")
                    visible: !!f.e && f.e.lecteur.disponible
                    aide: f.t("Reads aloud what is on the screen. Start it here, and stop it here when you don't need it.", "Lit à voix haute ce qui est à l'écran. Lance-le ici, et arrête-le ici quand tu n'en as plus besoin.", "画面の内容を声で読み上げます。ここで開始し、不要になったらここで停止します。")
                    Bouton { pal: f.pal; principal: !!f.e && !f.e.lecteur.actif; text: f.e && f.e.lecteur.actif ? f.t("Stop the screen reader", "Arrêter le lecteur d'écran", "スクリーンリーダーを停止") : f.t("Start the screen reader", "Lancer le lecteur d'écran", "スクリーンリーダーを開始")
                        onClicked: f.regler("lecteur", f.e.lecteur.actif ? "non" : "oui") }
                }
            }
        }

        RowLayout { Layout.fillWidth: true; spacing: 12
            BusyIndicator { visible: f.occupe && !!f.e; running: visible; implicitWidth: 32; implicitHeight: 32 }
            Item { Layout.fillWidth: true }
            Bouton { pal: f.pal; principal: !!f.e && f.e.modifie; enabled: !f.occupe && !!f.e && f.e.modifie
                text: f.t("Put everything back as before", "Tout remettre comme avant", "すべて元に戻す"); onClicked: f.toutRemettre() }
        }
    }
}

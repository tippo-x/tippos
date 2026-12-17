import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtQuick.Controls.impl

ApplicationWindow {
    id: f
    visible: true
    width: 700; height: 840; minimumWidth: 560; minimumHeight: 560
    title: t("Games", "Jeux", "ゲーム")
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window, ok: systeme.window.hslLightness < .5 ? "#3ddc97" : "#0b7a4b", alerte: systeme.window.hslLightness < .5 ? "#ff7b7b" : "#c22f2f" })
    color: Qt.alpha(systeme.window, .72)
    font.family: Qt.application.font.family; font.weight: Font.Medium; font.pixelSize: 14

    readonly property int l: Qt.locale().name.startsWith("fr") ? 1 : Qt.locale().name.startsWith("ja") ? 2 : 0
    function t(en, fr, ja) { return l === 1 ? fr : l === 2 ? ja : en; }
    function arg(n) { const i = Qt.application.arguments.indexOf(n); return i > 0 ? Qt.application.arguments[i + 1] : ""; }
    readonly property string demo: arg("--demo")
    readonly property string outil: "/usr/libexec/tippos/jeux"

    property var installe: ({ steam: true, epic: false, gog: false, battlenet: false })
    property bool mesures: false
    property string mesuresMessage: ""           // "", "ok", "reseau", "partiel"
    property var manettes: []
    property string en_cours: ""                 // boutique en cours d'installation
    property real pct: -1
    property int mo: 0                   // déjà reçus, quand on ne connaît pas le total
    property string phase: ""
    property var messages: ({})                  // boutique -> "reseau" | "erreur" | "lance"

    function dire(b, m) { const x = Object.assign({}, messages); x[b] = m; messages = x; }
    function lire() { if (demo) return; Systeme.executer("etat", [outil, "etat"]); Systeme.executer("manettes", [outil, "manettes"]); }
    function installer(b) { dire(b, ""); en_cours = b; pct = -1; mo = 0; phase = "prepare"; Systeme.executer("installer", [outil, "installer", b]); suivi.start(); }
    function ouvrir(b) { Systeme.executer("ouvrir", [outil, "ouvrir", b]); }
    function regler(oui) { mesuresMessage = ""; mesures = oui; if (!demo) Systeme.executer("mesures", [outil, "mesures", oui ? "oui" : "non"]); }
    function web(u) { Qt.openUrlExternally(u); }

    Component.onCompleted: {
        Systeme.verre(f);
        if (demo) { cas(demo); if (arg("--capture")) minuteur.start(); } else lire();
    }
    Timer { id: minuteur; interval: 1200; onTriggered: { Systeme.capturer(f, f.arg("--capture")); Qt.quit(); } }
    Timer { interval: 4000; repeat: true; running: !f.demo; onTriggered: f.lire() }
    Timer { id: suivi; interval: 1000; repeat: true; onTriggered: Systeme.executer("avancement", [f.outil, "avancement"]) }

    function cas(c) {
        installe = { steam: true, epic: false, gog: false, battlenet: false }; mesures = false; mesuresMessage = ""; en_cours = ""; messages = {};
        manettes = [{ nom: "Xbox Wireless Controller", batterie: 72 }, { nom: "DualSense Wireless Controller", batterie: null }];
        if (c === "normal") installe = { steam: true, epic: true, gog: true, battlenet: false };
        else if (c === "installation") { en_cours = "epic"; phase = "installe"; mo = 320; }
        else if (c === "reseau") messages = { epic: "reseau", gog: "reseau" };
        else if (c === "erreur") messages = { battlenet: "erreur" };
        else if (c === "sansmanette") { manettes = []; installe = { steam: true, epic: true, gog: true, battlenet: true }; }
        else if (c === "mesures") { mesures = true; mesuresMessage = "ok"; installe = { steam: true, epic: true, gog: true, battlenet: true }; }
    }

    Connections {
        target: Systeme
        function onFini(id, code, sortie) {
            if (id === "etat") {
                try { const e = JSON.parse(sortie); const x = {}; for (const k in e.boutiques) x[k] = e.boutiques[k].installee; f.installe = x; if (f.mesuresMessage === "") f.mesures = e.mesures; } catch (x) {}
            } else if (id === "manettes") {
                try { f.manettes = JSON.parse(sortie); } catch (x) {}
            } else if (id === "avancement") {
                try { const a = JSON.parse(sortie); f.pct = a.pct; f.phase = a.phase; f.mo = a.mo; } catch (x) {}
            } else if (id === "installer") {
                const b = f.en_cours; suivi.stop(); f.en_cours = "";
                f.dire(b, code === 0 ? (b === "battlenet" ? "lance" : "") : code === 5 ? "reseau" : "erreur");
                f.lire();
            } else if (id === "mesures") {
                try { const r = JSON.parse(sortie); let ok = true, rs = false;
                    for (const k in r.applis) if (r.applis[k] !== "ok" && r.applis[k] !== "absente") { ok = false; if (r.applis[k] === "reseau") rs = true; }
                    f.mesuresMessage = !r.mesures ? "ok" : ok ? "ok" : rs ? "reseau" : "partiel";
                } catch (x) { f.mesuresMessage = "partiel"; }
            }
        }
    }

    component Etiquette: Text { color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12; font.weight: Font.DemiBold; font.capitalization: Font.AllUppercase; font.letterSpacing: .6 }
    component Doux: Text { color: Qt.alpha(f.pal.texte, .72); wrapMode: Text.Wrap; Layout.fillWidth: true }

    // Une boutique : son nom, ce qu'elle est, son état réel et un seul bouton
    component Boutique: Carte {
        id: c
        property string cle
        property string nom
        property string detail
        readonly property bool ici: !!f.installe[cle]
        readonly property bool actif: f.en_cours === cle
        readonly property bool pris: f.en_cours !== ""
        readonly property string msg: f.messages[cle] ?? ""
        pal: f.pal
        Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
        implicitHeight: col.implicitHeight + 36
        border.color: ici ? f.pal.ok : Qt.alpha(f.pal.texte, .10)
        ColumnLayout { id: col; anchors { fill: parent; margins: 18 } spacing: 8
            Text { text: c.nom; color: f.pal.texte; font.pixelSize: 20; font.weight: Font.Bold; Layout.fillWidth: true; elide: Text.ElideRight }
            Doux { text: c.detail; font.pixelSize: 13 }
            Text { Layout.fillWidth: true; font.pixelSize: 13; font.weight: Font.DemiBold; wrapMode: Text.Wrap
                color: c.msg === "reseau" || c.msg === "erreur" ? f.pal.alerte : c.ici || c.msg === "lance" ? f.pal.ok : Qt.alpha(f.pal.texte, .62)
                text: c.actif ? (f.phase === "telecharge" ? f.t("Downloading…", "Téléchargement…", "ダウンロード中…") : f.phase === "installe" ? f.t("Installing…", "Installation…", "インストール中…") + (f.mo > 4 ? f.t(" %1 MB received", " %1 Mo reçus", " %1 MB 受信済み").arg(f.mo) : "") : f.t("Getting ready…", "Préparation…", "準備中…"))
                    : c.msg === "reseau" ? f.t("No Internet connection. Check your network and try again.", "Pas d'Internet. Vérifie ta connexion et réessaie.", "インターネットに接続できません。接続を確認してもう一度お試しください。")
                    : c.msg === "erreur" ? f.t("That didn't work. Try again in a moment.", "Ça n'a pas marché. Réessaie dans un instant.", "うまくいきませんでした。しばらくしてからもう一度お試しください。")
                    : c.msg === "lance" ? f.t("The installer is opening. The first time, it takes 2 to 3 minutes. Then accept Blizzard's terms in its window.", "L'installateur s'ouvre. La première fois, compte 2 à 3 minutes. Accepte ensuite les conditions de Blizzard dans sa fenêtre.", "インストーラーを開いています。初回は2〜3分かかります。そのあと、ウィンドウで Blizzard の規約に同意してください。")
                    : c.ici ? f.t("Installed", "Installé", "インストール済み") : f.t("Not installed", "Pas installé", "未インストール") }
            Barre { visible: c.actif; Layout.fillWidth: true; indeterminate: f.pct < 0; value: Math.max(0, f.pct) / 100 }
            Bouton { pal: f.pal; principal: !c.ici; enabled: !c.pris
                text: c.actif ? f.t("Please wait…", "Un instant…", "お待ちください…") : c.ici ? f.t("Open", "Ouvrir", "開く") : f.t("Install", "Installer", "インストール")
                onClicked: c.ici ? f.ouvrir(c.cle) : f.installer(c.cle) }
        }
    }
    component Barre: Item {
        property bool indeterminate: false
        property real value: 0
        implicitHeight: 6
        clip: true
        Rectangle { anchors.fill: parent; radius: 3; color: Qt.alpha(f.pal.texte, .12) }
        property real va: 0
        SequentialAnimation on va { running: parent.indeterminate; loops: Animation.Infinite
            NumberAnimation { from: 0; to: 1; duration: 1100 } NumberAnimation { to: 0; duration: 1100 } }
        Rectangle { radius: 3; color: f.pal.accent; height: parent.height
            width: parent.indeterminate ? parent.width * .3 : parent.width * parent.value
            x: parent.indeterminate ? parent.va * parent.width * .7 : 0 }
    }

    ScrollView {
        anchors.fill: parent; contentWidth: availableWidth; clip: true
        ColumnLayout {
            width: f.width - 64; x: 32; spacing: 14
            Item { Layout.preferredHeight: 18 }
            RowLayout { spacing: 14; Layout.fillWidth: true
                IconImage { name: "tippos-jeux"; sourceSize: Qt.size(112, 112); Layout.preferredWidth: 52; Layout.preferredHeight: 52 }
                Text { text: f.title; color: f.pal.texte; font.pixelSize: 28; font.weight: Font.Bold; Layout.fillWidth: true }
            }
            Doux { text: f.t("Pick your store, click Install, and play. Nothing is installed until you ask.", "Choisis ta boutique, clique sur Installer, et joue. Rien n'est installé tant que tu ne le demandes pas.", "ストアを選んで「インストール」を押すだけ。あなたが選ぶまで何もインストールされません。") }

            Etiquette { text: f.t("Stores", "Boutiques", "ストア") }
            GridLayout { uniformCellHeights: true; columns: f.width > 640 ? 2 : 1; columnSpacing: 14; rowSpacing: 14; Layout.fillWidth: true
                Boutique { cle: "steam"; nom: "Steam"; detail: f.t("Your Steam library and the Steam store.", "Ta bibliothèque Steam et la boutique Steam.", "Steam のライブラリとストア。") }
                Boutique { cle: "epic"; nom: "Epic Games"; detail: f.t("Your Epic Games library, through the Heroic app.", "Ta bibliothèque Epic Games, grâce à l'appli Heroic.", "Heroic アプリで Epic Games のライブラリを使えます。") }
                Boutique { cle: "gog"; nom: "GOG"; detail: f.t("Your GOG library, through the Heroic app.", "Ta bibliothèque GOG, grâce à l'appli Heroic.", "Heroic アプリで GOG のライブラリを使えます。") }
                Boutique { cle: "battlenet"; nom: "Battle.net"; detail: f.t("Blizzard's launcher, installed with the official installer.", "Le lanceur de Blizzard, installé avec l'installateur officiel.", "Blizzard のランチャー。公式インストーラーを使います。") }
            }

            Etiquette { text: f.t("Performance", "Performances", "パフォーマンス") }
            Carte { pal: f.pal; Layout.fillWidth: true; implicitHeight: perf.implicitHeight + 36
                ColumnLayout { id: perf; anchors { fill: parent; margins: 18 } spacing: 8
                    RowLayout { Layout.fillWidth: true; spacing: 12
                        Text { text: f.t("See performance in games", "Voir les performances", "パフォーマンスを表示"); color: f.pal.texte; font.pixelSize: 16; font.weight: Font.DemiBold; Layout.fillWidth: true; wrapMode: Text.Wrap }
                        Interrupteur { pal: f.pal; checked: f.mesures; onToggled: f.regler(checked) }
                    }
                    Doux { text: f.t("Shows frames per second, temperature and load on top of your game. Works in Steam, Heroic and Battle.net games that use Vulkan, which is most of them. Restart the store to apply it.",
                        "Affiche les images par seconde, la température et la charge par-dessus ton jeu. Ça marche dans les jeux de Steam, Heroic et Battle.net qui utilisent Vulkan, donc presque tous. Relance la boutique pour que ça s'applique.",
                        "ゲーム画面の上にフレームレート、温度、負荷を表示します。Vulkan を使うほとんどのゲームで、Steam・Heroic・Battle.net に対応します。反映するにはストアを再起動してください。") }
                    Text { visible: f.mesuresMessage === "reseau" || f.mesuresMessage === "partiel"; Layout.fillWidth: true; wrapMode: Text.Wrap; color: f.pal.alerte; font.weight: Font.DemiBold
                        text: f.mesuresMessage === "reseau" ? f.t("No Internet: it will not work in Heroic and Battle.net until you are online. Switch it on again then.", "Pas d'Internet : ça ne marchera pas dans Heroic et Battle.net tant que tu n'es pas connecté. Réactive-le à ce moment-là.", "インターネットに接続できないため、Heroic と Battle.net ではまだ使えません。接続後にもう一度オンにしてください。")
                            : f.t("It could not be set up everywhere. It works in Steam; try again in a moment for the others.", "Ça n'a pas pu être réglé partout. Ça marche dans Steam ; réessaie dans un instant pour les autres.", "すべてには設定できませんでした。Steam では使えます。他はしばらくしてからもう一度お試しください。") }
                }
            }

            Etiquette { text: f.t("Controllers", "Manettes", "コントローラー") }
            Carte { pal: f.pal; Layout.fillWidth: true; implicitHeight: man.implicitHeight + 36
                ColumnLayout { id: man; anchors { fill: parent; margins: 18 } spacing: 10
                    Repeater { model: f.manettes
                        RowLayout { Layout.fillWidth: true; spacing: 12
                            Text { text: modelData.nom; color: f.pal.texte; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                            Text { visible: modelData.batterie !== null && modelData.batterie !== undefined; color: Qt.alpha(f.pal.texte, .72)
                                text: f.t("Battery ", "Batterie ", "バッテリー ") + modelData.batterie + " %" }
                        }
                    }
                    Doux { visible: f.manettes.length === 0
                        text: f.t("No controller found. Plug one in with its cable, or turn it on to pair it by Bluetooth. It shows up here by itself.", "Aucune manette trouvée. Branche-en une avec son câble, ou allume-la pour l'associer en Bluetooth. Elle apparaîtra ici toute seule.", "コントローラーが見つかりません。ケーブルで接続するか、電源を入れて Bluetooth でペアリングしてください。ここに自動で表示されます。") }
                }
            }

            Etiquette { text: f.t("Will my game work?", "Est-ce que mon jeu marche ?", "このゲームは動く？") }
            Carte { pal: f.pal; Layout.fillWidth: true; implicitHeight: aide.implicitHeight + 36
                ColumnLayout { id: aide; anchors { fill: parent; margins: 18 } spacing: 10
                    Doux { text: f.t("Most games run well. Some online games refuse to start on Linux because of their anti-cheat. Look yours up first.", "La plupart des jeux tournent bien. Certains jeux en ligne refusent de démarrer sous Linux à cause de leur anti-triche. Cherche le tien avant.", "ほとんどのゲームは問題なく動きます。ただし、一部のオンラインゲームはアンチチートのため Linux では起動できません。事前に確認しましょう。") }
                    Flow { Layout.fillWidth: true; spacing: 10
                        Bouton { pal: f.pal; text: "ProtonDB"; onClicked: f.web("https://www.protondb.com") }
                        Bouton { pal: f.pal; text: "Are We Anti-Cheat Yet?"; onClicked: f.web("https://areweanticheatyet.com") }
                    }
                }
            }
            Item { Layout.preferredHeight: 18 }
        }
    }
}

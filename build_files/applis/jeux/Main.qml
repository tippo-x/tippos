import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtQuick.Controls.impl

ApplicationWindow {
    id: f
    visible: true
    width: 760; height: 800; minimumWidth: 560; minimumHeight: 560
    title: t("Games", "Jeux", "ゲーム")
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window, ok: systeme.window.hslLightness < .5 ? "#3ddc97" : "#0b7a4b", alerte: systeme.window.hslLightness < .5 ? "#ff7b7b" : "#c22f2f" })
    color: "transparent"; background: Rectangle { color: Qt.alpha(systeme.window, .80) }      // jamais dans color : Qt y oublie de doser la teinte, et la page devenait plus claire que la barre de titre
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

    // Une boutique : une ligne, son état réel et un seul bouton
    component Boutique: Ligne {
        id: c
        property string cle
        property string quoi
        readonly property bool ici: !!f.installe[cle]
        readonly property bool actif: f.en_cours === cle
        readonly property string msg: f.messages[cle] ?? ""
        pal: f.pal
        couleurDetail: msg === "reseau" || msg === "erreur" ? f.pal.alerte : msg === "lance" ? f.pal.ok : Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .58 : .78)
        detail: actif ? (f.phase === "telecharge" ? f.t("Downloading…", "Téléchargement…", "ダウンロード中…") : f.phase === "installe" ? f.t("Installing…", "Installation…", "インストール中…") + (f.mo > 4 ? f.t(" %1 MB received", " %1 Mo reçus", " %1 MB 受信済み").arg(f.mo) : "") : f.t("Getting ready…", "Préparation…", "準備中…"))
            : msg === "reseau" ? f.t("No Internet connection. Check your network and try again.", "Pas d’Internet. Vérifie ta connexion et réessaie.", "インターネットに接続できません。接続を確認してもう一度お試しください。")
            : msg === "erreur" ? f.t("That didn’t work. Try again in a moment.", "Ça n’a pas marché. Réessaie dans un instant.", "うまくいきませんでした。しばらくしてからもう一度お試しください。")
            : msg === "lance" ? f.t("The installer is opening. The first time, it takes 2 to 3 minutes. Then accept Blizzard’s terms in its window.", "L’installateur s’ouvre. La première fois, compte 2 à 3 minutes. Accepte ensuite les conditions de Blizzard dans sa fenêtre.", "インストーラーを開いています。初回は2〜3分かかります。そのあと、ウィンドウで Blizzard の規約に同意してください。")
            : quoi
        dessous: Barre { visible: c.actif; width: parent.width; indeterminate: f.pct < 0; value: Math.max(0, f.pct) / 100 }
        Bouton { pal: f.pal; principal: !c.ici && !c.actif; enabled: f.en_cours === ""
            text: c.actif ? f.t("Please wait…", "Un instant…", "お待ちください…") : c.ici ? f.t("Open", "Ouvrir", "開く") : f.t("Install", "Installer", "インストール")
            Accessible.name: text + " " + c.titre
            onClicked: c.ici ? f.ouvrir(c.cle) : f.installer(c.cle) }
    }
    component Barre: Item {
        property bool indeterminate: false
        property real value: 0
        height: visible ? 6 : 0
        clip: true
        Rectangle { anchors.fill: parent; radius: 3; color: Qt.alpha(f.pal.texte, .12) }
        property real va: 0
        SequentialAnimation on va { running: parent.indeterminate && parent.visible && Systeme.animations; loops: Animation.Infinite
            NumberAnimation { from: 0; to: 1; duration: 1100 } NumberAnimation { to: 0; duration: 1100 } }
        Rectangle { radius: 3; color: f.pal.accent; height: parent.height
            width: parent.indeterminate ? parent.width * .3 : parent.width * parent.value
            x: parent.indeterminate ? parent.va * parent.width * .7 : 0 }
    }

    Defilement {
        anchors.fill: parent; pal: f.pal
        EnTete { width: parent.width; pal: f.pal; icone: "tippos-jeux"; titre: f.title; phrase: f.t("Pick your store and play.", "Choisis ta boutique et joue.", "ストアを選んで、すぐに遊べます。") }

        Intertitre { pal: f.pal; text: f.t("Stores", "Boutiques", "ストア") }
        Groupe { pal: f.pal; width: parent.width
            Boutique { cle: "steam"; icone: "steam"; titre: "Steam"; quoi: f.t("Your library and the Steam store", "Ta bibliothèque et la boutique Steam", "ライブラリと Steam ストア") }
            Boutique { cle: "epic"; glyphe: "etincelle"; teinte: "gris"; titre: "Epic Games"; quoi: f.t("Through the Heroic app", "Par l’appli Heroic", "Heroic アプリで利用") }
            Boutique { cle: "gog"; glyphe: "disque-jeu"; teinte: "violet"; titre: "GOG"; quoi: f.t("Through the Heroic app", "Par l’appli Heroic", "Heroic アプリで利用") }
            Boutique { cle: "battlenet"; glyphe: "portail"; teinte: "bleu"; titre: "Battle.net"; quoi: f.t("Blizzard games, with the official installer", "Les jeux Blizzard, avec l’installateur officiel", "Blizzard のゲーム（公式インストーラー）") }
        }

        Intertitre { pal: f.pal; text: f.t("While you play", "Pendant le jeu", "プレイ中") }
        Groupe { pal: f.pal; width: parent.width
            Ligne { pal: f.pal; glyphe: "jauge"; teinte: "lagon"; titre: f.t("See performance", "Voir les performances", "パフォーマンスを表示")
                couleurDetail: f.mesuresMessage === "reseau" || f.mesuresMessage === "partiel" ? f.pal.alerte : Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .58 : .78)
                detail: f.mesuresMessage === "reseau" ? f.t("No Internet: it will not work in Heroic and Battle.net until you are online. Switch it on again then.", "Pas d’Internet : ça ne marchera pas dans Heroic et Battle.net tant que tu n’es pas connecté. Réactive-le à ce moment-là.", "インターネットに接続できないため、Heroic と Battle.net ではまだ使えません。接続後にもう一度オンにしてください。")
                    : f.mesuresMessage === "partiel" ? f.t("It could not be set up everywhere. It works in Steam; try again in a moment for the others.", "Ça n’a pas pu être réglé partout. Ça marche dans Steam ; réessaie dans un instant pour les autres.", "すべてには設定できませんでした。Steam では使えます。他はしばらくしてからもう一度お試しください。")
                    : f.mesures ? f.t("On. Restart the store to see it in your games.", "Activé. Relance la boutique pour le voir dans tes jeux.", "オン。反映するにはストアを再起動してください。")
                    : f.t("Frames per second, temperature and load", "Images par seconde, température et charge", "フレームレート、温度、負荷")
                info: f.t("Works in Steam, Heroic and Battle.net games that use Vulkan, which is most of them.", "Ça marche dans les jeux de Steam, Heroic et Battle.net qui utilisent Vulkan, donc presque tous.", "Vulkan を使うほとんどのゲーム（Steam・Heroic・Battle.net）に対応します。")
                Interrupteur { pal: f.pal; checked: f.mesures; onToggled: f.regler(checked); Accessible.name: f.t("See performance", "Voir les performances", "パフォーマンスを表示") }
            }
        }

        Intertitre { pal: f.pal; text: f.t("Controllers", "Manettes", "コントローラー") }
        Groupe { pal: f.pal; width: parent.width
            Repeater { model: f.manettes
                Ligne { pal: f.pal; glyphe: "manette"; teinte: "nuit"; titre: modelData.nom; detail: f.t("Connected", "Connectée", "接続済み")
                    valeur: modelData.batterie !== null && modelData.batterie !== undefined ? modelData.batterie + " %" : "" }
            }
            Ligne { pal: f.pal; visible: f.manettes.length === 0; glyphe: "manette"; teinte: "nuit"; titre: f.t("No controller", "Aucune manette", "コントローラーなし")
                detail: f.t("Plug one in, or turn it on to pair it by Bluetooth.", "Branche-en une, ou allume-la pour l’associer en Bluetooth.", "ケーブルで接続するか、電源を入れて Bluetooth でペアリングしてください。") }
        }

        Intertitre { pal: f.pal; text: f.t("Will my game work?", "Est-ce que mon jeu marche ?", "このゲームは動く？") }
        Groupe { pal: f.pal; width: parent.width
            Ligne { pal: f.pal; cliquable: true; valeur: "protondb.com"; titre: f.t("Look up a game", "Chercher un jeu", "ゲームを調べる"); detail: f.t("Most games run well", "La plupart des jeux tournent bien", "ほとんどのゲームは問題なく動きます"); onClic: f.web("https://www.protondb.com") }
            Ligne { pal: f.pal; cliquable: true; valeur: "areweanticheatyet.com"; titre: f.t("Online games", "Jeux en ligne", "オンラインゲーム"); detail: f.t("Some refuse Linux because of their anti-cheat", "Certains refusent Linux à cause de leur anti-triche", "アンチチートのため Linux で起動できないものがあります"); onClic: f.web("https://areweanticheatyet.com") }
        }
    }
}

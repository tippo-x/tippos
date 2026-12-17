import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtCore
import "raccourcis.js" as Racc
import "fiches.js" as Fic
import "decouvrir.js" as Ges
import "actions.js" as Act

ApplicationWindow {
    id: f
    visible: true
    width: 1000; height: 740; minimumWidth: 800; minimumHeight: 600
    title: t("Help", "Aide", "ヘルプ")
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window })
    color: Qt.alpha(systeme.window, .72)
    font.family: Qt.application.font.family; font.weight: Font.Medium; font.pixelSize: 14

    readonly property int l: Qt.locale().name.startsWith("fr") ? 1 : Qt.locale().name.startsWith("ja") ? 2 : 0
    function t(en, fr, ja) { return l === 1 ? fr : l === 2 ? ja : en; }
    function tr(o) { return l === 1 ? o.fr : l === 2 ? o.ja : o.en; }          // un texte {en, fr, ja} des fichiers de données

    // --demo <cas> --capture <fichier> : montre un état sans toucher au système, et enregistre une image (contrôles de fabrication)
    function arg(n) { const i = Qt.application.arguments.indexOf(n); return i > 0 ? Qt.application.arguments[i + 1] : ""; }
    readonly property string demo: arg("--demo")

    property int onglet: 0                    // 0 Découvrir, 1 Comment faire, 2 Raccourcis
    property string requete: ""
    property string survol: ""                // raccourci sous la souris
    property string choix: ""                 // raccourci choisi d'un clic
    property string auto: ""                  // raccourci montré tout seul quand rien n'est choisi
    property string message: ""
    property string disposition: l === 1 ? "azerty" : l === 2 ? "jis" : "qwerty"
    property string faitsDemo: ""
    readonly property string faits: demo ? faitsDemo : memo.faits

    Settings {
        id: memo
        location: f.demo ? "file:///tmp/tippos-aide-demo.ini" : StandardPaths.writableLocation(StandardPaths.AppConfigLocation) + "/aide.ini"
        category: "decouvrir"
        property string faits: ""
    }

    function cas(c) {
        if (c === "fiches") onglet = 1;
        else if (c === "raccourcis") { onglet = 2; choix = "texte-ecran"; }
        else if (c === "recherche") { requete = t("screen", "ecran", "画面"); }
        else if (c === "coches") { faitsDemo = "menu,cote-a-cote,controle"; }
    }
    Component.onCompleted: {
        Systeme.verre(f);
        champ.forceActiveFocus();
        if (demo) { cas(demo); if (arg("--capture")) minuteur.start(); }
    }
    Timer { id: minuteur; interval: 1400; onTriggered: { Systeme.capturer(f, f.arg("--capture")); Qt.quit(); } }

    // ---- Recherche : sans accents ni majuscules, kana et caractères pleine largeur compris
    function norm(s) {
        s = (s || "").normalize("NFKC").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
        return s.replace(/[ァ-ヶ]/g, c => String.fromCharCode(c.charCodeAt(0) - 0x60));
    }
    function toutes(o) { return o ? o.en + " " + o.fr + " " + o.ja : ""; }
    function touchesTexte(r) { return (r.touches + " " + r.aussi.join(" ")).replace(/Meta/g, "Meta Super Win"); }
    readonly property var idxRacc: Racc.RACCOURCIS.map(r => ({ d: r, h: norm(toutes(r.titre) + " " + toutes(r.mots) + " " + touchesTexte(r)) }))
    readonly property var idxFiches: Fic.FICHES.map(x => ({ d: x, h: norm(toutes(x.titre) + " " + toutes(x.mots) + " " + x.etapes.en.join(" ") + " " + x.etapes.fr.join(" ") + " " + x.etapes.ja.join(" ")) }))
    readonly property var gestes: Ges.GESTES.map((g, i) => Object.assign({}, g, { touches: g.ref.map(id => touchesDe(id)), numero: i + 1 }))
    readonly property var idxGestes: gestes.map(g => ({ d: g, h: norm(toutes(g.titre) + " " + toutes(g.texte) + " " + toutes(g.mots)) }))
    readonly property var termes: norm(requete).split(/\s+/).filter(x => x.length > 0)
    function ok(x) { for (const w of termes) if (x.h.indexOf(w) < 0) return false; return true; }
    readonly property var resRacc: idxRacc.filter(ok)
    readonly property var resFiches: idxFiches.filter(ok)
    readonly property var resGestes: idxGestes.filter(ok)
    readonly property bool cherche: termes.length > 0

    function touchesDe(id) { for (const r of Racc.RACCOURCIS) if (r.id === id) return r.touches; return ""; }
    readonly property var ordreGroupes: ["fenetres", "bureaux", "ecran", "texte", "systeme"]
    function nomGroupe(g) {
        return ({ fenetres: t("Windows", "Fenêtres", "ウィンドウ"), bureaux: t("Desktops", "Bureaux", "デスクトップ"), ecran: t("Screen and screenshots", "Écran et captures", "画面とスクリーンショット"),
                  texte: t("Text and Japanese", "Texte et japonais", "文字と日本語"), systeme: t("System", "Système", "システム") })[g];
    }
    function aplatir(liste) {
        const out = [];
        for (const g of ordreGroupes) {
            const xs = liste.filter(x => x.d.groupe === g);
            if (xs.length === 0) continue;
            out.push({ entete: true, titre: nomGroupe(g), d: null });
            for (const x of xs) out.push({ entete: false, titre: "", d: x.d });
        }
        return out;
    }
    function nomTouche(k) {
        const m = { Meta: "Win", Shift: t("Shift", "Maj", "Shift"), Esc: t("Esc", "Échap", "Esc"), Print: t("Print", "Impr", "Print"), Space: t("Space", "Espace", "Space"), Del: t("Del", "Suppr", "Del"),
                    Left: "←", Right: "→", Up: "↑", Down: "↓", PgDown: "PgDn", Zenkaku: "半/全", Enter: t("Enter", "Entrée", "Enter") };
        return m[k] !== undefined ? m[k] : k;
    }

    // ---- Raccourci montré sur le clavier : celui sous la souris, sinon le choisi, sinon un qui défile tout seul
    readonly property string montre: survol !== "" ? survol : choix !== "" ? choix : auto
    readonly property var courant: { for (const r of Racc.RACCOURCIS) if (r.id === montre) return r; return null; }
    readonly property var allumees: courant ? courant.touches.split("+") : []
    readonly property var vitrine: ["voir-fenetres", "gauche", "texte-ecran", "controle", "capture-zone", "japonais", "menu", "tuer"]
    property int pas: 0
    Timer {
        interval: 2300; repeat: true; triggeredOnStart: true
        running: f.onglet === 2 && !f.cherche && f.survol === "" && f.choix === "" && f.demo === ""
        onTriggered: { f.auto = f.vitrine[f.pas % f.vitrine.length]; f.pas++; }
    }

    // ---- Découvrir : cases cochées, gardées entre deux ouvertures
    readonly property int nbFaits: gestes.filter(g => faits.indexOf(g.id) >= 0).length
    function basculer(id) {
        const l = faits === "" ? [] : faits.split(",");
        const i = l.indexOf(id);
        if (i >= 0) l.splice(i, 1); else l.push(id);
        if (demo) faitsDemo = l.join(","); else memo.faits = l.join(",");
    }

    // ---- Boutons : uniquement les commandes fixes de actions.js
    property var attente: ({})
    function lancer(id) {
        const a = Act.ACTIONS[id];
        if (!a || demo) return;
        message = "";
        const n = {}; n[id] = a; attente = n;
        if (a.flatpak) Systeme.executer("verif:" + id, ["flatpak", "info", a.flatpak]);
        else Systeme.executer("verif:" + id, ["sh", "-c", "command -v \"$1\" > /dev/null", "sh", a.cmd[0]]);
    }
    Connections {
        target: Systeme
        function onFini(id, code, sortie) {
            if (id.indexOf("verif:") !== 0) return;
            const a = f.attente[id.substring(6)];
            if (!a) return;
            if (code === 0) Systeme.detacher(a.cmd);
            else { f.message = a.flatpak ? "absent-magasin" : "absent"; effacer.restart(); }
        }
    }
    Timer { id: effacer; interval: 7000; onTriggered: f.message = "" }

    Shortcut { sequence: "Ctrl+F"; onActivated: champ.forceActiveFocus() }

    // ================================================================ Interface
    ColumnLayout {
        anchors { fill: parent; margins: 28; topMargin: 24; bottomMargin: 22 }
        spacing: 14

        RowLayout {
            Layout.fillWidth: true; spacing: 16
            Image { source: "file:///usr/share/icons/hicolor/scalable/apps/tippos.svg"; sourceSize: Qt.size(96, 96); Layout.preferredWidth: 44; Layout.preferredHeight: 44 }
            Text { text: f.title; color: f.pal.texte; font.pixelSize: 28; font.weight: Font.Bold }
            Item { Layout.fillWidth: true }
            TextField {
                id: champ
                Layout.preferredWidth: 400; Layout.maximumWidth: 460; Layout.fillWidth: true
                implicitHeight: 44; leftPadding: 44; rightPadding: 40
                placeholderText: f.t("Search: wifi, screenshot, 日本語…", "Cherche : wifi, capture, 日本語…", "さがす：wifi、スクリーンショット、日本語…")
                placeholderTextColor: Qt.alpha(f.pal.texte, .5)
                color: f.pal.texte; selectByMouse: true; font.pixelSize: 15
                onTextChanged: f.requete = text
                Keys.onEscapePressed: text = ""
                background: Rectangle {
                    radius: height / 2
                    color: Qt.alpha(f.pal.texte, champ.activeFocus ? .12 : .08)
                    border { width: champ.activeFocus ? 2 : 1; color: champ.activeFocus ? Qt.alpha(f.pal.accent, .85) : Qt.alpha(f.pal.texte, .14) }
                    Behavior on color { ColorAnimation { duration: 120 } }
                    // loupe
                    Item { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; opacity: .6
                        Rectangle { width: 12; height: 12; radius: 6; color: "transparent"; border { width: 2; color: f.pal.texte } }
                        Rectangle { x: 9; y: 12; width: 8; height: 2; radius: 1; color: f.pal.texte; rotation: 45; transformOrigin: Item.Left } }
                }
                Rectangle {
                    visible: champ.text.length > 0
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    width: 24; height: 24; radius: 12; color: Qt.alpha(f.pal.texte, croix.containsMouse ? .22 : .12)
                    Rectangle { anchors.centerIn: parent; width: 10; height: 2; radius: 1; color: f.pal.texte; rotation: 45 }
                    Rectangle { anchors.centerIn: parent; width: 10; height: 2; radius: 1; color: f.pal.texte; rotation: -45 }
                    MouseArea { id: croix; anchors.fill: parent; hoverEnabled: true; onClicked: { champ.text = ""; champ.forceActiveFocus(); } }
                }
            }
        }

        // Onglets
        RowLayout {
            Layout.fillWidth: true; spacing: 10; opacity: f.cherche ? .45 : 1
            Behavior on opacity { NumberAnimation { duration: 150 } }
            Bouton { pal: f.pal; principal: f.onglet === 0 && !f.cherche; text: f.t("Discover", "Découvrir", "はじめに"); onClicked: { champ.text = ""; f.onglet = 0; } }
            Bouton { pal: f.pal; principal: f.onglet === 1 && !f.cherche; text: f.t("How to", "Comment faire", "使い方"); onClicked: { champ.text = ""; f.onglet = 1; } }
            Bouton { pal: f.pal; principal: f.onglet === 2 && !f.cherche; text: f.t("Shortcuts", "Raccourcis", "ショートカット"); onClicked: { champ.text = ""; f.onglet = 2; } }
            Item { Layout.fillWidth: true }
            Text { visible: f.cherche; color: Qt.alpha(f.pal.texte, .7); font.pixelSize: 13
                text: f.t("Esc to clear the search", "Échap pour effacer la recherche", "Esc で検索を消します") }
        }

        Item {
            id: scene
            Layout.fillWidth: true; Layout.fillHeight: true

            // ---------------------------------------------------------------- Découvrir
            Flickable {
                id: pDecouvrir
                anchors.fill: parent; clip: true
                contentHeight: dec.implicitHeight; boundsBehavior: Flickable.StopAtBounds
                opacity: f.onglet === 0 && !f.cherche ? 1 : 0; visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 180 } }
                ScrollBar.vertical: ScrollBar { }
                ColumnLayout {
                    id: dec
                    width: pDecouvrir.width - 12; spacing: 12
                    Text { Layout.fillWidth: true; wrapMode: Text.Wrap; color: f.pal.texte; font.pixelSize: 20; font.weight: Font.DemiBold
                        text: f.t("Five things to try, and you are at home.", "Cinq gestes à essayer, et tu es chez toi.", "5つ試せば、もう使いこなせます。") }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 12
                        Rectangle { Layout.fillWidth: true; height: 10; radius: 5; color: Qt.alpha(f.pal.texte, .12)
                            Rectangle { height: parent.height; radius: 5; color: f.nbFaits === f.gestes.length ? "#3ddc97" : f.pal.accent
                                width: parent.width * f.nbFaits / f.gestes.length
                                Behavior on width { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 300 } } } }
                        Text { color: Qt.alpha(f.pal.texte, .8); font.pixelSize: 14; font.weight: Font.DemiBold
                            text: f.nbFaits === f.gestes.length ? f.t("All done, well done!", "Tout est fait, bravo !", "全部できました！") : f.t("%1 of %2", "%1 sur %2", "%1 / %2").arg(f.nbFaits).arg(f.gestes.length) }
                    }
                    Repeater {
                        model: f.gestes
                        delegate: GesteCarte { required property var modelData; required property int index; Layout.fillWidth: true; app: f; geste: modelData; numero: index + 1 }
                    }
                    Text { Layout.fillWidth: true; Layout.topMargin: 4; wrapMode: Text.Wrap; color: Qt.alpha(f.pal.texte, .6); font.pixelSize: 12
                        text: f.t("Win is the key with a logo, between Ctrl and Alt. Your ticks are kept for next time.", "Win est la touche avec un logo, entre Ctrl et Alt. Tes coches sont gardées pour la prochaine fois.", "Win はロゴのついたキーで、Ctrl と Alt の間にあります。チェックは次回も残ります。") }
                }
            }

            // ---------------------------------------------------------------- Comment faire
            Flickable {
                id: pFiches
                anchors.fill: parent; clip: true
                contentHeight: flot.implicitHeight + 8; boundsBehavior: Flickable.StopAtBounds
                opacity: f.onglet === 1 && !f.cherche ? 1 : 0; visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 180 } }
                ScrollBar.vertical: ScrollBar { }
                Flow {
                    id: flot
                    width: pFiches.width - 12; spacing: 12
                    Repeater {
                        model: Fic.FICHES
                        delegate: FicheCarte { required property var modelData; width: (flot.width - 12) / 2; app: f; fiche: modelData }
                    }
                }
            }

            // ---------------------------------------------------------------- Raccourcis
            Item {
                id: pRacc
                anchors.fill: parent
                opacity: f.onglet === 2 && !f.cherche ? 1 : 0; visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 180 } }
                ColumnLayout {
                    anchors.fill: parent; spacing: 8
                    Carte {
                        pal: f.pal; Layout.fillWidth: true; implicitHeight: kb.implicitHeight + 78
                        Clavier { id: kb; app: f; anchors { top: parent.top; topMargin: 16; horizontalCenter: parent.horizontalCenter }
                            width: Math.min(parent.width - 36, 18.3 * 36); disposition: f.disposition; allumees: f.allumees }
                        // Ce qui est allumé
                        RowLayout {
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14; bottomMargin: 12 }
                            spacing: 10
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; font.pixelSize: 15; font.weight: Font.DemiBold; color: f.pal.texte
                                text: f.courant ? f.tr(f.courant.titre) : f.t("Move over a shortcut to see its keys.", "Passe sur un raccourci pour voir ses touches.", "ショートカットにカーソルを合わせると、キーが光ります。") }
                            Repeater {
                                model: [{ k: "azerty", n: "AZERTY" }, { k: "qwerty", n: "QWERTY" }, { k: "jis", n: "JIS" }]
                                delegate: Rectangle {
                                    required property var modelData
                                    width: lt.implicitWidth + 20; height: 26; radius: 13
                                    color: f.disposition === modelData.k ? f.pal.accent : Qt.alpha(f.pal.texte, mz.containsMouse ? .16 : .09)
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Text { id: lt; anchors.centerIn: parent; text: modelData.n; font.pixelSize: 11; font.weight: Font.DemiBold; color: f.disposition === modelData.k ? "white" : f.pal.texte }
                                    MouseArea { id: mz; anchors.fill: parent; hoverEnabled: true; onClicked: f.disposition = modelData.k }
                                }
                            }
                        }
                    }
                    ListView {
                        id: liste
                        Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 2
                        model: f.aplatir(f.idxRacc)
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar { }
                        delegate: Item {
                            required property var modelData
                            width: liste.width - 12; height: modelData.entete ? 38 : 46
                            Text { visible: modelData.entete; anchors { left: parent.left; leftMargin: 6; bottom: parent.bottom; bottomMargin: 4 }
                                text: modelData.titre; color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12; font.weight: Font.DemiBold; font.capitalization: Font.AllUppercase; font.letterSpacing: .6 }
                            Loader { active: !modelData.entete; anchors.fill: parent
                                sourceComponent: LigneRaccourci { app: f; d: modelData.d } }
                        }
                    }
                }
            }

            // ---------------------------------------------------------------- Résultats de la recherche
            Flickable {
                id: pRes
                anchors.fill: parent; clip: true
                contentHeight: res.implicitHeight + 8; boundsBehavior: Flickable.StopAtBounds
                opacity: f.cherche ? 1 : 0; visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 150 } }
                ScrollBar.vertical: ScrollBar { }
                ColumnLayout {
                    id: res
                    width: pRes.width - 12; spacing: 6
                    Carte {
                        pal: f.pal; Layout.fillWidth: true; visible: f.resRacc.length + f.resFiches.length + f.resGestes.length === 0; implicitHeight: vide.implicitHeight + 40
                        Text { id: vide; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 20 }
                            wrapMode: Text.Wrap; color: f.pal.texte; font.pixelSize: 15
                            text: f.t("Nothing found. Try another word, like wifi, screen or print.", "Rien trouvé. Essaie un autre mot, comme wifi, écran ou imprimer.", "見つかりませんでした。wifi、画面、印刷など別の言葉を試してください。") }
                    }
                    Text { visible: f.resFiches.length > 0; text: f.t("How to", "Comment faire", "使い方"); color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12; font.weight: Font.DemiBold; font.capitalization: Font.AllUppercase; font.letterSpacing: .6; Layout.topMargin: 4 }
                    Flow {
                        Layout.fillWidth: true; spacing: 12; visible: f.resFiches.length > 0
                        Repeater { model: f.resFiches
                            delegate: FicheCarte { required property var modelData; width: (res.width - 12) / 2; app: f; fiche: modelData.d } }
                    }
                    Text { visible: f.resRacc.length > 0; text: f.t("Shortcuts", "Raccourcis", "ショートカット"); color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12; font.weight: Font.DemiBold; font.capitalization: Font.AllUppercase; font.letterSpacing: .6; Layout.topMargin: 8 }
                    Repeater { model: f.resRacc
                        delegate: LigneRaccourci { required property var modelData; Layout.fillWidth: true; app: f; d: modelData.d } }
                    Text { visible: f.resGestes.length > 0; text: f.t("Discover", "Découvrir", "はじめに"); color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12; font.weight: Font.DemiBold; font.capitalization: Font.AllUppercase; font.letterSpacing: .6; Layout.topMargin: 8 }
                    Repeater { model: f.resGestes
                        delegate: GesteCarte { required property var modelData; Layout.fillWidth: true; app: f; geste: modelData.d; numero: modelData.d.numero } }
                }
            }
        }

        // Message quand une commande n'existe pas
        Carte {
            pal: f.pal; Layout.fillWidth: true; visible: f.message !== ""; implicitHeight: mt.implicitHeight + 28; border.color: "#ff6b6b"
            Text { id: mt; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 18 }
                wrapMode: Text.Wrap; color: f.pal.texte; font.pixelSize: 14
                text: f.message === "absent-magasin"
                    ? f.t("This app is not installed yet. Look for it in the Software store.", "Cette appli n'est pas encore installée. Cherche-la dans le Magasin.", "このアプリはまだインストールされていません。ストアで探してください。")
                    : f.t("This can't be opened on this system. Nothing was changed.", "Impossible d'ouvrir ça sur ce système. Rien n'a été modifié.", "このシステムでは開けませんでした。何も変更されていません。") }
        }
    }
}

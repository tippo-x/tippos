import QtQuick
import QtQuick.Controls.Basic
import QtCore
import "raccourcis.js" as Racc
import "fiches.js" as Fic
import "decouvrir.js" as Ges
import "actions.js" as Act
import "dessins.js" as Des

ApplicationWindow {
    id: f
    visible: true
    width: 760; height: 820; minimumWidth: 620; minimumHeight: 600
    title: t("Help", "Aide", "ヘルプ")
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window, ok: systeme.window.hslLightness < .5 ? "#7fe0b0" : "#0b7a4b" })
    color: "transparent"; background: Rectangle { color: Qt.alpha(systeme.window, .80) }      // jamais dans color : Qt y oublie de doser la teinte, et la page devenait plus claire que la barre de titre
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
    property string ouverte: ""               // fiche ouverte, une seule à la fois
    readonly property int colonneTouches: 146 // largeur commune : les touches commencent toutes au même endroit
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
        if (c === "fiches") { onglet = 1; ouverte = "wifi"; }
        else if (c === "raccourcis") { onglet = 2; choix = "texte-ecran"; }
        else if (c === "recherche") { champ.text = t("screen", "ecran", "画面"); }
        else if (c === "vide") { champ.text = "zzz"; }
        else if (c === "absent") { onglet = 1; message = "absent-magasin"; }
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
        running: f.onglet === 2 && !f.cherche && f.survol === "" && f.choix === "" && f.demo === "" && f.active
        onTriggered: { f.auto = f.vitrine[f.pas % f.vitrine.length]; f.pas++; }
    }

    // ---- Comment faire : les fiches rangées par catégorie (dessins.js) ; une fiche oubliée là-bas arrive dans la dernière
    readonly property var categories: {
        const rangees = Des.CATEGORIES.reduce((a, c) => a.concat(c.fiches), []);
        const reste = Fic.FICHES.filter(x => rangees.indexOf(x.id) < 0);
        return Des.CATEGORIES.map((c, i) => ({ titre: c.titre, fiches: c.fiches.map(id => Fic.FICHES.find(x => x.id === id)).filter(x => x).concat(i === Des.CATEGORIES.length - 1 ? reste : []) }));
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
    component Note: Text { width: parent.width; leftPadding: 4; rightPadding: 4; wrapMode: Text.Wrap; color: Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .58 : .78); font { pixelSize: 13; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } }
    // Une page : elle apparaît en glissant un peu, et disparaît d'un coup pour ne jamais se mélanger à la suivante
    component Page: Defilement {
        id: pg
        property bool ici: false
        pal: f.pal; anchors.fill: parent
        visible: ici; opacity: ici ? 1 : 0
        transform: Translate { y: pg.ici ? 0 : 8; Behavior on y { NumberAnimation { duration: Systeme.entree; easing.type: Easing.OutCubic } } }
        Behavior on opacity { NumberAnimation { duration: Systeme.entree; easing.type: Easing.OutCubic } }
    }

    Column {
        id: haut
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 28; rightMargin: 28; topMargin: 8 }
        spacing: 14
        EnTete { width: parent.width; pal: f.pal; icone: "tippos-aide"; titre: f.title; phrase: f.t("Search, or have a look around.", "Cherche, ou fais le tour.", "検索するか、ひと通り見てみましょう。") }
        Recherche { id: champ; width: parent.width; pal: f.pal; effacer: f.t("Clear", "Effacer", "消去"); placeholderText: f.t("Wi-Fi, screenshot, print…", "Wi-Fi, capture, imprimer…", "Wi-Fi、スクリーンショット、印刷…"); onTextChanged: f.requete = text }
        Item { width: parent.width; height: onglets.height
            Segments { id: onglets; pal: f.pal; modele: [f.t("Discover", "Découvrir", "はじめに"), f.t("How to", "Comment faire", "使い方"), f.t("Shortcuts", "Raccourcis", "ショートカット")]
                choix: f.cherche ? -1 : f.onglet
                onChoisi: i => { f.onglet = i; champ.text = ""; choix = Qt.binding(() => f.cherche ? -1 : f.onglet); } }
            Text { anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } visible: f.cherche; color: Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .58 : .78); font { pixelSize: 13; weight: Font.Medium; hintingPreference: Font.PreferNoHinting }
                text: f.t("Esc to clear", "Échap pour effacer", "Esc で消去") }
        }
    }

    Item {
        id: scene
        anchors { left: parent.left; right: parent.right; top: haut.bottom; topMargin: 8; bottom: parent.bottom }

        // ---------------------------------------------------------------- Découvrir
        Page { ici: f.onglet === 0 && !f.cherche
            Item { width: parent.width; height: inti.height
                Intertitre { id: inti; pal: f.pal; text: f.t("Five things to try, and you are at home", "Cinq gestes à essayer, et tu es chez toi", "5つ試せば、もう使いこなせます") }
                Text { anchors { right: parent.right; rightMargin: 4; baseline: inti.baseline } color: f.nbFaits === f.gestes.length ? f.pal.ok : Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .58 : .78); font { pixelSize: 14; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting }
                    text: f.nbFaits === f.gestes.length ? f.t("All done, well done!", "Tout est fait, bravo !", "全部できました！") : f.t("%1 of %2", "%1 sur %2", "%1 / %2").arg(f.nbFaits).arg(f.gestes.length) }
            }
            Groupe { pal: f.pal; width: parent.width
                Repeater { model: f.gestes; delegate: GesteCarte { required property var modelData; app: f; geste: modelData } } }
            Note { text: f.t("Tick what you have tried: it is kept for next time. Win is the key with a logo, between Ctrl and Alt.", "Coche ce que tu as essayé : c’est gardé pour la prochaine fois. Win est la touche avec un logo, entre Ctrl et Alt.", "試したものにチェックを入れましょう。次回も残ります。Win はロゴのついたキーで、Ctrl と Alt の間にあります。") }
        }

        // ---------------------------------------------------------------- Comment faire
        Page { ici: f.onglet === 1 && !f.cherche
            Repeater { model: f.categories
                Column { id: cat; required property var modelData; width: parent.width; spacing: 10
                    Intertitre { pal: f.pal; text: f.tr(cat.modelData.titre) }
                    Groupe { pal: f.pal; width: parent.width
                        Repeater { model: cat.modelData.fiches; delegate: FicheCarte { required property var modelData; app: f; fiche: modelData } } }
                }
            }
        }

        // ---------------------------------------------------------------- Raccourcis : le clavier reste en haut, la liste défile dessous
        Item {
            anchors.fill: parent; visible: f.onglet === 2 && !f.cherche
            Groupe { id: planche; pal: f.pal; x: 28; y: 8; width: parent.width - 56
                Item { width: parent.width; height: kb.height + 80
                    Clavier { id: kb; app: f; y: 18; anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(parent.width - 36, 18.3 * 36); height: implicitHeight; disposition: f.disposition; allumees: f.allumees }
                    Text { anchors { left: kb.left; leftMargin: 3; right: dispo.left; rightMargin: 16; verticalCenter: dispo.verticalCenter } elide: Text.ElideRight; color: f.pal.texte; font { pixelSize: 15; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting }
                        text: f.courant ? f.tr(f.courant.titre) : f.t("Move over a shortcut to see its keys.", "Passe sur un raccourci pour voir ses touches.", "ショートカットにカーソルを合わせると、キーが光ります。") }
                    Segments { id: dispo; readonly property var cles: ["azerty", "qwerty", "jis"]; pal: f.pal; modele: ["AZERTY", "QWERTY", "JIS"]; choix: cles.indexOf(f.disposition); onChoisi: i => f.disposition = cles[i]
                        anchors { right: kb.right; bottom: parent.bottom; bottomMargin: 14 } }
                }
            }
            Defilement { pal: f.pal; anchors { left: parent.left; right: parent.right; top: planche.bottom; topMargin: 6; bottom: parent.bottom }
                Repeater { model: f.ordreGroupes
                    Column { id: bloc; required property string modelData; width: parent.width; spacing: 10
                        Intertitre { pal: f.pal; text: f.nomGroupe(bloc.modelData) }
                        Groupe { pal: f.pal; width: parent.width
                            Repeater { model: Racc.RACCOURCIS.filter(x => x.groupe === bloc.modelData); delegate: LigneRaccourci { required property var modelData; app: f; d: modelData } } }
                    }
                }
            }
        }

        // ---------------------------------------------------------------- Résultats de la recherche
        Page { ici: f.cherche
            Groupe { pal: f.pal; width: parent.width; visible: f.resRacc.length + f.resFiches.length + f.resGestes.length === 0
                Ligne { pal: f.pal; glyphe: "loupe"; teinte: "gris"; titre: f.t("Nothing found", "Rien trouvé", "見つかりませんでした"); detail: f.t("Try another word, like wifi, screen or print.", "Essaie un autre mot, comme wifi, écran ou imprimer.", "wifi、画面、印刷など別の言葉を試してください。") } }
            Intertitre { pal: f.pal; visible: f.resFiches.length > 0; text: f.t("How to", "Comment faire", "使い方") }
            Groupe { pal: f.pal; width: parent.width; visible: f.resFiches.length > 0
                Repeater { model: f.resFiches; delegate: FicheCarte { required property var modelData; app: f; fiche: modelData.d } } }
            Intertitre { pal: f.pal; visible: f.resRacc.length > 0; text: f.t("Shortcuts", "Raccourcis", "ショートカット") }
            Groupe { pal: f.pal; width: parent.width; visible: f.resRacc.length > 0
                Repeater { model: f.resRacc; delegate: LigneRaccourci { required property var modelData; app: f; d: modelData.d } } }
            Intertitre { pal: f.pal; visible: f.resGestes.length > 0; text: f.t("Discover", "Découvrir", "はじめに") }
            Groupe { pal: f.pal; width: parent.width; visible: f.resGestes.length > 0
                Repeater { model: f.resGestes; delegate: GesteCarte { required property var modelData; app: f; geste: modelData.d } } }
        }
    }

    // Message quand une commande n'existe pas : il passe par-dessus, sans rien déplacer
    Rectangle {
        id: mot
        property string garde: ""             // le texte reste pendant que le message s'efface
        Connections { target: f; function onMessageChanged() { if (f.message !== "") mot.garde = f.message; } }
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 28; rightMargin: 28; bottomMargin: 20 }
        height: ml.implicitHeight; radius: 18; color: f.pal.texte.hslLightness > .5 ? Qt.tint(f.pal.fond, Qt.alpha(f.pal.texte, .12)) : "white"; border { width: 1; color: Qt.alpha(f.pal.texte, .14) }
        opacity: f.message !== "" ? 1 : 0; visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Systeme.entree; easing.type: Easing.OutCubic } }
        Accessible.role: Accessible.AlertMessage; Accessible.name: ml.titre + ". " + ml.detail
        Rectangle { z: -1; anchors { fill: parent; margins: -5 } radius: 23; color: "black"; opacity: .14 }
        Ligne { id: ml; pal: f.pal; glyphe: "alerte"; teinte: "orange"
            titre: mot.garde === "absent-magasin" ? f.t("Not installed yet", "Pas encore installée", "まだインストールされていません") : f.t("This can’t be opened", "Impossible d’ouvrir ça", "開けませんでした")
            detail: mot.garde === "absent-magasin" ? f.t("Look for this app in the Software store.", "Cherche cette appli dans le Magasin.", "このアプリをストアで探してください。") : f.t("It is missing from this system. Nothing was changed.", "Ça n’existe pas sur ce système. Rien n’a été modifié.", "このシステムにはありません。何も変更されていません。") }
    }
}

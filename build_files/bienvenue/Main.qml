import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic

ApplicationWindow {
    id: f
    readonly property var moi: f
    visible: true
    // Entre la barre du haut et le Dock, même sur un petit écran ou agrandi à 150 %
    width: 920; height: Math.max(minimumHeight, Math.min(628, (Screen.height || 1080) - 164)); minimumWidth: 900; minimumHeight: 540
    title: "TippOS"
    SystemPalette { id: systeme }
    readonly property bool sombre: systeme.window.hslLightness < .5
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window, k: Systeme.mouvement() })      // k : vitesse des animations, 0 = aucune
    color: "transparent"; background: Rectangle { color: Qt.alpha(systeme.window, .80) }      // jamais dans color : Qt y oublie de doser la teinte, et la page devenait plus claire que la barre de titre
    font { family: Qt.application.font.family; weight: Font.Medium; pixelSize: 15 }
    Component.onCompleted: { Systeme.verre(f); if (demo) montrer(demo); else Systeme.executer("etat", ["tippos-clavier", "etat"]); entrer(); }

    readonly property int l: Qt.locale().name.startsWith("fr") ? 1 : Qt.locale().name.startsWith("ja") ? 2 : 0
    function t(en, fr, ja) { return l === 1 ? fr : l === 2 ? ja : en; }
    function arg(n) { const i = Qt.application.arguments.indexOf(n); return i > 0 ? Qt.application.arguments[i + 1] : ""; }

    // --demo <cas> : fausses données pour regarder les pages (cas de Connexion.qml, ou applis, jis, barre)
    readonly property string demo: arg("--demo")
    function montrer(cas) {
        disposition = ["us", "fr", "jp"][l]; variante = l === 1 ? "oss" : ""; langues = ["ja"];
        if (cas === "applis") applis = ["com.google.Chrome", "com.discordapp.Discord", "com.heroicgameslauncher.hgl"];
        if (cas === "jis") { toucheVue = "jis"; disposition = "jp"; variante = ""; }
        if (cas === "barre") barre = "windows";
    }
    readonly property bool seule: Qt.application.arguments.includes("--connexion")
    property bool clavierFait: false            // déjà choisi dans l’installateur
    property int page: seule ? 3 : parseInt(arg("--page") || "0")
    property int sens: 1                        // vers où glissent les pages
    property string disposition: "us"
    property string variante: ""
    property var langues: []
    property string toucheVue: ""        // "", "jis", "autre"
    property bool clavierChange: false
    property string theme: sombre ? "sombre" : "clair"
    property string barre: "dock"
    property var applis: []

    Connections {
        target: Systeme
        function onFini(id, code, sortie) {
            if (id !== "etat" || code !== 0) return;
            const e = JSON.parse(sortie); const c = e.choix ?? e.devine;
            f.disposition = c.disposition; f.variante = c.variante ?? ""; f.langues = c.langues ?? []; f.clavierFait = e.devine.installateur ?? false;
        }
    }
    function appliquerClavier() {
        clavierChange = true;
        Systeme.executer("clavier", ["tippos-clavier", "appliquer", "--disposition", disposition, "--variante", variante, "--langues", langues.join(",")]);
    }
    function entrer() { const p = [accueil, clavier][page]; if (p) p.entrer(); else suite.forceActiveFocus(); }
    function aller(n) { sens = n > page ? 1 : -1; page = n; entrer(); }
    function suivant() { if (seule || page >= 5) Qt.quit(); else aller(page + (page === 0 && clavierFait ? 2 : 1)); }
    function precedent() { aller(page - (page === 2 && clavierFait ? 2 : 1)); }

    readonly property var dispositions: [
        { c: "jp", v: "", n: "日本語 JIS", s: t("Japanese", "Japonais", "日本語配列") }, { c: "us", v: "", n: "QWERTY US", s: t("American", "Américain", "英語配列") },
        { c: "us", v: "altgr-intl", n: "QWERTY US é", s: t("Accents with AltGr", "Accents avec AltGr", "アクセント付き") }, { c: "fr", v: "oss", n: "AZERTY", s: t("French", "Français", "フランス語") },
        { c: "gb", v: "", n: "QWERTY UK", s: t("British", "Britannique", "イギリス") }, { c: "de", v: "", n: "QWERTZ", s: t("German", "Allemand", "ドイツ語") },
        { c: "es", v: "", n: "QWERTY ES", s: t("Spanish", "Espagnol", "スペイン語") }, { c: "kr", v: "", n: "한국어", s: t("Korean", "Coréen", "韓国語") } ]

    readonly property var catalogue: [
        { id: "com.google.Chrome", n: "Google Chrome", d: t("Web browser", "Navigateur", "ブラウザー") }, { id: "com.discordapp.Discord", n: "Discord", d: t("Voice and chat", "Vocal et messages", "通話とチャット") },
        { id: "com.spotify.Client", n: "Spotify", d: t("Music", "Musique", "音楽") }, { id: "org.videolan.VLC", n: "VLC", d: t("Plays every video", "Lit toutes les vidéos", "動画プレーヤー") },
        { id: "com.heroicgameslauncher.hgl", n: "Heroic", d: t("Epic, GOG and Amazon games", "Jeux Epic, GOG et Amazon", "Epic・GOG・Amazon のゲーム") }, { id: "dev.goats.xivlauncher", i: "", s: "dessins/cristal.svg", n: "XIVLauncher", d: "Final Fantasy XIV" },
        { id: "com.obsproject.Studio", n: "OBS Studio", d: t("Record and stream", "Capture et streaming", "録画と配信") }, { id: "org.onlyoffice.desktopeditors", n: "OnlyOffice", d: t("Word, Excel, PowerPoint", "Word, Excel, PowerPoint", "Word・Excel・PowerPoint") },
        { id: "org.gimp.GIMP", n: "GIMP", d: t("Photo editing", "Retouche photo", "画像編集") }, { id: "org.kde.krita", n: "Krita", d: t("Drawing", "Dessin", "イラスト") },
        { id: "org.kde.kdenlive", n: "Kdenlive", d: t("Video editing", "Montage vidéo", "動画編集") }, { id: "org.blender.Blender", n: "Blender", d: "3D" },
        { id: "com.visualstudio.code", n: "VS Code", d: t("Code editor", "Éditeur de code", "コードエディター") }, { id: "org.telegram.desktop", n: "Telegram", d: t("Messages", "Messagerie", "メッセージ") },
        { id: "io.github.pwr_solaar.solaar", n: "Solaar", d: t("Logitech devices", "Périphériques Logitech", "Logicool 機器") }, { id: "org.openrgb.OpenRGB", n: "OpenRGB", d: t("RGB lighting", "Éclairage RGB", "RGB ライティング") } ]

    readonly property bool serre: height < 600
    readonly property int hauteurPage: Math.min(height, 628)
    Item {
        width: 824; height: f.hauteurPage
        x: Math.round((f.width - width) / 2); y: Math.round((f.height - height) / 2)
        Accueil { id: accueil; f: f.moi; n: 0; onCommencer: f.suivant() }
        Clavier { id: clavier; f: f.moi; n: 1 }
        Apparence { f: f.moi; n: 2 }
        Connexion { f: f.moi; n: 3 }
        Applications { f: f.moi; n: 4 }
        Fin { f: f.moi; n: 5 }
    }
    Item {
        width: 824; height: 40; x: Math.round((f.width - width) / 2); y: f.height - 40 - (f.serre ? 18 : 28)
        Bouton { pal: f.pal; text: f.t("Back", "Retour", "戻る"); enabled: f.page > 0 && !f.seule; visible: opacity > 0; opacity: enabled ? 1 : 0; onClicked: f.precedent(); Behavior on opacity { NumberAnimation { duration: f.pal.k * 200 } } }
        Row { visible: !f.seule; anchors.centerIn: parent; spacing: 8
            Accessible.role: Accessible.StaticText; Accessible.name: f.t("Step", "Étape", "ステップ") + " " + (f.page + 1) + " / 6"
            Repeater { model: 6; Rectangle { required property int index; visible: index !== 1 || !f.clavierFait; width: index === f.page ? 20 : 6; height: 6; radius: 3; color: f.pal.texte; opacity: index === f.page ? .9 : .24
                Behavior on width { NumberAnimation { duration: f.pal.k * 200; easing.type: Easing.OutCubic } }
                Behavior on opacity { OpacityAnimator { duration: f.pal.k * 200 } } } } }
        Bouton { id: suite; anchors.right: parent.right; pal: f.pal; principal: true; enabled: f.page > 0; visible: opacity > 0; opacity: f.page > 0 ? 1 : 0; Behavior on opacity { NumberAnimation { duration: f.pal.k * 200 } }
            text: f.page === 4 && f.applis.length > 0 ? f.t("Install", "Installer", "インストール") + " (" + f.applis.length + ")" : f.page === 5 || f.seule ? f.t("Done", "Terminer", "完了") : f.t("Continue", "Continuer", "続ける")
            onClicked: { if (f.page === 4 && f.applis.length > 0) { Systeme.detacher(["/usr/libexec/tippos/installer-applis"].concat(f.applis)); f.applis = []; } f.suivant(); } }
    }
}

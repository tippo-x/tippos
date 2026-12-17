import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

ApplicationWindow {
    id: f
    visible: true
    width: 860; height: 640; minimumWidth: 760; minimumHeight: 580
    title: "TippOS"
    readonly property bool sombre: systeme.window.hslLightness < .5
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window })
    color: Qt.alpha(systeme.window, .72)
    font.family: Qt.application.font.family; font.weight: Font.Medium; font.pixelSize: 14
    Component.onCompleted: { Systeme.verre(f); Systeme.executer("etat", ["tippos-clavier", "etat"]); }

    readonly property int l: Qt.locale().name.startsWith("fr") ? 1 : Qt.locale().name.startsWith("ja") ? 2 : 0
    function t(en, fr, ja) { return l === 1 ? fr : l === 2 ? ja : en; }

    readonly property var racineFenetre: f
    readonly property bool seule: Qt.application.arguments.includes("--connexion")
    property bool clavierFait: false            // déjà choisi dans l'installateur
    property int page: { if (seule) return 3; const i = Qt.application.arguments.indexOf("--page"); return i > 0 ? parseInt(Qt.application.arguments[i + 1]) : 0; }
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
    function suivant() { if (seule || page >= 5) Qt.quit(); else page += page === 0 && clavierFait ? 2 : 1; }
    function precedent() { page -= page === 2 && clavierFait ? 2 : 1; }

    readonly property var dispositions: [
        { c: "jp", v: "", n: "日本語 JIS", s: t("Japanese", "Japonais", "日本語配列") }, { c: "us", v: "", n: "QWERTY US", s: t("American", "Américain", "英語配列") },
        { c: "us", v: "altgr-intl", n: "QWERTY US é", s: t("accents with AltGr", "accents avec AltGr", "アクセント付き") }, { c: "fr", v: "oss", n: "AZERTY", s: t("French", "Français", "フランス語") },
        { c: "gb", v: "", n: "QWERTY UK", s: t("British", "Britannique", "イギリス") }, { c: "de", v: "", n: "QWERTZ", s: t("German", "Allemand", "ドイツ語") },
        { c: "es", v: "", n: "QWERTY ES", s: t("Spanish", "Espagnol", "スペイン語") }, { c: "kr", v: "", n: "한국어", s: t("Korean", "Coréen", "韓国語") } ]

    readonly property var catalogue: [
        { id: "com.google.Chrome", n: "Google Chrome", d: t("Web browser", "Navigateur", "ブラウザー") }, { id: "com.discordapp.Discord", n: "Discord", d: t("Voice and chat", "Vocal et messages", "通話とチャット") },
        { id: "com.spotify.Client", n: "Spotify", d: t("Music", "Musique", "音楽") }, { id: "org.videolan.VLC", n: "VLC", d: t("Plays every video", "Lit toutes les vidéos", "動画プレーヤー") },
        { id: "com.heroicgameslauncher.hgl", n: "Heroic", d: t("Epic, GOG and Amazon games", "Jeux Epic, GOG et Amazon", "Epic・GOG・Amazon のゲーム") }, { id: "dev.goats.xivlauncher", n: "XIVLauncher", d: "Final Fantasy XIV" },
        { id: "com.obsproject.Studio", n: "OBS Studio", d: t("Record and stream", "Capture et streaming", "録画と配信") }, { id: "org.onlyoffice.desktopeditors", n: "OnlyOffice", d: t("Word, Excel, PowerPoint files", "Fichiers Word, Excel, PowerPoint", "Word・Excel・PowerPoint") },
        { id: "org.gimp.GIMP", n: "GIMP", d: t("Photo editing", "Retouche photo", "画像編集") }, { id: "org.kde.krita", n: "Krita", d: t("Drawing", "Dessin", "イラスト") },
        { id: "org.kde.kdenlive", n: "Kdenlive", d: t("Video editing", "Montage vidéo", "動画編集") }, { id: "org.blender.Blender", n: "Blender", d: "3D" },
        { id: "com.visualstudio.code", n: "VS Code", d: t("Code editor", "Éditeur de code", "コードエディター") }, { id: "org.telegram.desktop", n: "Telegram", d: t("Messages", "Messagerie", "メッセージ") },
        { id: "io.github.pwr_solaar.solaar", n: "Solaar", d: t("Logitech devices", "Périphériques Logitech", "Logicool 機器") }, { id: "org.openrgb.OpenRGB", n: "OpenRGB", d: t("RGB lighting", "Éclairage RGB", "RGB ライティング") } ]

    component Titre: Text { color: f.pal.texte; font.pixelSize: 30; font.weight: Font.Bold; Layout.fillWidth: true; wrapMode: Text.Wrap }
    component Texte: Text { color: Qt.alpha(f.pal.texte, .72); font.pixelSize: 15; Layout.fillWidth: true; wrapMode: Text.Wrap; lineHeight: 1.25 }

    Item {
        id: scene
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: pied.top; margins: 40; bottomMargin: 12 }
        clip: true
        Row {
            x: -f.page * scene.width
            Behavior on x { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
            height: scene.height

            // ---------- Accueil
            Item { width: scene.width; height: scene.height; enabled: f.page === 0
                ColumnLayout { anchors.centerIn: parent; width: Math.min(parent.width, 520); spacing: 18
                    Image { Layout.alignment: Qt.AlignHCenter; source: "file:///usr/share/icons/hicolor/scalable/apps/tippos.svg"; sourceSize: Qt.size(224, 224); Layout.preferredWidth: 112; Layout.preferredHeight: 112 }
                    Titre { text: f.t("Welcome to TippOS", "Bienvenue dans TippOS", "TippOS へようこそ"); horizontalAlignment: Text.AlignHCenter; font.pixelSize: 36 }
                    Texte { horizontalAlignment: Text.AlignHCenter; text: f.t("Your hardware is already set up. Three quick choices and you're ready.", "Ton matériel est déjà configuré. Trois choix rapides, et c'est prêt.", "ハードウェアの設定は完了しています。あと3つ選ぶだけで準備完了です。") }
                }
            }
            // ---------- Clavier
            FocusScope { id: pageClavier; width: scene.width; height: scene.height; enabled: f.page === 1
                Item { id: capteur; focus: true; anchors.fill: parent
                    // Touche à droite d'Espace : 変換 (code 100) sur un clavier japonais, Alt droite ou autre ailleurs.
                    Keys.onPressed: ev => {
                        const k = ev.nativeScanCode;
                        if (k === 100 || k === 101 || k === 102) { f.toucheVue = "jis"; f.disposition = "jp"; f.variante = ""; if (!f.langues.includes("ja")) f.langues = f.langues.concat(["ja"]); f.appliquerClavier(); ev.accepted = true; }
                        else if (k === 108 || k === 134 || k === 135 || k === 105) { f.toucheVue = "autre"; if (f.disposition === "jp") { f.disposition = "us"; f.variante = ""; f.appliquerClavier(); } ev.accepted = true; }
                    }
                }
                Connections { target: f; function onPageChanged() { if (f.page === 1) capteur.forceActiveFocus(); } }
                ColumnLayout { anchors.fill: parent; spacing: 14
                    Titre { text: f.t("Your keyboard", "Ton clavier", "キーボード") }
                    Carte { pal: f.pal; Layout.fillWidth: true; implicitHeight: 92
                        border.color: f.toucheVue ? "#3ddc97" : Qt.alpha(f.pal.texte, .10)
                        RowLayout { anchors { fill: parent; margins: 18 } spacing: 18
                            Row { spacing: 5
                                Rectangle { width: 104; height: 40; radius: 9; color: Qt.alpha(f.pal.texte, .10); border { width: 1; color: Qt.alpha(f.pal.texte, .2) } }
                                Rectangle { width: 46; height: 40; radius: 9; color: f.toucheVue ? "#3ddc97" : f.pal.accent
                                    Text { anchors.centerIn: parent; text: f.toucheVue === "jis" ? "変換" : f.toucheVue ? "✓" : "?"; color: f.toucheVue ? "#08301e" : "white"; font.weight: Font.Bold }
                                    SequentialAnimation on scale { running: !f.toucheVue && f.page === 1; loops: Animation.Infinite; NumberAnimation { to: 1.1; duration: 600; easing.type: Easing.InOutQuad } NumberAnimation { to: 1; duration: 600; easing.type: Easing.InOutQuad } }
                                }
                            }
                            Texte { font.pixelSize: 15; color: f.pal.texte; text: f.toucheVue === "jis" ? f.t("Japanese keyboard detected and set up.", "Clavier japonais reconnu et configuré.", "日本語キーボードを検出し、設定しました。")
                                : f.toucheVue ? f.t("Not a Japanese keyboard. Check the layout below.", "Ce n'est pas un clavier japonais. Vérifie la disposition ci-dessous.", "日本語キーボードではありません。下の配列を確認してください。")
                                : f.t("Press the key just to the right of the space bar.", "Appuie sur la touche juste à droite de la barre Espace.", "スペースキーのすぐ右にあるキーを押してください。") }
                        }
                    }
                    Flow { Layout.fillWidth: true; spacing: 8
                        Repeater { model: f.dispositions
                            Puce { required property var modelData; pal: f.pal; focusPolicy: Qt.TabFocus; text: modelData.n; sous: modelData.s; choisie: f.disposition === modelData.c && f.variante === modelData.v; onClicked: { f.disposition = modelData.c; f.variante = modelData.v; f.appliquerClavier(); capteur.forceActiveFocus(); } } } }
                    RowLayout { Layout.fillWidth: true; Layout.topMargin: 4; spacing: 8
                        Texte { Layout.fillWidth: false; color: f.pal.texte; text: f.t("I also type in", "J'écris aussi en", "次の言語も入力する") }
                        Repeater { model: [{ c: "ja", n: "日本語" }, { c: "ko", n: "한국어" }]
                            Puce { required property var modelData; pal: f.pal; implicitHeight: 38; focusPolicy: Qt.TabFocus; text: modelData.n; choisie: f.langues.includes(modelData.c); onClicked: { f.langues = choisie ? f.langues.filter(x => x !== modelData.c) : f.langues.concat([modelData.c]); f.appliquerClavier(); capteur.forceActiveFocus(); } } }
                        Item { Layout.fillWidth: true }
                    }
                    TextField { id: essai; Layout.fillWidth: true; implicitHeight: 44; leftPadding: 16; color: f.pal.texte; placeholderText: f.t("Try typing here", "Essaie de taper ici", "ここで入力を試す"); placeholderTextColor: Qt.alpha(f.pal.texte, .45)
                        background: Rectangle { radius: 14; color: Qt.alpha(f.pal.texte, .07); border { width: essai.activeFocus ? 2 : 1; color: essai.activeFocus ? f.pal.accent : Qt.alpha(f.pal.texte, .12) } } }
                    Texte { visible: f.langues.length > 0; font.pixelSize: 13; textFormat: Text.StyledText
                        text: f.disposition === "jp" ? f.t("<b>変換</b> → Japanese &nbsp;·&nbsp; <b>無変換</b> → Latin letters &nbsp;·&nbsp; <b>半角/全角</b> or <b>Win+Space</b> → switch", "<b>変換</b> → japonais &nbsp;·&nbsp; <b>無変換</b> → lettres latines &nbsp;·&nbsp; <b>半角/全角</b> ou <b>Win+Espace</b> → basculer", "<b>変換</b> → 日本語 &nbsp;·&nbsp; <b>無変換</b> → 英数 &nbsp;·&nbsp; <b>半角/全角</b> または <b>Win+Space</b> → 切り替え")
                            : f.t("<b>Win+Space</b> or <b>Alt+`</b> → switch language", "<b>Win+Espace</b> ou <b>Alt+`</b> → changer de langue", "<b>Win+Space</b> または <b>Alt+`</b> → 言語の切り替え") }
                    Item { Layout.fillHeight: true }
                }
            }
            // ---------- Apparence
            Item { width: scene.width; height: scene.height; enabled: f.page === 2
                ColumnLayout { anchors.fill: parent; spacing: 18
                    Titre { text: f.t("Appearance", "Apparence", "外観") }
                    Texte { text: f.t("You can change it any time in Settings.", "Modifiable à tout moment dans les Réglages.", "設定からいつでも変更できます。") }
                    RowLayout { Layout.fillWidth: true; spacing: 16
                        Repeater { model: [{ c: "clair", n: f.t("Light", "Clair", "ライト") }, { c: "sombre", n: f.t("Dark", "Sombre", "ダーク") }, { c: "auto", n: f.t("Automatic", "Automatique", "自動") }]
                            AbstractButton { id: choix; required property var modelData; Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.minimumWidth: 0; implicitHeight: 196
                                onClicked: { f.theme = modelData.c; Systeme.executer("theme", ["/usr/libexec/tippos/apparence", modelData.c]); }
                                background: Carte { pal: f.pal; border { width: f.theme === choix.modelData.c ? 3 : 1; color: f.theme === choix.modelData.c ? f.pal.accent : Qt.alpha(f.pal.texte, .12) } }
                                contentItem: ColumnLayout { spacing: 12
                                    Item { Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: 12; Layout.bottomMargin: 0; clip: true
                                        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 520; source: "file:///usr/share/wallpapers/TippOS/contents/images" + (choix.modelData.c === "clair" ? "" : "_dark") + "/3840x2160.jpg" }
                                        Item { visible: choix.modelData.c === "auto"; width: parent.width / 2; height: parent.height; clip: true; Image { width: parent.width * 2; height: parent.height; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 520; source: "file:///usr/share/wallpapers/TippOS/contents/images/3840x2160.jpg" } }
                                        Rectangle { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 } width: parent.width * .55; height: 18; radius: 9; color: choix.modelData.c === "clair" ? "#b8ffffff" : "#b0181a22"; border { width: 1; color: "#66ffffff" } Row { anchors.centerIn: parent; spacing: 5; Repeater { model: ["#4f7cff", "#b14bff", "#ff7a6b", "#3ddc97"]; Rectangle { required property string modelData; width: 10; height: 10; radius: 3; color: modelData } } } }
                                    }
                                    Text { Layout.alignment: Qt.AlignHCenter; Layout.bottomMargin: 14; text: choix.modelData.n; color: f.pal.texte; font.weight: Font.DemiBold; font.pixelSize: 15 }
                                }
                            } } }
                    RowLayout { Layout.fillWidth: true; spacing: 16
                        Repeater { model: [{ c: "dock", n: f.t("Dock", "Dock", "ドック"), d: f.t("Floating glass, slim bar on top", "Verre flottant, barre fine en haut", "浮かぶガラスと上部の細いバー") }, { c: "windows", n: f.t("Taskbar", "Barre des tâches", "タスクバー"), d: f.t("One bar at the bottom, like Windows", "Une seule barre en bas, comme Windows", "Windows のように下に1本") }]
                            AbstractButton { id: cb; required property var modelData; Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.minimumWidth: 0; implicitHeight: 92
                                onClicked: { f.barre = modelData.c; Systeme.executer("barre", ["/usr/libexec/tippos/barre", modelData.c]); }
                                background: Carte { pal: f.pal; border { width: f.barre === cb.modelData.c ? 3 : 1; color: f.barre === cb.modelData.c ? f.pal.accent : Qt.alpha(f.pal.texte, .12) } }
                                contentItem: RowLayout { spacing: 14
                                    Rectangle { Layout.leftMargin: 16; implicitWidth: 92; implicitHeight: 58; radius: 8; color: Qt.alpha(f.pal.accent, .30); border { width: 1; color: Qt.alpha(f.pal.texte, .2) } clip: true
                                        Rectangle { visible: cb.modelData.c === "dock"; width: parent.width; height: 6; color: Qt.alpha(f.pal.texte, .45) }
                                        Rectangle { anchors { bottom: parent.bottom; bottomMargin: cb.modelData.c === "dock" ? 5 : 0; horizontalCenter: parent.horizontalCenter } width: cb.modelData.c === "dock" ? 48 : parent.width; height: 11; radius: cb.modelData.c === "dock" ? 5 : 0; color: Qt.alpha(f.pal.texte, .55)
                                            Row { anchors.centerIn: parent; spacing: 3; Repeater { model: 4; Rectangle { width: 6; height: 6; radius: 2; color: f.pal.accent } } } } }
                                    Column { Layout.fillWidth: true
                                        Text { text: cb.modelData.n; color: f.pal.texte; font.weight: Font.DemiBold; font.pixelSize: 15 }
                                        Text { width: parent.width; text: cb.modelData.d; color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12; wrapMode: Text.Wrap } } } } } }
                    Item { Layout.fillHeight: true }
                }
            }
            // ---------- Connexion
            Item { width: scene.width; height: scene.height; enabled: f.page === 3; Connexion { anchors.fill: parent; f: racineFenetre } }
            // ---------- Applications
            Item { width: scene.width; height: scene.height; enabled: f.page === 4
                ColumnLayout { anchors.fill: parent; spacing: 12
                    Titre { text: f.t("Add your apps", "Ajoute tes applis", "アプリを追加") }
                    Texte { text: f.t("Nothing is preselected. They install in the background.", "Rien n'est coché d'avance. Elles s'installent en arrière-plan.", "何も選択されていません。バックグラウンドでインストールされます。") }
                    GridView { id: grille; Layout.fillWidth: true; Layout.fillHeight: true; clip: true; cellWidth: Math.floor(width / 3); cellHeight: 66; model: f.catalogue; boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                        delegate: AbstractButton { id: a; required property var modelData; width: grille.cellWidth - 10; height: 56
                            readonly property bool coche: f.applis.includes(modelData.id)
                            onClicked: f.applis = coche ? f.applis.filter(x => x !== modelData.id) : f.applis.concat([modelData.id])
                            background: Rectangle { radius: 15; color: a.coche ? Qt.alpha(f.pal.accent, .26) : Qt.alpha(f.pal.texte, a.hovered ? .12 : .06); border { width: a.coche ? 2 : 1; color: a.coche ? f.pal.accent : Qt.alpha(f.pal.texte, .10) } }
                            contentItem: RowLayout { spacing: 10
                                Column { Layout.fillWidth: true; Layout.leftMargin: 14
                                    Text { width: parent.width; text: a.modelData.n; color: f.pal.texte; font.weight: Font.DemiBold; elide: Text.ElideRight }
                                    Text { width: parent.width; text: a.modelData.d; color: Qt.alpha(f.pal.texte, .6); font.pixelSize: 12; elide: Text.ElideRight } }
                                Rectangle { Layout.rightMargin: 14; implicitWidth: 22; implicitHeight: 22; radius: 11; color: a.coche ? f.pal.accent : "transparent"; border { width: 1.5; color: a.coche ? f.pal.accent : Qt.alpha(f.pal.texte, .35) } Text { anchors.centerIn: parent; visible: a.coche; text: "✓"; color: "white"; font.weight: Font.Bold; font.pixelSize: 13 } } } } } }
            }
            // ---------- Fin
            Item { width: scene.width; height: scene.height; enabled: f.page === 5
                ColumnLayout { anchors.fill: parent; spacing: 16
                    Titre { text: f.t("You're all set", "C'est prêt", "準備完了") }
                    Texte { text: f.t("The shortcuts you already know:", "Les raccourcis que tu connais déjà :", "おなじみのショートカット：") }
                    GridLayout { Layout.fillWidth: true; columns: 2; columnSpacing: 12; rowSpacing: 8
                        Repeater { model: [ ["Win", f.t("Start menu", "Menu Démarrer", "スタートメニュー")], ["Win + E", f.t("Files", "Fichiers", "エクスプローラー")], ["Win + V", f.t("Clipboard history", "Historique du presse-papiers", "クリップボードの履歴")], ["Win + Shift + S", f.t("Screenshot", "Capture d'écran", "スクリーンショット")],
                                            ["Win + Tab", f.t("All windows", "Toutes les fenêtres", "タスクビュー")], ["Ctrl + Shift + Esc", f.t("Task Manager", "Gestionnaire des tâches", "タスクマネージャー")], ["Win + ← → ↑", f.t("Snap windows", "Ancrer les fenêtres", "ウィンドウのスナップ")], ["Win + .", "Emoji"], ["Win + I", f.t("Settings", "Réglages", "設定")], ["Win + L", f.t("Lock", "Verrouiller", "ロック")] ]
                            Carte { required property var modelData; pal: f.pal; radius: 14; Layout.fillWidth: true; implicitHeight: 48
                                RowLayout { anchors { fill: parent; leftMargin: 10; rightMargin: 14 } spacing: 12
                                    Rectangle { implicitWidth: touche.implicitWidth + 20; implicitHeight: 28; radius: 8; color: Qt.alpha(f.pal.texte, .12); border { width: 1; color: Qt.alpha(f.pal.texte, .18) } Text { id: touche; anchors.centerIn: parent; text: modelData[0]; color: f.pal.texte; font.weight: Font.DemiBold; font.pixelSize: 13 } }
                                    Text { Layout.fillWidth: true; text: modelData[1]; color: f.pal.texte; elide: Text.ElideRight } } } } }
                    Texte { text: f.t("Windows programs (.exe) open with a double-click. Updates install on their own.", "Les programmes Windows (.exe) s'ouvrent d'un double-clic. Les mises à jour se font toutes seules.", "Windows のプログラム（.exe）はダブルクリックで開きます。更新は自動で行われます。") }
                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
    RowLayout {
        id: pied
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 40; bottomMargin: 30 }
        spacing: 10
        Row { visible: !f.seule; spacing: 7; Repeater { model: 6; Rectangle { required property int index; width: index === f.page ? 22 : 7; height: 7; radius: 4; color: index === f.page ? f.pal.accent : Qt.alpha(f.pal.texte, .25); Behavior on width { NumberAnimation { duration: 180 } } } } }
        Item { Layout.fillWidth: true }
        Bouton { pal: f.pal; visible: f.page > 0 && !f.seule; text: f.t("Back", "Retour", "戻る"); onClicked: f.precedent() }
        Bouton { pal: f.pal; principal: true
            text: f.page === 0 ? f.t("Get started", "Commencer", "はじめる") : f.page === 4 && f.applis.length > 0 ? f.t("Install", "Installer", "インストール") + " (" + f.applis.length + ")" : f.page === 5 || f.seule ? f.t("Done", "Terminer", "完了") : f.t("Continue", "Continuer", "続ける")
            onClicked: { if (f.page === 4 && f.applis.length > 0) { Systeme.detacher(["/usr/libexec/tippos/installer-applis"].concat(f.applis)); f.applis = []; } f.suivant(); } }
    }
}

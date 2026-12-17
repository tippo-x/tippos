import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtQuick.Controls.impl

ApplicationWindow {
    id: f
    visible: true
    width: 720; height: 840; minimumWidth: 560; minimumHeight: 560
    title: t("Workshop", "Atelier", "ワークショップ")
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window, ok: systeme.window.hslLightness < .5 ? "#3ddc97" : "#0b7a4b", alerte: systeme.window.hslLightness < .5 ? "#ff7b7b" : "#c22f2f" })
    color: Qt.alpha(systeme.window, .72)
    font.family: Qt.application.font.family; font.weight: Font.Medium; font.pixelSize: 14

    readonly property int l: Qt.locale().name.startsWith("fr") ? 1 : Qt.locale().name.startsWith("ja") ? 2 : 0
    function t(en, fr, ja) { return l === 1 ? fr : l === 2 ? ja : en; }
    function arg(n) { const i = Qt.application.arguments.indexOf(n); return i > 0 ? Qt.application.arguments[i + 1] : ""; }
    readonly property string demo: arg("--demo")
    readonly property string outil: "/usr/libexec/tippos/atelier"

    property var outils: ({ vscode: false, zed: false, gittyup: false })
    property var espaces: []
    property bool claude: false
    property var ollama: ({ installe: false, actif: false, modeles: [] })
    property var machine: ({ ram_mo: 0, gpu: null, modeles: [] })
    property bool prets: true                    // distrobox et podman présents
    property string en_cours: ""                 // clé de l'opération en cours
    property real pct: -1
    property int mo: 0
    property string phase: ""
    property var messages: ({})                  // clé -> "reseau" | "erreur" | "absent"
    property string confirmer: ""                // espace dont on demande la suppression

    function dire(k, m) { const x = Object.assign({}, messages); x[k] = m; messages = x; }
    function lire() { if (demo) return; Systeme.executer("etat", [outil, "etat"]); }
    function op(cle, args) { dire(cle, ""); confirmer = ""; en_cours = cle; pct = -1; mo = 0; phase = "prepare"; Systeme.executer("op", [outil].concat(args)); suivi.start(); }
    function lancer(args) { Systeme.executer("court", [outil].concat(args)); }
    function web(u) { Qt.openUrlExternally(u); }
    function go(m) { const g = m / 1000; return (g >= 10 ? Math.round(g) : Math.round(g * 10) / 10).toString().replace(".", l === 1 ? "," : "."); }
    function nomEspace(e) { const n = { python: "Python", web: t("Web (Node.js)", "Web (Node.js)", "Web (Node.js)"), c: t("C and C++", "C et C++", "C / C++"), rust: "Rust" }; return n[e.genre] ?? e.nom; }
    function espace(g) { for (const e of espaces) if (e.genre === g) return e; return null; }

    Component.onCompleted: {
        Systeme.verre(f);
        if (demo) { cas(demo); if (arg("--capture")) minuteur.start(); } else { lire(); Systeme.executer("machine", [outil, "machine"]); }
    }
    // En démonstration, la fenêtre se place sur la partie que le cas montre
    Timer { running: f.demo !== ""; interval: 500; onTriggered: { const e = ["espaces", "confirmer", "installation", "reseau"].indexOf(f.demo) >= 0 ? etiEspaces : ["ia", "petite", "erreur"].indexOf(f.demo) >= 0 ? etiIA : null;
        if (e) defil.contentItem.contentY = Math.max(0, e.mapToItem(defil.contentItem.contentItem, 0, 0).y - 10); } }
    Timer { id: minuteur; interval: 1200; onTriggered: { Systeme.capturer(f, f.arg("--capture")); Qt.quit(); } }
    Timer { interval: 5000; repeat: true; running: !f.demo; onTriggered: f.lire() }
    Timer { id: suivi; interval: 1000; repeat: true; onTriggered: Systeme.executer("avancement", [f.outil, "avancement"]) }

    function cas(c) {
        outils = { vscode: true, zed: false, gittyup: false }; claude = false; en_cours = ""; messages = {}; confirmer = ""; prets = true;
        ollama = { installe: false, actif: false, modeles: [] };
        espaces = [{ nom: "code-python", genre: "python", etat: "arrete", a_nous: true }, { nom: "fedora", genre: "", etat: "arrete", a_nous: false }];
        machine = { ram_mo: 15936, gpu: { type: "nvidia", nom: "NVIDIA GeForce RTX 3060", vram_mo: 12288 }, modeles: [
            { nom: "qwen2.5-coder:7b", usage: "code", telecharger_mo: 4700, memoire_mo: 6500, rapide: true },
            { nom: "qwen2.5-coder:14b", usage: "code", telecharger_mo: 9000, memoire_mo: 12000, rapide: true }] };
        if (c === "normal") { outils = { vscode: true, zed: true, gittyup: false }; claude = true; }
        else if (c === "rien") { outils = { vscode: false, zed: false, gittyup: false }; espaces = []; }
        else if (c === "espaces") { espaces = [{ nom: "code-python", genre: "python", etat: "actif", a_nous: true }, { nom: "code-rust", genre: "rust", etat: "arrete", a_nous: true }, { nom: "code-web", genre: "web", etat: "arrete", a_nous: true }, { nom: "fedora", genre: "", etat: "arrete", a_nous: false }]; }
        else if (c === "confirmer") { confirmer = "code-python"; }
        else if (c === "ia") { claude = true; ollama = { installe: true, actif: true, modeles: [{ nom: "qwen2.5-coder:7b", mo: 4700 }] }; }
        else if (c === "petite") { machine = { ram_mo: 4000, gpu: null, modeles: [] }; ollama = { installe: false, actif: false, modeles: [] }; }
        else if (c === "installation") { en_cours = "espace:rust"; phase = "installe"; mo = 410; }
        else if (c === "reseau") messages = { "outil:zed": "reseau", "espace:web": "reseau", "claude": "reseau" };
        else if (c === "erreur") messages = { "outil:gittyup": "erreur", "ollama": "erreur" };
    }

    Connections {
        target: Systeme
        function onFini(id, code, sortie) {
            if (id === "etat") {
                try { const e = JSON.parse(sortie); f.outils = e.outils; f.espaces = e.espaces; f.claude = e.claude; f.ollama = e.ollama; f.prets = e.distrobox && e.podman; } catch (x) {}
            } else if (id === "machine") {
                try { f.machine = JSON.parse(sortie); } catch (x) {}
            } else if (id === "avancement") {
                try { const a = JSON.parse(sortie); f.pct = a.pct; f.phase = a.phase; f.mo = a.mo; } catch (x) {}
            } else if (id === "op") {
                const k = f.en_cours; suivi.stop(); f.en_cours = "";
                f.dire(k, code === 0 ? "" : code === 5 ? "reseau" : code === 7 || code === -1 ? "absent" : "erreur");
                f.lire();
            }
        }
    }

    component Etiquette: Text { color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12; font.weight: Font.DemiBold; font.capitalization: Font.AllUppercase; font.letterSpacing: .6 }
    component Doux: Text { color: Qt.alpha(f.pal.texte, .72); wrapMode: Text.Wrap; Layout.fillWidth: true }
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

    // Une carte : un nom, ce que c'est, son état réel, et des boutons (ajoutés par celui qui l'utilise)
    component Fiche: Carte {
        id: c
        property string cle
        property string nom
        property string detail
        property string note                      // précision utile (taille, compte, mémoire…)
        property string statut                    // état réel, quand rien ne se passe
        property bool bon: false
        property string attente: ""               // texte pendant le travail, sinon la phrase standard
        default property alias contenu: boutons.data
        readonly property bool actif: f.en_cours === cle
        readonly property string msg: f.messages[cle] ?? ""
        pal: f.pal
        Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
        implicitHeight: col.implicitHeight + 36
        border.color: bon ? f.pal.ok : Qt.alpha(f.pal.texte, .10)
        ColumnLayout { id: col; anchors { fill: parent; margins: 18 } spacing: 8
            Text { text: c.nom; color: f.pal.texte; font.pixelSize: 20; font.weight: Font.Bold; Layout.fillWidth: true; wrapMode: Text.Wrap }
            Doux { text: c.detail; font.pixelSize: 13 }
            Doux { visible: c.note !== ""; text: c.note; font.pixelSize: 12; color: Qt.alpha(f.pal.texte, .58) }
            Text { Layout.fillWidth: true; font.pixelSize: 13; font.weight: Font.DemiBold; wrapMode: Text.Wrap
                color: c.msg !== "" ? f.pal.alerte : c.bon ? f.pal.ok : Qt.alpha(f.pal.texte, .62)
                text: c.actif ? (c.attente !== "" ? c.attente : f.phase === "telecharge" ? f.t("Downloading…", "Téléchargement…", "ダウンロード中…") : f.phase === "installe" ? f.t("Installing…", "Installation…", "インストール中…") : f.t("Getting ready…", "Préparation…", "準備中…")) + (f.pct >= 0 ? " " + f.pct + " %" : f.mo > 4 ? f.t(" %1 MB received", " %1 Mo reçus", " %1 MB 受信済み").arg(f.mo) : "")
                    : c.msg === "reseau" ? f.t("No Internet connection. Check your network and try again.", "Pas d'Internet. Vérifie ta connexion et réessaie.", "インターネットに接続できません。接続を確認してもう一度お試しください。")
                    : c.msg === "absent" ? f.t("This is not available on this computer.", "Ce n'est pas disponible sur cet ordinateur.", "このコンピューターでは利用できません。")
                    : c.msg === "erreur" ? f.t("That didn't work. Try again in a moment.", "Ça n'a pas marché. Réessaie dans un instant.", "うまくいきませんでした。しばらくしてからもう一度お試しください。")
                    : c.statut }
            Barre { visible: c.actif; Layout.fillWidth: true; indeterminate: f.pct < 0; value: Math.max(0, f.pct) / 100 }
            Flow { id: boutons; Layout.fillWidth: true; spacing: 10 }
        }
    }
    component Action: Bouton {
        pal: f.pal
        property bool libre: true
        enabled: f.en_cours === "" && libre
    }

    readonly property string txtInstalle: t("Installed", "Installé", "インストール済み")
    readonly property string txtPas: t("Not installed", "Pas installé", "未インストール")
    readonly property string txtInstaller: t("Install", "Installer", "インストール")
    readonly property string txtOuvrir: t("Open", "Ouvrir", "開く")
    readonly property string txtAttendre: t("Please wait…", "Un instant…", "お待ちください…")

    component Outil: Fiche {
        property string oid
        readonly property bool ici: !!f.outils[oid]
        cle: "outil:" + oid; bon: ici; statut: ici ? f.txtInstalle : f.txtPas
        Action { principal: !ici; text: actif ? f.txtAttendre : ici ? f.txtOuvrir : f.txtInstaller
            onClicked: ici ? f.lancer(["ouvrir", oid]) : f.op(cle, ["installer", oid]) }
    }

    component Espace: Fiche {
        property string genre
        readonly property var e: f.espace(genre)
        cle: "espace:" + genre; bon: e !== null
        statut: e ? f.t("Ready", "Prêt", "準備完了") : f.t("Not created", "Pas créé", "未作成")
        Action { principal: !e; libre: f.prets; text: actif ? f.txtAttendre : e ? f.t("Open a terminal", "Ouvrir un terminal", "ターミナルを開く") : f.t("Create", "Créer", "作成")
            onClicked: e ? f.lancer(["espace", "terminal", e.nom]) : f.op(cle, ["espace", "creer", genre]) }
    }

    ScrollView {
        id: defil
        anchors.fill: parent; contentWidth: availableWidth; clip: true
        ColumnLayout {
            width: f.width - 64; x: 32; spacing: 14
            Item { Layout.preferredHeight: 18 }
            RowLayout { spacing: 14; Layout.fillWidth: true
                IconImage { name: "tippos-atelier"; sourceSize: Qt.size(112, 112); Layout.preferredWidth: 52; Layout.preferredHeight: 52 }
                Text { text: f.title; color: f.pal.texte; font.pixelSize: 28; font.weight: Font.Bold; Layout.fillWidth: true }
            }
            Doux { text: f.t("Start coding, or use AI, in one click. Nothing is installed until you ask, and nothing touches the system itself.", "Mets-toi à coder, ou à utiliser l'IA, en un clic. Rien n'est installé tant que tu ne le demandes pas, et le système lui-même n'est jamais touché.", "ワンクリックでコーディングやAIを始められます。あなたが選ぶまで何もインストールされず、システム自体には一切手を加えません。") }
            Flow { Layout.fillWidth: true
                Bouton { pal: f.pal; principal: true; text: f.t("Open my projects folder", "Ouvrir le dossier de mes projets", "プロジェクトのフォルダーを開く"); onClicked: f.lancer(["projets"]) } }

            Etiquette { text: f.t("Editors and tools", "Éditeurs et outils", "エディターとツール") }
            GridLayout { uniformCellHeights: true; columns: f.width > 640 ? 2 : 1; columnSpacing: 14; rowSpacing: 14; Layout.fillWidth: true
                Outil { nom: "Visual Studio Code"; detail: f.t("The most widely used code editor, with thousands of extensions.", "L'éditeur de code le plus répandu, avec des milliers d'extensions.", "最も広く使われているコードエディター。拡張機能が豊富です。")
                    note: f.t("Under 300 MB. Its built-in terminal is set to TippOS's own, so you can step into your code spaces.", "Moins de 300 Mo. Son terminal intégré est réglé sur celui de TippOS : tu peux entrer dans tes espaces de code.", "300MB未満。内蔵ターミナルは TippOS のものに設定され、コードスペースに入れます。"); oid: "vscode" }
                Outil { nom: "Zed"; detail: f.t("A very fast, light editor with built-in AI help.", "Un éditeur très rapide et léger, avec de l'aide IA intégrée.", "とても速くて軽いエディター。AIアシスト付き。")
                    note: f.t("About 100 MB. It works straight from TippOS, so your code spaces work as they are.", "Environ 100 Mo. Il travaille directement depuis TippOS : tes espaces de code fonctionnent tels quels.", "約100MB。TippOS から直接動くので、コードスペースもそのまま使えます。"); oid: "zed" }
                Outil { nom: "Gittyup"; detail: f.t("Follow the history of your project as a graph and save your changes, with no commands to learn.", "Suis l'historique de ton projet en graphique et enregistre tes changements, sans commande à apprendre.", "プロジェクトの履歴をグラフで追い、変更を保存できます。コマンドは不要です。")
                    note: f.t("A free Git app made with Qt, so it looks at home here. About 40 MB.", "Une appli Git libre faite avec Qt, donc bien intégrée ici. Environ 40 Mo (plus un composant KDE s'il manque).", "Qt 製の無料の Git アプリ。TippOS になじみます。約40MB（KDEコンポーネントが無ければ追加）。"); oid: "gittyup" }
            }

            Etiquette { id: etiEspaces; text: f.t("Code spaces", "Espaces de code", "コードスペース") }
            Doux { text: f.t("A code space is a ready-made box with the tools for one language, kept apart from the system. Create one, open a terminal in it, and start.", "Un espace de code est une boîte prête à l'emploi avec les outils d'un langage, séparée du système. Crée-en un, ouvre un terminal dedans, et c'est parti.", "コードスペースは、ひとつの言語に必要なツールがそろった、システムから切り離された箱です。作って、ターミナルを開けばすぐ始められます。") }
            Doux { visible: !f.prets; color: f.pal.alerte; font.weight: Font.DemiBold; text: f.t("Code spaces are not available on this computer.", "Les espaces de code ne sont pas disponibles sur cet ordinateur.", "このコンピューターではコードスペースを利用できません。") }
            GridLayout { uniformCellHeights: true; columns: f.width > 640 ? 2 : 1; columnSpacing: 14; rowSpacing: 14; Layout.fillWidth: true
                Espace { genre: "python"; nom: "Python"; detail: f.t("Python 3, pip and virtual environments.", "Python 3, pip et les environnements virtuels.", "Python 3、pip、仮想環境。"); note: f.t("About 1 GB the first time.", "Environ 1 Go la première fois.", "初回は約1GB。") }
                Espace { genre: "web"; nom: f.t("Web (Node.js)", "Web (Node.js)", "Web (Node.js)"); detail: f.t("Node.js and npm, for websites and apps.", "Node.js et npm, pour les sites et les applis web.", "Node.js と npm。Webサイトやアプリ向け。"); note: f.t("About 1 GB the first time.", "Environ 1 Go la première fois.", "初回は約1GB。") }
                Espace { genre: "c"; nom: f.t("C and C++", "C et C++", "C / C++"); detail: f.t("GCC, Make, CMake and the debugger.", "GCC, Make, CMake et le débogueur.", "GCC、Make、CMake、デバッガー。"); note: f.t("About 1.2 GB the first time.", "Environ 1,2 Go la première fois.", "初回は約1.2GB。") }
                Espace { genre: "rust"; nom: "Rust"; detail: f.t("Rust, Cargo and the usual helpers.", "Rust, Cargo et les aides habituelles.", "Rust、Cargo、よく使う補助ツール。"); note: f.t("About 1.2 GB the first time.", "Environ 1,2 Go la première fois.", "初回は約1.2GB。") }
            }
            Carte { pal: f.pal; Layout.fillWidth: true; visible: f.espaces.length > 0; implicitHeight: liste.implicitHeight + 36
                ColumnLayout { id: liste; anchors { fill: parent; margins: 18 } spacing: 12
                    Text { text: f.t("Your code spaces", "Tes espaces de code", "あなたのコードスペース"); color: f.pal.texte; font.pixelSize: 16; font.weight: Font.DemiBold }
                    Repeater { model: f.espaces
                        ColumnLayout { Layout.fillWidth: true; spacing: 8
                            RowLayout { Layout.fillWidth: true; spacing: 10
                                Text { text: f.nomEspace(modelData); color: f.pal.texte; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text { text: modelData.etat === "actif" ? f.t("Running", "Allumé", "実行中") : f.t("Stopped", "Éteint", "停止中"); color: modelData.etat === "actif" ? f.pal.ok : Qt.alpha(f.pal.texte, .62); font.pixelSize: 13 }
                            }
                            Flow { Layout.fillWidth: true; spacing: 10; visible: f.confirmer !== modelData.nom
                                Bouton { pal: f.pal; text: f.t("Open a terminal", "Ouvrir un terminal", "ターミナルを開く"); onClicked: f.lancer(["espace", "terminal", modelData.nom]) }
                                Bouton { pal: f.pal; visible: modelData.a_nous; enabled: f.en_cours === ""; text: f.t("Delete", "Supprimer", "削除"); onClicked: f.confirmer = modelData.nom }
                            }
                            ColumnLayout { visible: f.confirmer === modelData.nom; Layout.fillWidth: true; spacing: 8
                                Doux { text: f.t("Delete this space? Only the tools installed inside it go away. Your files and your home folder are never touched.", "Supprimer cet espace ? Seuls les outils installés dedans disparaissent. Tes fichiers et ton dossier personnel ne sont jamais touchés.", "このスペースを削除しますか？ 中にインストールされたツールだけが消えます。ファイルやホームフォルダーには一切触れません。") }
                                Flow { Layout.fillWidth: true; spacing: 10
                                    Bouton { pal: f.pal; principal: true; text: f.t("Yes, delete", "Oui, supprimer", "削除する"); onClicked: f.op("suppr:" + modelData.nom, ["espace", "supprimer", modelData.nom]) }
                                    Bouton { pal: f.pal; text: f.t("Cancel", "Annuler", "キャンセル"); onClicked: f.confirmer = "" }
                                }
                            }
                            Text { visible: f.en_cours === "suppr:" + modelData.nom || (f.messages["suppr:" + modelData.nom] ?? "") !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 13; font.weight: Font.DemiBold
                                color: f.en_cours === "suppr:" + modelData.nom ? Qt.alpha(f.pal.texte, .62) : f.pal.alerte
                                text: f.en_cours === "suppr:" + modelData.nom ? f.t("Deleting…", "Suppression…", "削除中…") : f.t("That didn't work. Try again in a moment.", "Ça n'a pas marché. Réessaie dans un instant.", "うまくいきませんでした。しばらくしてからもう一度お試しください。") }
                        }
                    }
                }
            }

            Etiquette { id: etiIA; text: f.t("AI", "IA", "AI") }
            GridLayout { uniformCellHeights: true; columns: f.width > 640 ? 2 : 1; columnSpacing: 14; rowSpacing: 14; Layout.fillWidth: true
                Fiche { id: cl; cle: "claude"; nom: "Claude Code"; bon: f.claude; statut: f.claude ? f.txtInstalle : f.txtPas
                    detail: f.t("An AI coding assistant that works in your terminal, in your project folder.", "Un assistant de code IA qui travaille dans ton terminal, dans le dossier de ton projet.", "ターミナルで、プロジェクトのフォルダーの中で働くAIコーディングアシスタント。")
                    note: f.t("Installed in your home folder with Anthropic's official installer, and it updates itself. It needs your own Claude account (Pro, Max or Console): you sign in yourself the first time you open it.", "Installé dans ton dossier personnel avec l'installateur officiel d'Anthropic, et il se met à jour tout seul. Il faut ton propre compte Claude (Pro, Max ou Console) : tu te connectes toi-même à la première ouverture.", "Anthropic の公式インストーラーでホームフォルダーに入り、自動で更新されます。ご自身の Claude アカウント（Pro、Max、Console）が必要で、初回の起動時にご自身でログインします。")
                    Action { principal: !f.claude; text: cl.actif ? f.txtAttendre : f.claude ? f.txtOuvrir : f.txtInstaller
                        onClicked: f.claude ? f.lancer(["claude", "ouvrir"]) : f.op("claude", ["claude", "installer"]) }
                    Bouton { pal: f.pal; text: f.t("About accounts", "À propos des comptes", "アカウントについて"); onClicked: f.web("https://code.claude.com/docs/en/setup") }
                }
                Fiche { id: ol; cle: "ollama"; nom: f.t("AI on this PC (Ollama)", "L'IA ici (Ollama)", "PC上のAI（Ollama）")
                    bon: f.ollama.actif
                    statut: f.ollama.actif ? f.t("Running", "Allumée", "実行中") : f.ollama.installe ? f.t("Installed, switched off", "Installée, éteinte", "インストール済み（停止中）") : f.txtPas
                    detail: f.t("Chat with an AI model that runs on your own machine: nothing leaves it and no account is needed.", "Discute avec un modèle d'IA qui tourne sur ta machine : rien n'en sort et aucun compte n'est nécessaire.", "あなたのPC上で動くAIモデルと会話できます。データは外に出ず、アカウントも不要です。")
                    note: f.ollama.installe ? "" : f.machine.gpu && f.machine.gpu.type === "amd" ? f.t("About 1.5 GB to download first (it includes the support for your AMD graphics card), then each model.", "Environ 1,5 Go à télécharger d'abord (avec la prise en charge de ta carte graphique AMD), puis chaque modèle.", "最初に約1.5GBをダウンロードします（AMDグラフィックスへの対応を含む）。そのあと各モデルをダウンロードします。")
                        : f.t("About 3.5 GB to download first, then each model.", "Environ 3,5 Go à télécharger d'abord, puis chaque modèle.", "最初に約3.5GBをダウンロードします。そのあと各モデルをダウンロードします。")
                    Action { principal: !f.ollama.installe || !f.ollama.actif; libre: f.prets; text: ol.actif ? f.txtAttendre : !f.ollama.installe ? f.txtInstaller : f.ollama.actif ? f.t("Switch off", "Éteindre", "停止") : f.t("Switch on", "Allumer", "起動")
                        onClicked: !f.ollama.installe ? f.op("ollama", ["ollama", "installer"]) : f.op("ollama", ["ollama", f.ollama.actif ? "arreter" : "demarrer"]) }
                    Action { visible: f.ollama.installe && !ol.actif; libre: f.prets; text: f.confirmer === "ollama" ? f.t("Remove the AI and its models?", "Retirer l'IA et ses modèles ?", "AIとモデルを削除しますか？") : f.t("Remove", "Retirer", "削除")
                        onClicked: { if (f.confirmer === "ollama") f.op("ollama", ["ollama", "retirer"]); else f.confirmer = "ollama"; } }
                }
            }
            Carte { pal: f.pal; Layout.fillWidth: true; visible: f.ollama.installe; implicitHeight: mod.implicitHeight + 36
                ColumnLayout { id: mod; anchors { fill: parent; margins: 18 } spacing: 12
                    Text { text: f.t("Models for your machine", "Des modèles pour ta machine", "このPCに合うモデル"); color: f.pal.texte; font.pixelSize: 16; font.weight: Font.DemiBold }
                    Doux { text: (f.machine.gpu ? f.t("Your machine: %1 GB of memory and a %2 graphics card with %3 GB.", "Ta machine : %1 Go de mémoire et une carte graphique %2 de %3 Go.", "このPC：メモリ %1 GB、グラフィックス %2（%3 GB）。").arg(f.go(f.machine.ram_mo)).arg(f.machine.gpu.type === "nvidia" ? "NVIDIA" : f.machine.gpu.type === "amd" ? "AMD" : "Intel").arg(f.go(f.machine.gpu.vram_mo))
                            : f.t("Your machine: %1 GB of memory, no graphics card that Ollama can use.", "Ta machine : %1 Go de mémoire, pas de carte graphique qu'Ollama puisse utiliser.", "このPC：メモリ %1 GB。Ollama が使えるグラフィックスはありません。").arg(f.go(f.machine.ram_mo)))
                        + (f.machine.modeles.length > 0 && !f.machine.modeles[0].rapide ? f.t(" Without a graphics card it runs on the processor, which is slower.", " Sans carte graphique, il tourne sur le processeur, ce qui est plus lent.", " グラフィックスがない場合はCPUで動くため、遅くなります。") : "") }
                    Doux { visible: f.machine.modeles.length === 0; color: f.pal.alerte; font.weight: Font.DemiBold
                        text: f.t("This machine has too little memory for a comfortable local AI (about 6 GB are needed at least).", "Cette machine a trop peu de mémoire pour une IA locale confortable (il en faut au moins 6 Go environ).", "このPCはメモリが少なく、快適にローカルAIを使えません（最低でも約6GB必要です）。") }
                    Repeater { model: f.machine.modeles
                        ColumnLayout { id: lm; Layout.fillWidth: true; spacing: 6
                            readonly property bool ici: { for (const m of f.ollama.modeles) if (m.nom === modelData.nom) return true; return false }
                            readonly property string cle: "modele:" + modelData.nom
                            RowLayout { Layout.fillWidth: true; spacing: 10
                                Text { text: modelData.nom; color: f.pal.texte; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text { text: modelData.usage === "code" ? f.t("For code", "Pour le code", "コード向け") : f.t("All-round", "Pour tout", "汎用"); color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 13 }
                            }
                            Doux { font.pixelSize: 13; text: f.t("%1 GB to download, %2 GB of memory needed.", "%1 Go à télécharger, %2 Go de mémoire nécessaires.", "ダウンロード %1 GB、必要なメモリ %2 GB。").arg(f.go(modelData.telecharger_mo)).arg(f.go(modelData.memoire_mo)) }
                            Text { visible: f.en_cours === lm.cle || (f.messages[lm.cle] ?? "") !== "" || lm.ici; Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 13; font.weight: Font.DemiBold
                                color: (f.messages[lm.cle] ?? "") !== "" ? f.pal.alerte : lm.ici ? f.pal.ok : Qt.alpha(f.pal.texte, .62)
                                text: f.en_cours === lm.cle ? f.t("Downloading…", "Téléchargement…", "ダウンロード中…") + (f.pct >= 0 ? " " + f.pct + " %" : "")
                                    : f.messages[lm.cle] === "reseau" ? f.t("No Internet connection. Check your network and try again.", "Pas d'Internet. Vérifie ta connexion et réessaie.", "インターネットに接続できません。接続を確認してもう一度お試しください。")
                                    : (f.messages[lm.cle] ?? "") !== "" ? f.t("That didn't work. Try again in a moment.", "Ça n'a pas marché. Réessaie dans un instant.", "うまくいきませんでした。しばらくしてからもう一度お試しください。")
                                    : f.txtInstalle }
                            Barre { visible: f.en_cours === lm.cle; Layout.fillWidth: true; indeterminate: f.pct < 0; value: Math.max(0, f.pct) / 100 }
                            Flow { Layout.fillWidth: true; spacing: 10
                                Action { principal: !lm.ici; libre: f.ollama.actif || lm.ici; text: f.en_cours === lm.cle ? f.txtAttendre : lm.ici ? f.t("Chat", "Discuter", "会話する") : f.t("Download", "Télécharger", "ダウンロード")
                                    onClicked: lm.ici ? f.lancer(["ollama", "discuter", modelData.nom]) : f.op(lm.cle, ["ollama", "modele", modelData.nom]) }
                                Action { visible: lm.ici; libre: f.ollama.actif; text: f.t("Remove", "Retirer", "削除"); onClicked: f.op("oublier:" + modelData.nom, ["ollama", "oublier", modelData.nom]) }
                            }
                        }
                    }
                    Doux { visible: f.machine.modeles.length > 0 && !f.ollama.actif; font.pixelSize: 13; text: f.t("Switch the AI on to download or use a model.", "Allume l'IA pour télécharger ou utiliser un modèle.", "モデルをダウンロード・利用するには、AIを起動してください。") }
                }
            }
            Item { Layout.preferredHeight: 18 }
        }
    }
}

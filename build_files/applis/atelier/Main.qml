import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

ApplicationWindow {
    id: f
    visible: true
    width: 760; height: 820; minimumWidth: 560; minimumHeight: 560
    title: t("Workshop", "Atelier", "ワークショップ")
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window, ok: systeme.window.hslLightness < .5 ? "#3ddc97" : "#0b7a4b", alerte: systeme.window.hslLightness < .5 ? "#ff7b7b" : "#c22f2f" })
    color: "transparent"; background: Rectangle { color: Qt.alpha(systeme.window, .80) }      // jamais dans color : Qt y oublie de doser la teinte, et la page devenait plus claire que la barre de titre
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
    property int iaVoulue: -1                    // position de l'interrupteur de l'IA pendant qu'elle s'allume (1) ou s'éteint (0)
    onOllamaChanged: if (en_cours !== "ollama") iaVoulue = -1

    function dire(k, m) { const x = Object.assign({}, messages); x[k] = m; messages = x; }
    function lire() { if (demo) return; Systeme.executer("etat", [outil, "etat"]); }
    function op(cle, args) { dire(cle, ""); confirmer = ""; en_cours = cle; pct = -1; mo = 0; phase = "prepare"; Systeme.executer("op", [outil].concat(args)); suivi.start(); }
    function lancer(args) { Systeme.executer("court", [outil].concat(args)); }
    function web(u) { Qt.openUrlExternally(u); }
    function go(m) { const g = m / 1000; return (g >= 10 ? Math.round(g) : Math.round(g * 10) / 10).toString().replace(".", l === 1 ? "," : "."); }
    function espace(g) { for (const e of espaces) if (e.genre === g) return e; return null; }

    Component.onCompleted: {
        Systeme.verre(f);
        if (demo) { cas(demo); if (arg("--capture")) minuteur.start(); } else { lire(); Systeme.executer("machine", [outil, "machine"]); }
    }
    // En démonstration, la fenêtre se place sur la partie que le cas montre
    Timer { running: f.demo !== ""; interval: 500; onTriggered: { const e = ["espaces", "confirmer", "installation", "reseau"].indexOf(f.demo) >= 0 ? etiEspaces : ["ia", "petite", "erreur"].indexOf(f.demo) >= 0 ? etiIA : null;
        if (e) defil.contentY = Math.max(0, Math.min(defil.contentHeight - defil.height, e.y - 4)); } }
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
        else if (c === "indisponible") { prets = false; espaces = []; }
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
                try { const e = JSON.parse(sortie); f.outils = e.outils; if (JSON.stringify(e.espaces) !== JSON.stringify(f.espaces)) f.espaces = e.espaces; f.claude = e.claude; f.ollama = e.ollama; f.prets = e.distrobox && e.podman; } catch (x) {}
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

    // Les espaces faits à la main par l'utilisateur, en plus des quatre langages proposés
    readonly property var autresEspaces: espaces.filter(e => { const x = espace(e.genre); return ["python", "web", "c", "rust"].indexOf(e.genre) < 0 || x.nom !== e.nom; })
    readonly property bool tropPetite: machine.ram_mo > 0 && machine.modeles.length === 0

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
    // Une phrase sous un intertitre ou sous un groupe
    component Note: Text { width: parent.width; leftPadding: 4; rightPadding: 4; wrapMode: Text.Wrap; color: Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .58 : .78); font { pixelSize: 13; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } }
    component Action: Bouton {
        pal: f.pal
        property bool libre: true
        enabled: f.en_cours === "" && libre
    }
    component Danger: Action { id: dg; contentItem: Text { text: dg.text; font: dg.font; color: f.pal.alerte; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; opacity: dg.enabled ? 1 : .45 } }

    // Une ligne : un nom, une phrase, sa taille tant qu'elle n'est pas là, l'avancement ou l'erreur, et la question avant de supprimer
    component Operation: Ligne {
        id: c
        property string cle
        property string cleRetrait                // opération de suppression, dont l'état se montre aussi sur cette ligne
        property string nom
        property string quoi
        property bool mauvais: false              // la phrase est un avertissement
        property string taille                    // à télécharger
        property bool ici: false
        property string statut                    // état réel, une fois là
        property string attente                   // texte pendant le travail, sinon la phrase standard
        property bool demande: false              // attend « supprimer » ou « annuler »
        property string question
        property string consequence
        readonly property bool actif: f.en_cours === cle
        readonly property bool retrait: cleRetrait !== "" && f.en_cours === cleRetrait
        readonly property string msg: f.messages[cle] || (cleRetrait !== "" ? f.messages[cleRetrait] : "") || ""
        pal: f.pal
        titre: demande ? question : nom
        valeur: demande || actif || retrait ? "" : ici ? statut : taille
        couleurDetail: !demande && !actif && !retrait && (msg !== "" || mauvais) ? f.pal.alerte : Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .58 : .78)
        detail: demande ? consequence
            : retrait ? f.t("Deleting…", "Suppression…", "削除中…")
            : actif ? (attente !== "" ? attente : f.phase === "telecharge" ? f.t("Downloading…", "Téléchargement…", "ダウンロード中…") : f.phase === "installe" ? f.t("Installing…", "Installation…", "インストール中…") : f.t("Getting ready…", "Préparation…", "準備中…")) + (f.pct >= 0 ? " " + f.pct + " %" : f.mo > 4 ? f.t(" %1 MB received", " %1 Mo reçus", " %1 MB 受信済み").arg(f.mo) : "")
            : msg === "reseau" ? f.t("No Internet connection. Check your network and try again.", "Pas d’Internet. Vérifie ta connexion et réessaie.", "インターネットに接続できません。接続を確認してもう一度お試しください。")
            : msg === "absent" ? f.t("This is not available on this computer.", "Ce n’est pas disponible sur cet ordinateur.", "このコンピューターでは利用できません。")
            : msg !== "" ? f.t("That didn’t work. Try again in a moment.", "Ça n’a pas marché. Réessaie dans un instant.", "うまくいきませんでした。しばらくしてからもう一度お試しください。")
            : quoi
        Accessible.description: [detail, ici && !actif ? f.txtInstalle : "", valeur, info].filter(x => x).join(". ")
        dessous: Barre { visible: c.actif; width: parent.width; indeterminate: f.pct < 0; value: Math.max(0, f.pct) / 100 }
    }

    readonly property string txtInstalle: t("Installed", "Installé", "インストール済み")
    readonly property string txtInstaller: t("Install", "Installer", "インストール")
    readonly property string txtOuvrir: t("Open", "Ouvrir", "開く")
    readonly property string txtAttendre: t("Please wait…", "Un instant…", "お待ちください…")
    readonly property string txtAnnuler: t("Cancel", "Annuler", "キャンセル")

    component Outil: Operation {
        id: o
        property string oid
        cle: "outil:" + oid; ici: !!f.outils[oid]
        Action { principal: !o.ici && !o.actif; text: o.actif ? f.txtAttendre : o.ici ? f.txtOuvrir : f.txtInstaller; Accessible.name: text + " " + o.nom
            onClicked: o.ici ? f.lancer(["ouvrir", o.oid]) : f.op(o.cle, ["installer", o.oid]) }
    }

    component Espace: Operation {
        id: s
        property string genre
        property var e: f.espace(genre)
        cle: "espace:" + genre; ici: e !== null; cleRetrait: e ? "suppr:" + e.nom : ""
        statut: e && e.etat === "actif" ? f.t("Running", "Allumé", "実行中") : f.t("Stopped", "Éteint", "停止中")
        demande: e !== null && f.confirmer === e.nom
        question: f.t("Delete the %1 space?", "Supprimer l’espace %1 ?", "%1 のスペースを削除しますか？").arg(nom)
        consequence: f.t("Its tools go away, never your files.", "Ses outils disparaissent, jamais tes fichiers.", "中のツールだけが消え、ファイルには触れません。")
        BoutonRond { pal: f.pal; glyphe: "corbeille"; visible: s.e !== null && s.e.a_nous && !s.demande; enabled: f.en_cours === ""; text: f.t("Delete", "Supprimer", "削除"); Accessible.name: text + " " + s.nom; onClicked: f.confirmer = s.e.nom }
        Action { visible: !s.demande; principal: !s.ici && !s.actif; libre: f.prets || s.ici; enabled: s.ici || (f.en_cours === "" && libre)
            text: s.actif ? f.txtAttendre : s.ici ? f.txtOuvrir : f.t("Create", "Créer", "作成")
            Accessible.name: s.ici ? f.t("Open a terminal", "Ouvrir un terminal", "ターミナルを開く") + " " + s.nom : text + " " + s.nom
            onClicked: s.e ? f.lancer(["espace", "terminal", s.e.nom]) : f.op(s.cle, ["espace", "creer", s.genre]) }
        Bouton { visible: s.demande; pal: f.pal; text: f.txtAnnuler; onClicked: f.confirmer = "" }
        Danger { visible: s.demande; text: f.t("Delete", "Supprimer", "削除"); onClicked: f.op("suppr:" + s.e.nom, ["espace", "supprimer", s.e.nom]) }
    }

    component Modele: Operation {
        id: m
        property var d
        nom: d.nom; cle: "modele:" + d.nom; cleRetrait: "oublier:" + d.nom
        ici: { for (const x of f.ollama.modeles) if (x.nom === d.nom) return true; return false }
        quoi: (d.usage === "code" ? f.t("For code, uses %1 GB of memory", "Pour le code, prend %1 Go de mémoire", "コード向け、メモリ %1 GB を使用") : f.t("All-round, uses %1 GB of memory", "Pour tout, prend %1 Go de mémoire", "汎用、メモリ %1 GB を使用")).arg(f.go(d.memoire_mo))
        taille: f.t("%1 GB", "%1 Go", "%1 GB").arg(f.go(d.telecharger_mo))
        attente: f.t("Downloading…", "Téléchargement…", "ダウンロード中…")
        BoutonRond { pal: f.pal; glyphe: "corbeille"; visible: m.ici; enabled: f.en_cours === "" && f.ollama.actif; text: f.t("Remove", "Retirer", "削除"); Accessible.name: text + " " + m.nom; onClicked: f.op(m.cleRetrait, ["ollama", "oublier", m.nom]) }
        Action { principal: !m.ici && !m.actif; libre: f.ollama.actif || m.ici; text: m.actif ? f.txtAttendre : m.ici ? f.t("Chat", "Discuter", "会話する") : f.t("Download", "Télécharger", "ダウンロード"); Accessible.name: text + " " + m.nom
            onClicked: m.ici ? f.lancer(["ollama", "discuter", m.nom]) : f.op(m.cle, ["ollama", "modele", m.nom]) }
    }

    Defilement {
        id: defil
        anchors.fill: parent; pal: f.pal
        EnTete { width: parent.width; pal: f.pal; icone: "tippos-atelier"; titre: f.title; phrase: f.t("Code and AI in one click. Nothing installs without you.", "Code et IA en un clic. Rien ne s’installe sans toi.", "コードもAIもワンクリック。勝手にインストールしません。")
            Bouton { pal: f.pal; text: f.t("My projects", "Mes projets", "プロジェクト"); Accessible.name: f.t("Open my projects folder", "Ouvrir le dossier de mes projets", "プロジェクトのフォルダーを開く"); onClicked: f.lancer(["projets"]) } }

        Intertitre { pal: f.pal; text: f.t("Editors and tools", "Éditeurs et outils", "エディターとツール") }
        Groupe { pal: f.pal; width: parent.width
            Outil { oid: "vscode"; nom: "Visual Studio Code"; glyphe: "code"; teinte: "bleu"; quoi: f.t("The most widely used code editor", "L’éditeur de code le plus répandu", "最も広く使われているエディター"); taille: f.t("300 MB", "300 Mo", "300 MB")
                info: f.t("Thousands of extensions. Its built-in terminal is set to TippOS’s own, so you can step into your code spaces. Under 300 MB.", "Des milliers d’extensions. Son terminal intégré est réglé sur celui de TippOS : tu peux entrer dans tes espaces de code. Moins de 300 Mo.", "拡張機能が豊富です。内蔵ターミナルは TippOS のものに設定され、コードスペースに入れます。300MB未満。") }
            Outil { oid: "zed"; nom: "Zed"; glyphe: "eclair"; teinte: "nuit"; quoi: f.t("Very fast and light, with built-in AI help", "Très rapide et léger, avec une aide IA intégrée", "とても速くて軽い、AIアシスト付き"); taille: f.t("100 MB", "100 Mo", "100 MB")
                info: f.t("It works straight from TippOS, so your code spaces work as they are. About 100 MB.", "Il travaille directement depuis TippOS : tes espaces de code fonctionnent tels quels. Environ 100 Mo.", "TippOS から直接動くので、コードスペースもそのまま使えます。約100MB。") }
            Outil { oid: "gittyup"; nom: "Gittyup"; glyphe: "branche"; teinte: "orange"; quoi: f.t("Your project’s history, with no commands to learn", "L’historique de ton projet, sans commande à apprendre", "プロジェクトの履歴をコマンドなしで"); taille: f.t("40 MB", "40 Mo", "40 MB")
                info: f.t("Follow your project as a graph and save your changes. A free Git app, about 40 MB, plus a KDE component if it is missing.", "Suis ton projet en graphique et enregistre tes changements. Une appli Git libre, environ 40 Mo, plus un composant KDE s’il manque.", "履歴をグラフで追い、変更を保存できます。無料の Git アプリで約40MB（KDEコンポーネントが無ければ追加）。") }
        }

        Intertitre { id: etiEspaces; pal: f.pal; text: f.t("Code spaces", "Espaces de code", "コードスペース") }
        Groupe { pal: f.pal; width: parent.width
            Ligne { pal: f.pal; visible: !f.prets; glyphe: "alerte"; teinte: "orange"; titre: f.t("Not available here", "Pas disponible ici", "ここでは利用できません"); detail: f.t("Code spaces do not work on this computer.", "Les espaces de code ne marchent pas sur cet ordinateur.", "このコンピューターではコードスペースを利用できません。") }
            Espace { genre: "python"; nom: "Python"; glyphe: "terminal"; teinte: "bleu"; quoi: f.t("Python 3, pip and virtual environments", "Python 3, pip et les environnements virtuels", "Python 3、pip、仮想環境"); taille: f.t("1 GB", "1 Go", "1 GB")
                info: ici ? "" : f.t("About 1 GB the first time.", "Environ 1 Go la première fois.", "初回は約1GB。") }
            Espace { genre: "web"; nom: "Web"; glyphe: "reseau"; teinte: "lagon"; quoi: f.t("Node.js and npm, for websites and web apps", "Node.js et npm, pour les sites et les applis web", "Node.js と npm、サイトやアプリ向け"); taille: f.t("1 GB", "1 Go", "1 GB")
                info: ici ? "" : f.t("About 1 GB the first time.", "Environ 1 Go la première fois.", "初回は約1GB。") }
            Espace { genre: "c"; nom: f.t("C and C++", "C et C++", "C / C++"); glyphe: "puce"; teinte: "violet"; quoi: f.t("GCC, Make, CMake and the debugger", "GCC, Make, CMake et le débogueur", "GCC、Make、CMake、デバッガー"); taille: f.t("1.2 GB", "1,2 Go", "1.2 GB")
                info: ici ? "" : f.t("About 1.2 GB the first time.", "Environ 1,2 Go la première fois.", "初回は約1.2GB。") }
            Espace { genre: "rust"; nom: "Rust"; glyphe: "engrenage"; teinte: "orange"; quoi: f.t("Rust, Cargo and the usual helpers", "Rust, Cargo et les aides habituelles", "Rust、Cargo、よく使う補助ツール"); taille: f.t("1.2 GB", "1,2 Go", "1.2 GB")
                info: ici ? "" : f.t("About 1.2 GB the first time.", "Environ 1,2 Go la première fois.", "初回は約1.2GB。") }
            Repeater { model: f.autresEspaces
                Espace { e: modelData; genre: modelData.genre; cle: "autre:" + modelData.nom; nom: modelData.nom; glyphe: "terminal"; teinte: "gris"; quoi: f.t("A space you made yourself", "Un espace que tu as créé toi-même", "自分で作ったスペース") } }
        }
        Note { text: f.t("A ready-made box with the tools for one language, kept apart from the system.", "Une boîte prête à l’emploi avec les outils d’un langage, séparée du système.", "ひとつの言語に必要なツールがそろった、システムから切り離された箱です。") }

        Intertitre { id: etiIA; pal: f.pal; text: f.t("AI", "IA", "AI") }
        Groupe { pal: f.pal; width: parent.width
            Operation { id: cl; cle: "claude"; nom: "Claude Code"; ici: f.claude; glyphe: "etoile"; teinte: "orange"; quoi: f.t("Codes with you, in your terminal", "Code avec toi, dans ton terminal", "ターミナルで一緒にコーディング")
                info: f.t("Works in your project folder. Installed in your home folder with Anthropic’s official installer, and it updates itself.", "Il travaille dans le dossier de ton projet. Installé dans ton dossier personnel avec l’installateur officiel d’Anthropic, il se met à jour tout seul.", "プロジェクトのフォルダーの中で働きます。Anthropic の公式インストーラーでホームフォルダーに入り、自動で更新されます。")
                Action { principal: !f.claude && !cl.actif; text: cl.actif ? f.txtAttendre : f.claude ? f.txtOuvrir : f.txtInstaller; Accessible.name: text + " Claude Code"
                    onClicked: f.claude ? f.lancer(["claude", "ouvrir"]) : f.op("claude", ["claude", "installer"]) }
            }
            Ligne { pal: f.pal; cliquable: true; glyphe: "cadenas"; teinte: "gris"; titre: f.t("Claude account", "Compte Claude", "Claude アカウント"); detail: f.t("You need your own: Pro, Max or Console", "Il te faut le tien : Pro, Max ou Console", "ご自身の Pro、Max、Console が必要です"); valeur: "code.claude.com"
                info: f.t("You sign in yourself the first time you open Claude Code.", "Tu te connectes toi-même à la première ouverture de Claude Code.", "Claude Code の初回起動時に、ご自身でログインします。"); onClic: f.web("https://code.claude.com/docs/en/setup") }
            Operation { id: ol; cle: "ollama"; nom: f.t("AI on this PC", "L’IA sur ce PC", "PC上のAI"); ici: f.ollama.installe; glyphe: "ecran"; teinte: "violet"
                mauvais: !ici && f.tropPetite
                quoi: mauvais ? f.t("Too little memory here: about 6 GB are needed at least", "Trop peu de mémoire ici : il en faut au moins 6 Go environ", "メモリが足りません（最低でも約6GB必要です）") : f.t("With Ollama: private, and no account needed", "Avec Ollama : rien ne sort d’ici, et sans compte", "Ollama：データは外に出ず、アカウントも不要")
                taille: f.machine.gpu && f.machine.gpu.type === "amd" ? f.t("1.5 GB", "1,5 Go", "1.5 GB") : f.t("3.5 GB", "3,5 Go", "3.5 GB")
                info: ici ? "" : f.machine.gpu && f.machine.gpu.type === "amd" ? f.t("About 1.5 GB to download first (it includes the support for your AMD graphics card), then each model.", "Environ 1,5 Go à télécharger d’abord (avec la prise en charge de ta carte graphique AMD), puis chaque modèle.", "最初に約1.5GBをダウンロードします（AMDグラフィックスへの対応を含む）。そのあと各モデルをダウンロードします。")
                    : f.t("About 3.5 GB to download first, then each model.", "Environ 3,5 Go à télécharger d’abord, puis chaque modèle.", "最初に約3.5GBをダウンロードします。そのあと各モデルをダウンロードします。")
                demande: f.confirmer === "ollama"; question: f.t("Remove the AI?", "Retirer l’IA ?", "AIを削除しますか？"); consequence: f.t("Its models go away too.", "Ses modèles partent avec elle.", "モデルも一緒に削除されます。")
                BoutonRond { pal: f.pal; glyphe: "corbeille"; visible: ol.ici && !ol.actif && !ol.demande; enabled: f.en_cours === "" && f.prets; text: f.t("Remove", "Retirer", "削除"); Accessible.name: text + " " + ol.nom; anchors.verticalCenter: parent.verticalCenter; onClicked: f.confirmer = "ollama" }
                Action { visible: !ol.ici; principal: !ol.actif; libre: f.prets; text: ol.actif ? f.txtAttendre : f.txtInstaller; Accessible.name: text + " " + ol.nom; onClicked: f.op("ollama", ["ollama", "installer"]) }
                Interrupteur { visible: ol.ici && !ol.demande; pal: f.pal; enabled: f.en_cours === "" && f.prets; opacity: enabled ? 1 : .55; anchors.verticalCenter: parent.verticalCenter; checked: f.iaVoulue >= 0 ? f.iaVoulue === 1 : f.ollama.actif; Accessible.name: ol.nom
                    onToggled: { f.iaVoulue = checked ? 1 : 0; checked = Qt.binding(() => f.iaVoulue >= 0 ? f.iaVoulue === 1 : f.ollama.actif); f.op("ollama", ["ollama", f.ollama.actif ? "arreter" : "demarrer"]); } }
                Bouton { visible: ol.demande; pal: f.pal; text: f.txtAnnuler; onClicked: f.confirmer = "" }
                Danger { visible: ol.demande; libre: f.prets; text: f.t("Remove", "Retirer", "削除"); onClicked: f.op("ollama", ["ollama", "retirer"]) }
            }
        }

        Intertitre { pal: f.pal; visible: f.ollama.installe; text: f.t("Models for your machine", "Des modèles pour ta machine", "このPCに合うモデル") }
        Groupe { pal: f.pal; width: parent.width; visible: f.ollama.installe
            Repeater { model: f.machine.modeles
                Modele { d: modelData; glyphe: modelData.usage === "code" ? "code" : "etoile"; teinte: modelData.usage === "code" ? "nuit" : "lagon" } }
            Ligne { pal: f.pal; visible: f.tropPetite; glyphe: "memoire"; teinte: "orange"; titre: f.t("Not enough memory", "Pas assez de mémoire", "メモリ不足"); detail: f.t("A comfortable local AI needs about 6 GB at least.", "Une IA locale confortable en demande au moins 6 Go environ.", "快適に使うには最低でも約6GB必要です。") }
        }
        Note { visible: f.ollama.installe && f.machine.ram_mo > 0
            text: (f.machine.modeles.length > 0 && !f.ollama.actif ? f.t("Switch the AI on to download or use a model. ", "Allume l’IA pour télécharger ou utiliser un modèle. ", "モデルをダウンロード・利用するには、AIを起動してください。") : "")
                + (f.machine.gpu ? f.t("Your machine: %1 GB of memory and a %2 graphics card with %3 GB.", "Ta machine : %1 Go de mémoire et une carte graphique %2 de %3 Go.", "このPC：メモリ %1 GB、グラフィックス %2（%3 GB）。").arg(f.go(f.machine.ram_mo)).arg(f.machine.gpu.type === "nvidia" ? "NVIDIA" : f.machine.gpu.type === "amd" ? "AMD" : "Intel").arg(f.go(f.machine.gpu.vram_mo))
                    : f.t("Your machine: %1 GB of memory, no graphics card that Ollama can use.", "Ta machine : %1 Go de mémoire, pas de carte graphique qu’Ollama puisse utiliser.", "このPC：メモリ %1 GB。Ollama が使えるグラフィックスはありません。").arg(f.go(f.machine.ram_mo)))
                + (f.machine.modeles.length > 0 && !f.machine.modeles[0].rapide ? f.t(" Without a graphics card it runs on the processor, which is slower.", " Sans carte graphique, il tourne sur le processeur, ce qui est plus lent.", " グラフィックスがない場合はCPUで動くため、遅くなります。") : "") }
    }
}

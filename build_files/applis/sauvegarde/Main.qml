import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtQuick.Controls.impl

ApplicationWindow {
    id: f
    visible: true
    width: 700; height: 840; minimumWidth: 560; minimumHeight: 560
    title: t("Backup", "Sauvegarde", "バックアップ")
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window, ok: systeme.window.hslLightness < .5 ? "#3ddc97" : "#0b7a4b", alerte: systeme.window.hslLightness < .5 ? "#ff7b7b" : "#c22f2f" })
    color: Qt.alpha(systeme.window, .72)
    font.family: Qt.application.font.family; font.weight: Font.Medium; font.pixelSize: 14

    readonly property int l: Qt.locale().name.startsWith("fr") ? 1 : Qt.locale().name.startsWith("ja") ? 2 : 0
    function t(en, fr, ja) { return l === 1 ? fr : l === 2 ? ja : en; }
    function arg(n) { const i = Qt.application.arguments.indexOf(n); return i > 0 ? Qt.application.arguments[i + 1] : ""; }
    readonly property string demo: arg("--demo")
    readonly property string outil: "/usr/libexec/tippos/sauvegarde"

    property var disques: []                      // disques externes branchés
    property string choisi: ""                    // point de montage du disque choisi
    property string mode: ""                      // "liens" | "versions" | ""
    property var dernier: ({ jours: null, statut: "", reserves: 0 })
    property bool auto: true
    property var groupes: []
    property var perso: []
    property var sauvegardes: []                  // de la plus récente à la plus ancienne
    property bool en_cours: false
    property real pct: -1
    property string message: ""                   // "", "ok", "reserves", "plein", "debranche", "erreur", "arretee", "occupe"
    property int nbReserves: 0
    // retrouver
    property string rid: ""                       // sauvegarde ouverte pour restaurer
    property string rdate: ""
    property string rchemin: ""
    property var entrees: []
    property string rmessage: ""
    property string rcopie: ""

    function lire() { if (demo) return; Systeme.executer("etat", [outil, "etat"]); Systeme.executer("disques", [outil, "disques"]); Systeme.executer("liste", [outil, "liste"]); }
    function sauver() { message = ""; en_cours = true; pct = -1; Systeme.executer("sauvegarder", [outil, "sauvegarder"].concat(choisi !== "" ? ["--disque", choisi] : [])); suivi.start(); }
    property bool arret: false           // le disque finit ce qu'il écrivait : cela peut prendre quelques secondes
    onEn_coursChanged: arret = false
    function arreter() { arret = true; Systeme.executer("arreter", [outil, "arreter"]); }
    function regler(oui) { auto = oui; if (!demo) Systeme.executer("reglage", [outil, "auto", oui ? "oui" : "non"]); }
    function groupe(id, oui) { if (!demo) Systeme.executer("reglage", [outil, "groupe", id, oui ? "oui" : "non"]); }
    function ajouter(p) { if (p.trim() !== "" && !demo) Systeme.executer("perso", [outil, "perso", "ajouter", p.trim()]); }
    function retirer(p) { if (!demo) Systeme.executer("perso", [outil, "perso", "retirer", p]); }
    function ouvrir(id) { Systeme.executer("ouvrir", [outil, "ouvrir", id]); }
    function parcourir(id, rel) { rid = id; rchemin = rel; rmessage = ""; if (!demo) Systeme.executer("parcourir", [outil, "parcourir", id, rel]); }
    function restaurer(rel) { rmessage = "attente"; Systeme.executer("restaurer", [outil, "restaurer", rid, rel]); }
    function web(u) { Qt.openUrlExternally(u); }
    function joindre(a, b) { return a === "" ? b : a + "/" + b; }
    function parent(p) { const i = p.lastIndexOf("/"); return i < 0 ? "" : p.substring(0, i); }
    function dateTexte(iso) { return new Date(iso).toLocaleString(Qt.locale(), Locale.ShortFormat); }
    function taille(o) {
        if (o < 0) return "";
        if (o >= 1e12) return Number(o / 1e12 >= 10 ? Math.round(o / 1e12) : (o / 1e12).toFixed(1)).toLocaleString(Qt.locale(), "f", o / 1e12 >= 10 || o / 1e12 % 1 < .05 ? 0 : 1) + t(" TB", " To", " TB");
        if (o >= 1e9) return Number(o / 1e9 >= 10 ? Math.round(o / 1e9) : (o / 1e9).toFixed(1)).toLocaleString(Qt.locale(), "f", o / 1e9 >= 10 || o / 1e9 % 1 < .05 ? 0 : 1) + t(" GB", " Go", " GB");
        if (o >= 1e6) return Math.round(o / 1e6) + t(" MB", " Mo", " MB");
        return Math.max(1, Math.round(o / 1e3)) + t(" kB", " ko", " kB");
    }
    function ilYA(j) {
        if (j === null || j === undefined) return t("Never", "Jamais", "まだありません");
        if (j <= 0) return t("Today", "Aujourd'hui", "今日");
        if (j === 1) return t("Yesterday", "Hier", "昨日");
        return t("%1 days ago", "Il y a %1 jours", "%1日前").arg(j);
    }
    readonly property var disqueChoisi: { for (const d of disques) if (d.montage === choisi) return d; return null; }
    readonly property bool ancienne: dernier.jours !== null && dernier.jours !== undefined && dernier.jours >= 14

    Component.onCompleted: {
        Systeme.verre(f);
        if (demo) { cas(demo); if (arg("--capture")) minuteur.start(); } else Systeme.executer("monter", [outil, "monter"]);
    }
    Timer { id: minuteur; interval: 1200; onTriggered: { Systeme.capturer(f, f.arg("--capture")); Qt.quit(); } }
    Timer { interval: 4000; repeat: true; running: !f.demo && !f.en_cours; onTriggered: f.lire() }
    Timer { id: suivi; interval: 1000; repeat: true; onTriggered: Systeme.executer("avancement", [f.outil, "avancement"]) }

    function cas(c) {
        const un = { nom: "Sauvegarde", montage: "/run/media/demo/Sauvegarde", format: "exfat", libre: 412e9, total: 1e12, utilisable: true, raison: "" };
        const deux = { nom: "Clé USB", montage: "/run/media/demo/USB", format: "vfat", libre: 3e9, total: 16e9, utilisable: true, raison: "" };
        const trois = { nom: "Archive", montage: "/run/media/demo/Archive", format: "ext4", libre: 20e6, total: 2e12, utilisable: false, raison: "plein" };
        disques = [un, deux, trois]; choisi = un.montage; mode = "versions"; dernier = { jours: 0, statut: "ok", reserves: 0 }; auto = true; en_cours = false; pct = -1; message = ""; rid = ""; entrees = []; rmessage = "";
        groupes = [{ id: "caches", actif: true }, { id: "corbeille", actif: true }, { id: "jeux", actif: true }, { id: "conteneurs", actif: false }];
        perso = ["Films", "Vidéos de vacances"];
        sauvegardes = [{ id: "2026-12-16_090000", date: "2026-12-16T09:00:00", octets: 84e9, fichiers: 212000, reserves: 0, ouvrable: true },
                       { id: "2026-12-15_090000", date: "2026-12-15T09:00:00", octets: 83e9, fichiers: 211800, reserves: 0, ouvrable: false },
                       { id: "2026-12-09_090000", date: "2026-12-09T09:00:00", octets: 80e9, fichiers: 208000, reserves: 0, ouvrable: false },
                       { id: "2026-11-30_090000", date: "2026-11-30T09:00:00", octets: 76e9, fichiers: 199000, reserves: 0, ouvrable: false }];
        if (c === "aucun") { disques = []; choisi = ""; dernier = { jours: 3, statut: "ok", reserves: 0 }; }
        else if (c === "premiere") { dernier = { jours: null, statut: "", reserves: 0 }; sauvegardes = []; mode = ""; disques = [un, deux]; }
        else if (c === "progression") { en_cours = true; pct = 42; }
        else if (c === "ancienne") { disques = []; choisi = ""; dernier = { jours: 21, statut: "ok", reserves: 0 }; }
        else if (c === "plein") { message = "plein"; dernier = { jours: 2, statut: "plein", reserves: 0 }; }
        else if (c === "debranche") { message = "debranche"; disques = [deux]; choisi = ""; }
        else if (c === "reserves") { message = "reserves"; nbReserves = 3; dernier = { jours: 0, statut: "ok", reserves: 3 }; }
        else if (c === "restaurer") {
            rid = "2026-12-15_090000"; rdate = "2026-12-15T09:00:00"; rchemin = "Documents"; rmessage = "ok"; rcopie = "Lettre (restauré 2026-12-15).odt";
            entrees = [{ nom: "Factures", type: "dossier", taille: 0 }, { nom: "Photos de vacances", type: "dossier", taille: 0 }, { nom: "Lettre.odt", type: "fichier", taille: 48000 }, { nom: "Notes très longues pour tester le texte qui déborde sur une seule ligne.txt", type: "fichier", taille: 1200 }];
        }
    }

    Connections {
        target: Systeme
        function onFini(id, code, sortie) {
            if (id === "monter") { f.lire(); return; }
            if (id === "etat") {
                try { const e = JSON.parse(sortie); f.dernier = e.dernier; f.auto = e.auto; f.groupes = e.groupes; f.perso = e.perso; f.mode = e.disque ? e.disque.mode : "";
                    if (e.disque && f.choisi === "") f.choisi = e.disque.montage; } catch (x) {}
            } else if (id === "disques") {
                try { f.disques = JSON.parse(sortie); let ok = false; for (const d of f.disques) if (d.montage === f.choisi) ok = true;
                    if (!ok) f.choisi = ""; if (f.choisi === "") { for (const d of f.disques) if (d.utilisable) { f.choisi = d.montage; break; } } } catch (x) {}
            } else if (id === "liste") {
                try { f.sauvegardes = JSON.parse(sortie).reverse(); } catch (x) {}
            } else if (id === "avancement") {
                try { const a = JSON.parse(sortie); f.pct = a.pct; } catch (x) {}
            } else if (id === "sauvegarder") {
                suivi.stop(); f.en_cours = false;
                let r = {}; try { r = JSON.parse(sortie); } catch (x) {}
                f.nbReserves = r.reserves ? r.reserves.length : 0;
                f.message = code === 0 ? (f.nbReserves > 0 ? "reserves" : "ok") : code === 3 ? "debranche" : code === 4 ? "plein" : code === 5 ? "arretee" : code === 6 ? "occupe" : "erreur";
                f.lire();
            } else if (id === "reglage" || id === "perso") {
                f.lire();
            } else if (id === "parcourir") {
                try { f.entrees = JSON.parse(sortie); } catch (x) { f.entrees = []; }
            } else if (id === "restaurer") {
                try { const r = JSON.parse(sortie); if (r.chemin) { f.rmessage = "ok"; f.rcopie = r.chemin.substring(r.chemin.lastIndexOf("/") + 1); f.rdossier = r.chemin.substring(0, r.chemin.lastIndexOf("/")); } else f.rmessage = "erreur"; } catch (x) { f.rmessage = "erreur"; }
            }
        }
    }
    property string rdossier: ""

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
    function libelleGroupe(id) {
        return id === "caches" ? t("App caches", "Caches des applis", "アプリのキャッシュ")
             : id === "corbeille" ? t("Trash", "Corbeille", "ごみ箱")
             : id === "jeux" ? t("Downloaded games (Steam, Heroic)", "Jeux téléchargés (Steam, Heroic)", "ダウンロード済みゲーム（Steam、Heroic）")
             : t("Containers and installed apps", "Conteneurs et applis installées", "コンテナーとインストール済みアプリ");
    }
    function detailGroupe(id) {
        return id === "caches" ? t("Temporary files that apps rebuild by themselves.", "Des fichiers temporaires que les applis refont toutes seules.", "アプリが自動で作り直す一時ファイルです。")
             : id === "corbeille" ? t("What you already threw away.", "Ce que tu as déjà jeté.", "すでに捨てたファイルです。")
             : id === "jeux" ? t("Games download again. Your saved games are still copied.", "Les jeux se retéléchargent. Tes parties sauvegardées, elles, sont bien copiées.", "ゲームは再ダウンロードできます。セーブデータはコピーされます。")
             : t("Big and easy to download again.", "Gros, et faciles à retélécharger.", "サイズが大きく、再ダウンロードできます。");
    }

    ScrollView {
        anchors.fill: parent; contentWidth: availableWidth; clip: true
        ColumnLayout {
            width: f.width - 64; x: 32; spacing: 14
            Item { Layout.preferredHeight: 18 }
            RowLayout { spacing: 14; Layout.fillWidth: true
                IconImage { name: "tippos-sauvegarde"; sourceSize: Qt.size(112, 112); Layout.preferredWidth: 52; Layout.preferredHeight: 52 }
                Text { text: f.title; color: f.pal.texte; font.pixelSize: 28; font.weight: Font.Bold; Layout.fillWidth: true }
            }
            Doux { text: f.t("Plug in an external disk and click once. You can then get back any file as it was. Nothing on the disk is erased or formatted.",
                "Branche un disque externe et clique une fois. Tu pourras ensuite retrouver n'importe quel fichier d'avant. Rien n'est effacé ni formaté sur le disque.",
                "外付けディスクを接続して1回クリックするだけ。以前のファイルをいつでも取り戻せます。ディスクの中身が消えたり初期化されたりすることはありません。") }

            // ---- disque ----
            Etiquette { text: f.t("Backup disk", "Disque de sauvegarde", "バックアップ用ディスク") }
            Carte { pal: f.pal; Layout.fillWidth: true; implicitHeight: dk.implicitHeight + 36
                ColumnLayout { id: dk; anchors { fill: parent; margins: 18 } spacing: 10
                    Doux { visible: f.disques.length === 0
                        text: f.message === "debranche" ? f.t("The disk was unplugged. Plug it back in and the backup will pick up where it stopped.", "Le disque a été débranché. Rebranche-le : la sauvegarde reprendra où elle s'était arrêtée.", "ディスクが外されました。もう一度接続すると、中断したところから再開します。")
                            : f.t("No external disk found. Plug in a hard drive or a USB stick (only external disks are shown, never the one your system runs on).", "Aucun disque externe trouvé. Branche un disque dur ou une clé USB (seuls les disques externes sont proposés, jamais celui du système).", "外付けディスクが見つかりません。ハードディスクや USB メモリーを接続してください（システムのディスクは表示されません）。") }
                    Repeater { model: f.disques
                        delegate: Rectangle { id: ligne
                            required property var modelData
                            readonly property bool sel: f.choisi === modelData.montage
                            Layout.fillWidth: true; implicitHeight: lc.implicitHeight + 24; radius: 14
                            color: sel ? Qt.alpha(f.pal.accent, .14) : Qt.alpha(f.pal.texte, .05)
                            border { width: sel ? 2 : 1; color: sel ? f.pal.accent : Qt.alpha(f.pal.texte, .10) }
                            opacity: modelData.utilisable ? 1 : .6
                            MouseArea { anchors.fill: parent; enabled: ligne.modelData.utilisable && !f.en_cours; onClicked: f.choisi = ligne.modelData.montage }
                            ColumnLayout { id: lc; anchors { fill: parent; margins: 12 } spacing: 2
                                Text { text: ligne.modelData.nom; color: f.pal.texte; font.pixelSize: 16; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text { Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 13
                                    color: ligne.modelData.utilisable ? Qt.alpha(f.pal.texte, .72) : f.pal.alerte
                                    text: ligne.modelData.raison === "plein" ? f.t("Almost full (%1 free).", "Presque plein (%1 libres).", "ほぼいっぱいです（空き %1）。").arg(f.taille(ligne.modelData.libre))
                                        : ligne.modelData.raison === "lecture-seule" ? f.t("Read-only: nothing can be saved here.", "En lecture seule : on ne peut rien y enregistrer.", "読み取り専用のため、保存できません。")
                                        : f.t("%1 free of %2 · %3", "%1 libres sur %2 · %3", "空き %1 / %2 · %3").arg(f.taille(ligne.modelData.libre)).arg(f.taille(ligne.modelData.total)).arg(ligne.modelData.format) }
                            }
                        }
                    }
                    Doux { visible: f.mode === "versions" && f.disqueChoisi !== null; font.pixelSize: 13
                        text: f.t("This disk format (exFAT or FAT) cannot share files between dates. It keeps the latest copy, plus the older versions of files you changed or deleted.", "Ce format de disque (exFAT ou FAT) ne peut pas partager les fichiers entre les dates. Il garde la dernière copie, et à part les anciennes versions des fichiers que tu as changés ou supprimés.", "このディスクの形式（exFAT または FAT）では、日付ごとにファイルを共有できません。最新のコピーと、変更・削除したファイルの古い版を保存します。") }
                }
            }

            // ---- sauvegarder ----
            Etiquette { text: f.t("Back up", "Sauvegarder", "バックアップ") }
            Carte { pal: f.pal; Layout.fillWidth: true; implicitHeight: sv.implicitHeight + 36
                border.color: f.ancienne && !f.en_cours ? f.pal.alerte : Qt.alpha(f.pal.texte, .10)
                ColumnLayout { id: sv; anchors { fill: parent; margins: 18 } spacing: 10
                    Text { Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 16; font.weight: Font.DemiBold; color: f.ancienne ? f.pal.alerte : f.pal.texte
                        text: f.t("Last backup: ", "Dernière sauvegarde : ", "前回のバックアップ：") + f.ilYA(f.dernier.jours) }
                    Doux { visible: f.ancienne && !f.en_cours; text: f.t("It has been a while. Plug in your backup disk.", "Ça fait un moment. Branche ton disque de sauvegarde.", "しばらく経ちました。バックアップ用ディスクを接続してください。") }
                    Text { Layout.fillWidth: true; wrapMode: Text.Wrap; font.weight: Font.DemiBold; visible: !f.en_cours && f.message !== ""
                        color: f.message === "ok" || f.message === "arretee" ? f.pal.ok : f.pal.alerte
                        text: f.message === "ok" ? f.t("Done. All your files are saved.", "C'est fait. Tous tes fichiers sont sauvegardés.", "完了しました。すべてのファイルを保存しました。")
                            : f.message === "reserves" ? f.t("Done, except %1 files that could not be read or copied. Everything else is saved.", "C'est fait, sauf %1 fichiers qui n'ont pas pu être lus ou copiés. Tout le reste est sauvegardé.", "完了しました。ただし %1 個のファイルは読み取りまたはコピーできませんでした。それ以外はすべて保存されています。").arg(f.nbReserves)
                            : f.message === "plein" ? f.t("The disk is full. Your last good backup is untouched. Free some space or use a bigger disk.", "Le disque est plein. Ta dernière bonne sauvegarde n'a pas bougé. Libère de la place ou prends un disque plus grand.", "ディスクがいっぱいです。前回の正常なバックアップはそのままです。空きを作るか、大きなディスクを使ってください。")
                            : f.message === "debranche" ? f.t("The disk is not there. Plug it in and try again. Your last good backup is untouched.", "Le disque n'est pas là. Branche-le et réessaie. Ta dernière bonne sauvegarde n'a pas bougé.", "ディスクが見つかりません。接続してもう一度お試しください。前回の正常なバックアップはそのままです。")
                            : f.message === "arretee" ? f.t("Stopped. Your last good backup is untouched, and the next one picks up from here.", "Arrêtée. Ta dernière bonne sauvegarde n'a pas bougé, et la prochaine reprendra d'ici.", "中断しました。前回の正常なバックアップはそのままで、次回はここから再開します。")
                            : f.message === "occupe" ? f.t("A backup is already running.", "Une sauvegarde est déjà en cours.", "すでにバックアップを実行中です。")
                            : f.t("That didn't work. Your last good backup is untouched. Try again in a moment.", "Ça n'a pas marché. Ta dernière bonne sauvegarde n'a pas bougé. Réessaie dans un instant.", "うまくいきませんでした。前回の正常なバックアップはそのままです。しばらくしてからもう一度お試しください。") }
                    ColumnLayout { visible: f.en_cours; Layout.fillWidth: true; spacing: 8
                        Text { Layout.fillWidth: true; color: f.pal.texte; font.weight: Font.DemiBold
                            text: f.pct >= 0 ? f.t("Copying… %1 %", "Copie en cours… %1 %", "コピー中… %1 %").arg(Math.round(f.pct)) : f.t("Getting ready…", "Préparation…", "準備中…") }
                        Barre { Layout.fillWidth: true; indeterminate: f.pct < 0; value: Math.max(0, f.pct) / 100 }
                        Doux { font.pixelSize: 13; text: f.t("You can stop at any time. Your last complete backup is never touched.", "Tu peux arrêter à tout moment. Ta dernière sauvegarde complète n'est jamais touchée.", "いつでも中断できます。前回の完全なバックアップには一切手を加えません。") }
                    }
                    RowLayout { spacing: 10
                        Bouton { pal: f.pal; principal: true; enabled: f.choisi !== "" && !f.en_cours
                            text: f.en_cours ? f.t("Backing up…", "Sauvegarde en cours…", "バックアップ中…") : f.t("Back up now", "Sauvegarder maintenant", "今すぐバックアップ"); onClicked: f.sauver() }
                        Bouton { pal: f.pal; visible: f.en_cours; enabled: !f.arret; text: f.arret ? f.t("Stopping…", "Arrêt en cours…", "中断しています…") : f.t("Stop", "Arrêter", "中断"); onClicked: f.arreter() }
                    }
                    RowLayout { Layout.fillWidth: true; spacing: 12
                        Text { Layout.fillWidth: true; wrapMode: Text.Wrap; color: f.pal.texte; font.weight: Font.DemiBold
                            text: f.t("Back up by itself, once a day, when the disk is plugged in", "Sauvegarder toute seule, une fois par jour, quand le disque est branché", "ディスクを接続したとき、1日1回自動でバックアップ") }
                        Interrupteur { pal: f.pal; checked: f.auto; onToggled: f.regler(checked) }
                    }
                    Doux { font.pixelSize: 13; text: f.t("It runs quietly in the background. You only get a message if something goes wrong, or if your last backup is more than 14 days old.", "Elle travaille discrètement en arrière-plan. Tu n'as un message que si quelque chose ne va pas, ou si ta dernière sauvegarde a plus de 14 jours.", "バックグラウンドで静かに実行されます。問題が起きたときや、前回のバックアップから14日以上経ったときだけお知らせします。") }
                }
            }

            // ---- retrouver ----
            Etiquette { text: f.t("Find your files", "Retrouver tes fichiers", "ファイルを探す") }
            Carte { pal: f.pal; Layout.fillWidth: true; implicitHeight: re.implicitHeight + 36
                ColumnLayout { id: re; anchors { fill: parent; margins: 18 } spacing: 8
                    // liste des dates
                    Doux { visible: f.rid === "" && f.sauvegardes.length === 0; text: f.t("No backup yet. The first one takes the longest.", "Pas encore de sauvegarde. La première est la plus longue.", "まだバックアップがありません。最初の1回がいちばん時間がかかります。") }
                    Repeater { model: f.rid === "" ? f.sauvegardes : []
                        delegate: RowLayout { id: sl
                            required property var modelData
                            Layout.fillWidth: true; spacing: 10
                            ColumnLayout { Layout.fillWidth: true; spacing: 0
                                Text { text: f.dateTexte(sl.modelData.date); color: f.pal.texte; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text { visible: sl.modelData.octets >= 0; color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12
                                    text: f.taille(sl.modelData.octets) + (sl.modelData.reserves > 0 ? " · " + f.t("%1 files not copied", "%1 fichiers non copiés", "%1 個は未コピー").arg(sl.modelData.reserves) : "") }
                            }
                            Bouton { pal: f.pal; visible: sl.modelData.ouvrable; text: f.t("Open", "Ouvrir", "開く"); onClicked: f.ouvrir(sl.modelData.id) }
                            Bouton { pal: f.pal; text: f.t("Restore…", "Restaurer…", "復元…"); onClicked: { f.rdate = sl.modelData.date; f.parcourir(sl.modelData.id, ""); } }
                        }
                    }
                    Doux { visible: f.rid === "" && f.sauvegardes.length > 0; font.pixelSize: 13
                        text: f.t("“Open” shows that day in Files, read only. “Restore…” brings back a file or a folder: it is copied next to the original with the date in its name, and nothing is ever replaced.", "« Ouvrir » montre ce jour-là dans Fichiers, en lecture seule. « Restaurer… » te rend un fichier ou un dossier : il est copié à côté de l'original avec la date dans son nom, et rien n'est jamais remplacé.", "「開く」でその日の状態を「ファイル」で読み取り専用で表示します。「復元…」はファイルやフォルダーを取り戻します。元のファイルの横に日付付きの名前でコピーされ、上書きされることはありません。") }

                    // parcourir une sauvegarde pour restaurer
                    RowLayout { visible: f.rid !== ""; Layout.fillWidth: true; spacing: 10
                        Bouton { pal: f.pal; text: f.rchemin === "" ? f.t("Back", "Retour", "戻る") : f.t("Up", "Dossier parent", "上の階層"); onClicked: { if (f.rchemin === "") { f.rid = ""; f.rmessage = ""; } else f.parcourir(f.rid, f.parent(f.rchemin)); } }
                        Text { Layout.fillWidth: true; wrapMode: Text.Wrap; color: f.pal.texte; font.weight: Font.DemiBold
                            text: f.dateTexte(f.rdate) + "  ›  " + f.t("Home", "Dossier personnel", "ホーム") + (f.rchemin !== "" ? " / " + f.rchemin.split("/").join(" / ") : "") }
                    }
                    Text { visible: f.rid !== "" && f.rmessage === "ok"; Layout.fillWidth: true; wrapMode: Text.Wrap; color: f.pal.ok; font.weight: Font.DemiBold
                        text: f.t("Restored next to the original as “%1”.", "Restauré à côté de l'original sous le nom « %1 ».", "元の場所の横に「%1」として復元しました。").arg(f.rcopie) }
                    Bouton { pal: f.pal; visible: f.rid !== "" && f.rmessage === "ok" && f.rdossier !== ""; text: f.t("Show it", "Voir le fichier", "表示する"); onClicked: Systeme.detacher(["xdg-open", f.rdossier]) }
                    Text { visible: f.rid !== "" && f.rmessage === "erreur"; Layout.fillWidth: true; wrapMode: Text.Wrap; color: f.pal.alerte; font.weight: Font.DemiBold
                        text: f.t("That didn't work. Nothing was changed.", "Ça n'a pas marché. Rien n'a été modifié.", "うまくいきませんでした。何も変更されていません。") }
                    Doux { visible: f.rid !== "" && f.entrees.length === 0; text: f.t("This folder is empty.", "Ce dossier est vide.", "このフォルダーは空です。") }
                    Repeater { model: f.rid !== "" ? f.entrees : []
                        delegate: RowLayout { id: el
                            required property var modelData
                            Layout.fillWidth: true; spacing: 10
                            Text { text: el.modelData.type === "dossier" ? "▸" : "·"; color: Qt.alpha(f.pal.texte, .62); Layout.preferredWidth: 14 }
                            Text { text: el.modelData.nom; color: f.pal.texte; Layout.fillWidth: true; elide: Text.ElideMiddle
                                font.weight: el.modelData.type === "dossier" ? Font.DemiBold : Font.Normal
                                MouseArea { anchors.fill: parent; enabled: el.modelData.type === "dossier"; cursorShape: Qt.PointingHandCursor; onClicked: f.parcourir(f.rid, f.joindre(f.rchemin, el.modelData.nom)) } }
                            Text { visible: el.modelData.type === "fichier"; text: f.taille(el.modelData.taille); color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12 }
                            Bouton { pal: f.pal; text: f.t("Restore", "Restaurer", "復元"); onClicked: f.restaurer(f.joindre(f.rchemin, el.modelData.nom)) }
                        }
                    }
                }
            }

            // ---- exclusions ----
            Etiquette { text: f.t("Not copied", "Ce qui n'est pas copié", "コピーしないもの") }
            Carte { pal: f.pal; Layout.fillWidth: true; implicitHeight: ex.implicitHeight + 36
                ColumnLayout { id: ex; anchors { fill: parent; margins: 18 } spacing: 10
                    Doux { text: f.t("To save room and time, these are left out. Switch on what you do not want copied.", "Pour gagner de la place et du temps, on laisse ça de côté. Active ce que tu ne veux pas copier.", "容量と時間を節約するため、次のものはコピーしません。コピーしたくないものをオンにしてください。") }
                    Repeater { model: f.groupes
                        delegate: RowLayout { id: gl
                            required property var modelData
                            Layout.fillWidth: true; spacing: 12
                            ColumnLayout { Layout.fillWidth: true; spacing: 0
                                Text { text: f.libelleGroupe(gl.modelData.id); color: f.pal.texte; font.weight: Font.DemiBold; Layout.fillWidth: true; wrapMode: Text.Wrap }
                                Text { text: f.detailGroupe(gl.modelData.id); color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12; Layout.fillWidth: true; wrapMode: Text.Wrap }
                            }
                            Interrupteur { pal: f.pal; checked: gl.modelData.actif; onToggled: f.groupe(gl.modelData.id, checked) }
                        }
                    }
                    Text { text: f.t("Other folders you leave out", "Autres dossiers que tu laisses de côté", "ほかにコピーしないフォルダー"); color: f.pal.texte; font.weight: Font.DemiBold; Layout.fillWidth: true; Layout.topMargin: 6; wrapMode: Text.Wrap }
                    Repeater { model: f.perso
                        delegate: RowLayout { id: pl
                            required property var modelData
                            Layout.fillWidth: true; spacing: 10
                            Text { text: pl.modelData; color: f.pal.texte; Layout.fillWidth: true; elide: Text.ElideMiddle }
                            Bouton { pal: f.pal; text: f.t("Remove", "Retirer", "削除"); onClicked: f.retirer(pl.modelData) }
                        }
                    }
                    RowLayout { Layout.fillWidth: true; spacing: 10
                        TextField { id: champ; Layout.fillWidth: true; implicitHeight: 42; color: f.pal.texte; selectByMouse: true; leftPadding: 16; rightPadding: 16
                            placeholderText: f.t("Folder name, for example Videos/Holidays", "Nom du dossier, par exemple Vidéos/Vacances", "フォルダー名（例：ビデオ/休暇）"); placeholderTextColor: Qt.alpha(f.pal.texte, .45)
                            background: Rectangle { radius: 21; color: Qt.alpha(f.pal.texte, .07); border { width: champ.activeFocus ? 2 : 1; color: champ.activeFocus ? Qt.alpha(f.pal.accent, .8) : Qt.alpha(f.pal.texte, .12) } }
                            onAccepted: { f.ajouter(text); text = ""; } }
                        Bouton { pal: f.pal; text: f.t("Add", "Ajouter", "追加"); onClicked: { f.ajouter(champ.text); champ.text = ""; } }
                    }
                }
            }

            // ---- à savoir ----
            Etiquette { text: f.t("Good to know", "À savoir", "知っておくこと") }
            Carte { pal: f.pal; Layout.fillWidth: true; implicitHeight: sa.implicitHeight + 36
                ColumnLayout { id: sa; anchors { fill: parent; margins: 18 } spacing: 10
                    Doux { text: f.t("A disk that stays plugged in all the time does not protect you from theft or fire. Unplug it now and then and keep it somewhere else.", "Un disque branché en permanence ne te protège ni du vol ni du feu. Débranche-le de temps en temps et range-le ailleurs.", "常時接続したままのディスクは、盗難や火災からは守ってくれません。ときどき取り外して、別の場所に保管してください。") }
                    Doux { text: f.t("The backup is not encrypted: anyone who holds the disk can read your files. Keep it in a safe place.", "La sauvegarde n'est pas chiffrée : quiconque a le disque peut lire tes fichiers. Garde-le en lieu sûr.", "バックアップは暗号化されていません。ディスクを手にした人は誰でもファイルを読めます。安全な場所に保管してください。") }
                    Doux { text: f.t("When the disk gets full, only the oldest backups are removed, and always keeping the 3 latest, one per week and one per month.", "Quand le disque est plein, seules les plus anciennes sauvegardes sont retirées, en gardant toujours les 3 dernières, une par semaine et une par mois.", "ディスクがいっぱいになったときは、古いバックアップだけを削除します。最新の3つ、毎週1つ、毎月1つは必ず残します。") }
                }
            }
            Item { Layout.preferredHeight: 18 }
        }
    }
}

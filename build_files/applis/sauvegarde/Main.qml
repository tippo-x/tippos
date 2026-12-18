import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtQuick.Controls.impl

ApplicationWindow {
    id: f
    readonly property var fenetre: f
    visible: true
    width: 760; height: 800; minimumWidth: 560; minimumHeight: 560
    title: t("Backup", "Sauvegarde", "バックアップ")
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window, ok: systeme.window.hslLightness < .5 ? "#3ddc97" : "#0b7a4b", alerte: systeme.window.hslLightness < .5 ? "#ff7b7b" : "#c22f2f", attention: systeme.window.hslLightness < .5 ? "#ffb454" : "#955400", neutre: systeme.window.hslLightness < .5 ? "#8fadff" : "#3b5be0" })
    color: "transparent"; background: Rectangle { color: Qt.alpha(systeme.window, .80) }      // jamais dans color : Qt y oublie de doser la teinte, et la page devenait plus claire que la barre de titre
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
    property bool lecture: false                  // dossier en train d'être lu
    property var vus: ({})                        // premières réponses reçues : rien ne s'affiche avant, pour ne pas annoncer « aucune sauvegarde » à tort
    readonly property bool pret: demo !== "" || (!!vus.etat && !!vus.disques && !!vus.liste)
    property bool lent: false
    Timer { interval: 400; running: !f.pret; onTriggered: f.lent = true }
    property bool toutes: false                   // toutes les sauvegardes, ou seulement les plus récentes

    function lire() { if (demo) return; Systeme.executer("etat", [outil, "etat"]); Systeme.executer("disques", [outil, "disques"]); Systeme.executer("liste", [outil, "liste"]); }
    // Relu toutes les 4 secondes : une liste inchangée n'est pas redessinée, le clavier et les bulles restent en place
    property bool rafraichir: false
    function garder(nom, v) { if (rafraichir || JSON.stringify(f[nom]) !== JSON.stringify(v)) f[nom] = v; }
    function sauver() { message = ""; en_cours = true; pct = -1; Systeme.executer("sauvegarder", [outil, "sauvegarder"].concat(choisi !== "" ? ["--disque", choisi] : [])); suivi.start(); }
    property bool arret: false           // le disque finit ce qu'il écrivait : cela peut prendre quelques secondes
    onEn_coursChanged: arret = false
    function arreter() { arret = true; Systeme.executer("arreter", [outil, "arreter"]); }
    function regler(oui) { auto = oui; if (!demo) Systeme.executer("reglage", [outil, "auto", oui ? "oui" : "non"]); }
    function groupe(id, oui) { if (!demo) Systeme.executer("reglage", [outil, "groupe", id, oui ? "oui" : "non"]); }
    function ajouter(p) { if (p.trim() !== "" && !demo) Systeme.executer("perso", [outil, "perso", "ajouter", p.trim()]); }
    function retirer(p) { if (!demo) Systeme.executer("perso", [outil, "perso", "retirer", p]); }
    function ouvrir(id) { Systeme.executer("ouvrir", [outil, "ouvrir", id]); }
    function parcourir(id, rel) { rid = id; rchemin = rel; rmessage = ""; lecture = !demo; if (!demo) Systeme.executer("parcourir", [outil, "parcourir", id, rel]); }
    function restaurer(rel) { rmessage = "attente"; Systeme.executer("restaurer", [outil, "restaurer", rid, rel]); }
    function web(u) { Qt.openUrlExternally(u); }
    function joindre(a, b) { return a === "" ? b : a + "/" + b; }
    function parent(p) { const i = p.lastIndexOf("/"); return i < 0 ? "" : p.substring(0, i); }
    function jourTexte(iso) {
        const d = new Date(iso), an = d.getFullYear() !== new Date().getFullYear();
        const s = l === 2 ? d.toLocaleDateString(Qt.locale(), (an ? "yyyy年" : "") + "M月d日（ddd）") : l === 1 ? d.toLocaleDateString(Qt.locale(), "dddd d MMMM" + (an ? " yyyy" : ""))
            : d.toLocaleDateString(Qt.locale("en_US"), "dddd, MMMM d" + (an ? ", yyyy" : ""));
        return s.charAt(0).toUpperCase() + s.slice(1) + t(" at ", " à ", " ") + d.toLocaleTimeString(Qt.locale(), Locale.ShortFormat);
    }
    function leJour(iso) { const s = jourTexte(iso); return "le " + s.charAt(0).toLowerCase() + s.slice(1); }
    function format(x) { return ({ exfat: "exFAT", vfat: "FAT", ntfs: "NTFS", ntfs3: "NTFS", fuseblk: "NTFS", btrfs: "Btrfs" })[x] ?? x; }
    function taille(o) {
        if (o < 0) return "";
        if (o >= 1e12) return Number(o / 1e12 >= 10 ? Math.round(o / 1e12) : (o / 1e12).toFixed(1)).toLocaleString(Qt.locale(), "f", o / 1e12 >= 10 || o / 1e12 % 1 < .05 ? 0 : 1) + t(" TB", " To", " TB");
        if (o >= 1e9) return Number(o / 1e9 >= 10 ? Math.round(o / 1e9) : (o / 1e9).toFixed(1)).toLocaleString(Qt.locale(), "f", o / 1e9 >= 10 || o / 1e9 % 1 < .05 ? 0 : 1) + t(" GB", " Go", " GB");
        if (o >= 1e6) return Math.round(o / 1e6) + t(" MB", " Mo", " MB");
        return Math.max(1, Math.round(o / 1e3)) + t(" kB", " ko", " kB");
    }
    function ilYA(j) {
        if (j === null || j === undefined) return t("Never", "Jamais", "まだありません");
        if (j <= 0) return t("Today", "Aujourd’hui", "今日");
        if (j === 1) return t("Yesterday", "Hier", "昨日");
        return t("%1 days ago", "Il y a %1 jours", "%1日前").arg(j);
    }
    function dernierTexte() { const j = ilYA(dernier.jours); return t("Last backup: ", "Dernière sauvegarde : ", "前回のバックアップ：") + (l === 2 ? j : j.charAt(0).toLowerCase() + j.slice(1)); }
    // Tout l'écran tient dans cette phrase : ce qui se passe, ou ce qui manque
    readonly property var etat: {
        const bon = t("Your last good backup is untouched.", "Ta dernière bonne sauvegarde n’a pas bougé.", "前回の正常なバックアップはそのままです。") + (l === 2 ? "" : " ");
        const serre = disqueChoisi === null || disqueChoisi.libre < disqueChoisi.total * .05;
        const m = message !== "" ? message : dernier.statut === "plein" ? (serre ? "plein" : "erreur") : dernier.statut === "erreur" ? "erreur" : "";
        const jamais = dernier.jours === null || dernier.jours === undefined;
        if (en_cours) return { g: "", c: pal.neutre, titre: pct >= 0 ? t("Copying… %1 %", "Copie en cours… %1 %", "コピー中… %1 %").arg(Math.round(pct)) : t("Getting ready…", "Préparation…", "準備中…"),
            detail: t("Stop whenever you like: your last backup stays intact.", "Arrête quand tu veux : la dernière sauvegarde reste intacte.", "いつでも中断できます。前回のバックアップはそのままです。") };
        if (m === "ok") return { g: "coche", c: pal.ok, titre: t("Everything is saved", "Tout est sauvegardé", "すべて保存されています"), detail: t("Done just now.", "C’est fait, à l’instant.", "たった今、完了しました。") };
        if (m === "reserves") return { g: "alerte", c: pal.attention, titre: t("Saved, except %1 files", "Sauvegardé, sauf %1 fichiers", "%1 個を除いて保存しました").arg(nbReserves),
            detail: t("They could not be read or copied. Everything else is saved.", "Ils n’ont pas pu être lus ou copiés. Tout le reste est sauvegardé.", "読み取りまたはコピーできませんでした。それ以外はすべて保存されています。") };
        if (m === "plein") return { g: "alerte", c: pal.alerte, titre: t("The disk is full", "Le disque est plein", "ディスクがいっぱいです"),
            detail: bon + t("Free some space or use a bigger disk.", "Libère de la place ou prends un disque plus grand.", "空きを作るか、大きなディスクを使ってください。") };
        if (m === "debranche") return { g: "alerte", c: pal.alerte, titre: t("The disk is unplugged", "Le disque est débranché", "ディスクが外されています"),
            detail: t("Plug it back in: the backup picks up where it stopped. ", "Rebranche-le : la sauvegarde reprendra où elle s’était arrêtée. ", "もう一度接続すると、中断したところから再開します。") + bon };
        if (m === "arretee") return { g: "horloge", c: pal.attention, titre: t("Backup stopped", "Sauvegarde arrêtée", "バックアップを中断しました"), detail: bon + t("The next one picks up from here.", "La prochaine reprendra d’ici.", "次回はここから再開します。") };
        if (m === "occupe") return { g: "horloge", c: pal.neutre, titre: t("A backup is already running", "Une sauvegarde est déjà en cours", "すでにバックアップを実行中です"), detail: t("Try again in a moment.", "Réessaie dans un instant.", "しばらくしてからもう一度お試しください。") };
        if (m === "erreur") return { g: "alerte", c: pal.alerte, titre: t("The backup didn’t work", "La sauvegarde n’a pas marché", "バックアップできませんでした"), detail: bon + t("Try again in a moment.", "Réessaie dans un instant.", "しばらくしてからもう一度お試しください。") };
        if (jamais) return { g: "disque", c: pal.neutre, titre: t("No backup yet", "Pas encore de sauvegarde", "まだバックアップがありません"),
            detail: choisi === "" ? t("Plug in an external disk to start.", "Branche un disque externe pour commencer.", "外付けディスクを接続して始めましょう。") : t("Your disk is ready. The first backup takes the longest.", "Ton disque est prêt. La première est la plus longue.", "ディスクの準備ができました。最初の1回がいちばん時間がかかります。") };
        if (ancienne) return { g: "alerte", c: pal.attention, titre: t("It has been a while", "Ça fait un moment", "しばらく経ちました"), detail: dernierTexte() + t(". ", ". ", "。") + (choisi === "" ? t("Plug in your backup disk.", "Branche ton disque de sauvegarde.", "バックアップ用ディスクを接続してください。") : "") };
        return { g: "coche", c: pal.ok, titre: t("All is well", "Tout va bien", "問題ありません"), detail: dernierTexte() + (dernier.reserves > 0 ? t(", except %1 files", ", sauf %1 fichiers", "（%1 個を除く）").arg(dernier.reserves) : "") + (choisi === "" ? t(" · disk not plugged in", " · disque non branché", "・ディスク未接続") : "") };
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
        toutes = false;
        if (c === "aucun") { disques = []; choisi = ""; dernier = { jours: 3, statut: "ok", reserves: 0 }; }
        else if (c === "premiere") { dernier = { jours: null, statut: "", reserves: 0 }; sauvegardes = []; mode = ""; disques = [un, deux]; }
        else if (c === "progression") { en_cours = true; pct = 42; }
        else if (c === "ancienne") { disques = []; choisi = ""; dernier = { jours: 21, statut: "ok", reserves: 0 }; }
        else if (c === "plein") { message = "plein"; disques = [Object.assign({}, un, { libre: 1.2e9 }), deux, trois]; dernier = { jours: 2, statut: "plein", reserves: 0 }; }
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
            Qt.callLater(() => { if (!f.pret && !f.vus[id]) { const x = Object.assign({}, f.vus); x[id] = true; f.vus = x; } });
            if (id === "etat") {
                try { const e = JSON.parse(sortie); f.garder("dernier", e.dernier); f.auto = e.auto; f.garder("groupes", e.groupes); f.garder("perso", e.perso); f.rafraichir = false; f.mode = e.disque ? e.disque.mode : "";
                    if (e.disque && f.choisi === "") f.choisi = e.disque.montage; } catch (x) {}
            } else if (id === "disques") {
                try { f.garder("disques", JSON.parse(sortie)); let ok = false; for (const d of f.disques) if (d.montage === f.choisi) ok = true;
                    if (!ok) f.choisi = ""; if (f.choisi === "") { for (const d of f.disques) if (d.utilisable) { f.choisi = d.montage; break; } } } catch (x) {}
            } else if (id === "liste") {
                try { f.garder("sauvegardes", JSON.parse(sortie).reverse()); } catch (x) {}
            } else if (id === "avancement") {
                try { const a = JSON.parse(sortie); f.pct = a.pct; } catch (x) {}
            } else if (id === "sauvegarder") {
                suivi.stop(); f.en_cours = false;
                let r = {}; try { r = JSON.parse(sortie); } catch (x) {}
                f.nbReserves = r.reserves ? r.reserves.length : 0;
                f.message = code === 0 ? (f.nbReserves > 0 ? "reserves" : "ok") : code === 3 ? "debranche" : code === 4 ? "plein" : code === 5 ? "arretee" : code === 6 ? "occupe" : "erreur";
                f.lire();
            } else if (id === "reglage" || id === "perso") {
                f.rafraichir = true;
                f.lire();
            } else if (id === "parcourir") {
                try { f.entrees = JSON.parse(sortie); } catch (x) { f.entrees = []; }
                f.lecture = false;
            } else if (id === "restaurer") {
                try { const r = JSON.parse(sortie); if (r.chemin) { f.rmessage = "ok"; f.rcopie = r.chemin.substring(r.chemin.lastIndexOf("/") + 1); f.rdossier = r.chemin.substring(0, r.chemin.lastIndexOf("/")); } else f.rmessage = "erreur"; } catch (x) { f.rmessage = "erreur"; }
            }
        }
    }
    property string rdossier: ""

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

    function dessinGroupe(id) { return id === "caches" ? "memoire" : id === "corbeille" ? "corbeille" : id === "jeux" ? "manette" : "puce"; }

    Defilement {
        anchors.fill: parent; pal: f.pal; visible: f.rid === ""
        EnTete { width: parent.width; pal: f.pal; icone: "tippos-sauvegarde"; titre: f.title; phrase: f.t("Get back any file as it was.", "Retrouve n’importe quel fichier d’avant.", "以前のファイルをいつでも取り戻せます。") }
        Attente { pal: f.pal; taille: 28; visible: f.lent && !f.pret; anchors.horizontalCenter: parent.horizontalCenter }
        Column { width: parent.width; spacing: 10; opacity: f.pret ? 1 : 0; enabled: f.pret
            Behavior on opacity { NumberAnimation { duration: Systeme.entree } }
            Item { width: 1; height: 2 }

            Groupe { pal: f.pal; width: parent.width
                Etat { pal: f.pal; glyphe: f.etat.g; teinte: f.etat.c; titre: f.etat.titre; detail: f.etat.detail; attente: f.en_cours; pct: f.pct
                    Bouton { pal: f.pal; visible: !f.en_cours; principal: true; enabled: f.choisi !== ""; text: f.t("Back up now", "Sauvegarder", "今すぐバックアップ"); onClicked: f.sauver() }
                    Bouton { pal: f.pal; visible: f.en_cours; enabled: !f.arret; text: f.arret ? f.t("Stopping…", "Arrêt…", "中断しています…") : f.t("Stop", "Arrêter", "中断"); onClicked: f.arreter() }
                }
                Ligne { id: lauto; pal: f.pal; titre: f.t("Automatic backup", "Sauvegarde automatique", "自動バックアップ"); detail: f.t("Once a day, when the disk is plugged in", "Une fois par jour, quand le disque est branché", "ディスクを接続したとき、1日1回")
                    info: f.t("It runs quietly in the background. You only get a message if something goes wrong, or if your last backup is more than 14 days old.", "Elle travaille discrètement en arrière-plan. Tu n’as un message que si quelque chose ne va pas, ou si ta dernière sauvegarde a plus de 14 jours.", "バックグラウンドで静かに実行されます。問題が起きたときや、前回のバックアップから14日以上経ったときだけお知らせします。")
                    Interrupteur { pal: f.pal; checked: f.auto; onToggled: f.regler(checked); Accessible.name: lauto.titre } }
            }

            Intertitre { pal: f.pal; text: f.t("Backup disk", "Disque de sauvegarde", "バックアップ用ディスク") }
            Groupe { pal: f.pal; width: parent.width
                Ligne { pal: f.pal; visible: f.disques.length === 0; glyphe: "usb"; teinte: "nuit"; titre: f.t("No disk plugged in", "Aucun disque branché", "ディスクが接続されていません")
                    detail: f.t("Plug in a hard drive or a USB stick.", "Branche un disque dur ou une clé USB.", "ハードディスクか USB メモリーを接続してください。")
                    info: f.t("Only external disks are shown, never the one your system runs on.", "Seuls les disques externes sont proposés, jamais celui du système.", "外付けディスクだけが表示されます。システムのディスクは表示されません。") }
                Repeater { model: f.disques
                    Ligne { id: ld
                        required property var modelData
                        readonly property bool sel: f.choisi === modelData.montage
                        readonly property bool serre: modelData.raison === "plein" || modelData.libre < modelData.total * .05
                        pal: f.pal; glyphe: "disque"; teinte: modelData.utilisable ? "orange" : "gris"; titre: modelData.nom; valeur: f.format(modelData.format)
                        cliquable: modelData.utilisable && !f.en_cours; onClic: f.choisi = modelData.montage
                        Accessible.role: Accessible.RadioButton; Accessible.checkable: true; Accessible.checked: sel
                        couleurDetail: modelData.utilisable && !serre ? Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .62 : .78) : f.pal.alerte
                        detail: modelData.raison === "plein" ? f.t("Full: only %1 left", "Plein : il ne reste que %1", "いっぱいです（残り %1）").arg(f.taille(modelData.libre))
                            : modelData.raison === "lecture-seule" ? f.t("Read-only: nothing can be saved here", "En lecture seule : on ne peut rien y enregistrer", "読み取り専用のため、保存できません")
                            : serre ? f.t("Almost full: only %1 left", "Presque plein : il ne reste que %1", "ほぼいっぱいです（残り %1）").arg(f.taille(modelData.libre))
                            : f.t("%1 free of %2", "%1 libres sur %2", "空き %1 / %2").arg(f.taille(modelData.libre)).arg(f.taille(modelData.total))
                        Rectangle { width: 24; height: 24; radius: 12; opacity: ld.modelData.utilisable ? 1 : 0; color: "transparent"; border { width: ld.sel ? 0 : 2; color: Qt.alpha(f.pal.texte, .34) }
                            gradient: ld.sel ? bleu : null
                            Gradient { id: bleu; GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
                            IconImage { anchors.centerIn: parent; visible: ld.sel; width: 15; height: 15; source: "glyphes/coche.svg"; sourceSize: Qt.size(30, 30) } }
                    }
                }
            }
            Note { text: f.mode === "versions" && f.disqueChoisi !== null
                ? f.t("Nothing on the disk is erased. In exFAT or FAT, it keeps the latest copy, plus the older versions of files you changed or deleted.", "Rien n’est effacé sur le disque. En exFAT ou FAT, il garde la dernière copie, et à part les anciennes versions des fichiers changés ou supprimés.", "ディスクの中身は消えません。exFAT や FAT では、最新のコピーと、変更・削除したファイルの古い版を保存します。")
                : f.t("Nothing on the disk is erased or formatted.", "Rien n’est effacé ni formaté sur le disque.", "ディスクの中身が消えたり、初期化されたりすることはありません。") }

            Intertitre { pal: f.pal; text: f.t("Find your files", "Retrouver tes fichiers", "ファイルを探す") }
            Groupe { pal: f.pal; width: parent.width
                Ligne { pal: f.pal; visible: f.sauvegardes.length === 0; glyphe: "horloge"; teinte: "nuit"; titre: f.t("Nothing to find yet", "Rien à retrouver pour l’instant", "まだ何もありません"); detail: f.t("Your backups will appear here, day by day.", "Tes sauvegardes apparaîtront ici, jour par jour.", "バックアップが日付ごとに表示されます。") }
                Repeater { model: f.toutes || f.sauvegardes.length <= 5 ? f.sauvegardes : f.sauvegardes.slice(0, 4)
                    Ligne { id: ls
                        required property var modelData
                        pal: f.pal; titre: f.jourTexte(modelData.date)
                        detail: [modelData.octets >= 0 ? f.taille(modelData.octets) : "", modelData.reserves > 0 ? f.t("%1 files not copied", "%1 fichiers non copiés", "%1 個は未コピー").arg(modelData.reserves) : ""].filter(x => x).join(" · ")
                        Bouton { pal: f.pal; visible: ls.modelData.ouvrable; text: f.t("Open", "Ouvrir", "開く"); Accessible.name: text + " " + ls.titre; onClicked: f.ouvrir(ls.modelData.id)
                            ToolTip.visible: hovered; ToolTip.delay: 600; ToolTip.text: f.t("Shows that day in Files, read only", "Montre ce jour-là dans Fichiers, en lecture seule", "その日の状態を「ファイル」で表示します（読み取り専用）") }
                        Bouton { pal: f.pal; text: f.t("Restore…", "Restaurer…", "復元…"); Accessible.name: text + " " + ls.titre; onClicked: { page.avant = this; f.rdate = ls.modelData.date; f.entrees = []; f.parcourir(ls.modelData.id, ""); } }
                    }
                }
                Ligne { pal: f.pal; visible: !f.toutes && f.sauvegardes.length > 5; cliquable: true; titre: f.t("Show all backups", "Voir toutes les sauvegardes", "すべてのバックアップを表示"); valeur: f.sauvegardes.length; onClic: f.toutes = true }
            }
            Note { visible: f.sauvegardes.length > 0; text: f.t("A restored file is put next to the original, with the date in its name. Nothing is ever replaced.", "Un fichier restauré se pose à côté de l’original, avec la date dans son nom. Rien n’est jamais remplacé.", "復元したファイルは、日付付きの名前で元のファイルの横に置かれます。上書きされることはありません。") }

            Intertitre { pal: f.pal; text: f.t("Not copied", "Ce qui n’est pas copié", "コピーしないもの") }
            Groupe { pal: f.pal; width: parent.width
                Repeater { model: f.groupes
                    Ligne { id: lg
                        required property var modelData
                        pal: f.pal; glyphe: f.dessinGroupe(modelData.id); teinte: ({ caches: "lagon", corbeille: "gris", jeux: "violet" })[modelData.id] ?? "nuit"
                        titre: f.libelleGroupe(modelData.id); detail: f.detailGroupe(modelData.id)
                        info: f.t("On: it is not copied, to save room and time.", "Activé : ce n’est pas copié, pour gagner de la place et du temps.", "オン：容量と時間を節約するため、コピーしません。")
                        Interrupteur { pal: f.pal; checked: lg.modelData.actif; onToggled: f.groupe(lg.modelData.id, checked); Accessible.name: f.t("Do not copy: ", "Ne pas copier : ", "コピーしない：") + lg.titre }
                    }
                }
            }
            Intertitre { pal: f.pal; text: f.t("Other folders you leave out", "Autres dossiers laissés de côté", "ほかにコピーしないフォルダー") }
            Groupe { pal: f.pal; width: parent.width
                Repeater { model: f.perso
                    Ligne { id: lp
                        required property var modelData
                        pal: f.pal; glyphe: "dossier"; teinte: "bleu"; titre: modelData
                        Bouton { pal: f.pal; text: f.t("Remove", "Retirer", "削除"); Accessible.name: text + " " + lp.titre; onClicked: f.retirer(lp.modelData) }
                    }
                }
                Item { readonly property bool estLigne: true; width: parent.width; height: 64
                    Rectangle { visible: f.perso.length > 0; height: 1; color: Qt.alpha(f.pal.texte, .08); anchors { left: parent.left; right: parent.right; leftMargin: 16; rightMargin: 16 } }
                    TextField { id: champ; anchors { left: parent.left; right: plus.left; leftMargin: 16; rightMargin: 10; verticalCenter: parent.verticalCenter } height: 36; color: f.pal.texte; selectByMouse: true; leftPadding: 16; rightPadding: 16; verticalAlignment: TextInput.AlignVCenter
                        font { pixelSize: 14; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } selectionColor: f.pal.accent; selectedTextColor: "white"
                        placeholderText: f.t("Folder name, for example Videos/Holidays", "Nom du dossier, par exemple Vidéos/Vacances", "フォルダー名（例：ビデオ/休暇）"); placeholderTextColor: Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .64 : .78); Accessible.name: placeholderText
                        background: Rectangle { radius: 18; color: Qt.alpha(f.pal.texte, .07); border { width: champ.activeFocus ? 2 : 1; color: champ.activeFocus ? Qt.alpha(f.pal.accent, .8) : Qt.alpha(f.pal.texte, .12) } }
                        onAccepted: { f.ajouter(text); text = ""; } }
                    Bouton { id: plus; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } pal: f.pal; text: f.t("Add", "Ajouter", "追加"); onClicked: { f.ajouter(champ.text); champ.text = ""; } }
                }
            }

            Intertitre { pal: f.pal; text: f.t("Good to know", "À savoir", "知っておくこと") }
            Groupe { pal: f.pal; width: parent.width
                Ligne { pal: f.pal; glyphe: "maison"; teinte: "orange"; titre: f.t("Keep the disk somewhere else", "Range le disque ailleurs", "ディスクは別の場所に"); detail: f.t("Left plugged in all the time, it does not protect you from theft or fire.", "Branché en permanence, il ne te protège ni du vol ni du feu.", "常時接続したままでは、盗難や火災からは守ってくれません。") }
                Ligne { pal: f.pal; glyphe: "cadenas"; teinte: "rose"; titre: f.t("The backup is not encrypted", "La sauvegarde n’est pas chiffrée", "バックアップは暗号化されていません"); detail: f.t("Anyone who holds the disk can read your files. Keep it in a safe place.", "Quiconque a le disque peut lire tes fichiers. Garde-le en lieu sûr.", "ディスクを手にした人は誰でもファイルを読めます。安全な場所に保管してください。") }
                Ligne { pal: f.pal; glyphe: "horloge"; teinte: "lagon"; titre: f.t("Old backups make room", "Les plus vieilles font de la place", "古いものから空きを作ります"); detail: f.t("When the disk is full, only the oldest ones go. The 3 latest, one per week and one per month always stay.", "Disque plein : seules les plus anciennes partent. Les 3 dernières, une par semaine et une par mois restent toujours.", "いっぱいになると、古いものだけを削除します。最新の3つ、毎週1つ、毎月1つは必ず残します。") }
            }
        }
    }

    Parcourir { id: page; anchors.fill: parent; f: fenetre; visible: f.rid !== "" }

    component Note: Text { x: 4; width: parent.width - 8; wrapMode: Text.Wrap; color: Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .64 : .78); font { pixelSize: 13; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } }
}

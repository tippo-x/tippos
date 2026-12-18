import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

ApplicationWindow {
    id: f
    visible: true
    width: 660; height: 400; minimumWidth: 540; minimumHeight: 400
    title: t("TippOS versions", "Versions de TippOS", "TippOS のバージョン")
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window, ok: systeme.window.hslLightness < .5 ? "#3ddc97" : "#0b7a4b", alerte: systeme.window.hslLightness < .5 ? "#ff7b7b" : "#c22f2f" })
    color: "transparent"; background: Rectangle { color: Qt.alpha(systeme.window, .80) }      // jamais dans color : Qt y oublie de doser la teinte, et la page devenait plus claire que la barre de titre
    font.family: Qt.application.font.family; font.weight: Font.Medium; font.pixelSize: 14

    readonly property int l: Qt.locale().name.startsWith("fr") ? 1 : Qt.locale().name.startsWith("ja") ? 2 : 0
    function t(en, fr, ja) { return l === 1 ? fr : l === 2 ? ja : en; }

    // --demo <cas> --capture <fichier> : montre un état sans toucher au système, et enregistre une image (contrôles de fabrication)
    function arg(n) { const i = Qt.application.arguments.indexOf(n); return i > 0 ? Qt.application.arguments[i + 1] : ""; }
    readonly property string demo: arg("--demo")
    property var e: null                 // dernier état connu (en_cours, attente, avant, retour_prevu)
    property bool occupe: false
    property bool confirmer: false
    property string message: ""          // "", "ajour", "pret", "retour", "reseau", "erreur", "illisible"
    property string fait: ""             // "maj" | "retour" : ce qui vient d'être fait

    // Ce qu'on lit d'abord : la date. Le numéro de fabrication reste en petit.
    function jour(d) { return l === 1 ? d.toLocaleDateString(Qt.locale(), "d MMMM yyyy").replace(/^1 /, "1er ") : l === 2 ? d.toLocaleDateString(Qt.locale(), "yyyy年M月d日") : d.toLocaleDateString(Qt.locale("en_US"), "MMMM d, yyyy"); }
    function quand(v) {                  // date de fabrication, sinon celle écrite dans le numéro ; null si on ne sait pas
        if (!v) return null;
        const d = v.date ? new Date(v.date) : new Date(NaN); if (!isNaN(d)) return d;
        const m = /(20\d\d)(\d\d)(\d\d)/.exec(v.version || ""); return m ? new Date(+m[1], m[2] - 1, +m[3]) : null;
    }
    function nom(v) { const d = quand(v); return d ? t("TippOS, %1", "TippOS du %1", "TippOS %1版").arg(jour(d)) : "TippOS"; }
    function numero(v) { return v && v.version ? t("version %1", "version %1", "バージョン %1").arg(v.version) : quand(v) ? "" : t("unknown version", "version inconnue", "バージョン不明"); }      // les versions d'avant la 1.3 ne portent pas leur numéro
    function detail(debut, v) { const n = numero(v), x = debut && n ? debut + " · " + n : debut || n; return x.charAt(0).toUpperCase() + x.slice(1); }
    function precis(v) { const d = v && v.date ? new Date(v.date) : null; return d && !isNaN(d) ? t("Built on %1 at %2", "Fabriquée le %1 à %2", "作成日時: %1 %2").arg(jour(d)).arg(d.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)) : ""; }
    // Ce qui démarrera au prochain redémarrage : une mise à jour, ou la version d'avant après un retour en arrière
    readonly property var prochaine: e ? e.attente || (e.retour_prevu ? e.avant : null) : null
    readonly property bool souci: message === "reseau" || message === "erreur" || message === "illisible"
    function lire() { occupe = true; Systeme.executer("etat", ["pkexec", "/usr/libexec/tippos/versions", "etat"]); }

    Component.onCompleted: {
        Systeme.verre(f);
        if (demo) { cas(demo); if (arg("--capture")) minuteur.start(); } else lire();
    }
    Timer { id: minuteur; interval: 1200; onTriggered: { Systeme.capturer(f, f.arg("--capture")); Qt.quit(); } }

    readonly property var exEnCours: ({ version: "43.20261210.0", date: "2026-12-10T04:12:00Z" })
    readonly property var exAttente: ({ version: "43.20261217.0", date: "2026-12-17T04:10:00Z" })
    readonly property var exAvant: ({ version: "43.20261203.0", date: "2026-12-03T04:09:00Z" })
    function cas(c) {
        const x = { en_cours: exEnCours, attente: null, avant: exAvant, retour_prevu: false }; message = ""; confirmer = false; occupe = false; fait = "";
        if (c === "attente") { x.attente = exAttente; message = "pret"; fait = "maj"; }
        else if (c === "seule") x.avant = null;
        else if (c === "ajour") message = "ajour";
        else if (c === "confirmer") confirmer = true;
        else if (c === "retour") { x.retour_prevu = true; message = "retour"; fait = "retour"; }
        else if (c === "pause") x.pause = "2026-12-31";
        else if (c === "reseau") message = "reseau";
        else if (c === "erreur") message = "illisible";
        else if (c === "occupe") occupe = true;
        e = c === "erreur" ? null : x;
    }

    Connections {
        target: Systeme
        function onFini(id, code, sortie) {
            f.occupe = false;
            if (id === "etat") {
                if (code !== 0) { f.message = "illisible"; return; }
                try { f.e = JSON.parse(sortie); } catch (x) { f.message = "illisible"; return; }
                if (f.fait === "maj") f.message = f.e.attente ? "pret" : "ajour";
                else if (f.fait === "retour") f.message = f.e.retour_prevu ? "retour" : "erreur";
            } else if (id === "maj") {
                if (code === 5) { f.message = "reseau"; return; }
                if (code !== 0) { f.message = "erreur"; return; }
                f.fait = "maj"; f.lire();
            } else if (id === "retour") {
                if (code !== 0) { f.message = "erreur"; return; }
                f.fait = "retour"; f.lire();
            }
        }
    }
    function chercher() { message = ""; fait = ""; occupe = true; Systeme.executer("maj", ["pkexec", "/usr/libexec/tippos/versions", "maj"]); }
    function revenir() { confirmer = false; message = ""; fait = "rb"; occupe = true; Systeme.executer("retour", ["pkexec", "/usr/libexec/tippos/versions", "retour"]); }
    function redemarrer() { Systeme.detacher(["systemctl", "reboot"]); }

    Defilement {
        anchors.fill: parent; pal: f.pal
        EnTete { width: parent.width; pal: f.pal; icone: "tippos-versions"; titre: f.title
            phrase: f.t("TippOS updates itself. You can always go back.", "TippOS se met à jour tout seul. Tu peux toujours revenir en arrière.", "自動で更新されます。いつでも前に戻せます。") }

        Intertitre { pal: f.pal; text: f.prochaine && !f.occupe ? f.t("At the next restart", "Au prochain redémarrage", "次回の再起動時") : f.t("Update", "Mise à jour", "アップデート") }
        Groupe { pal: f.pal; width: parent.width
            // Prête : il ne reste qu'à redémarrer
            Ligne { pal: f.pal; visible: !!f.prochaine && !f.occupe; glyphe: f.e && f.e.retour_prevu ? "retour" : "telecharger"; teinte: f.e && f.e.retour_prevu ? "violet" : "bleu"
                titre: f.nom(f.prochaine); info: [f.detail("", f.prochaine), f.precis(f.prochaine)].filter(x => x).join(". ")
                detail: f.e && f.e.retour_prevu ? f.t("The previous version will start. Your files don’t move.", "La version d’avant démarrera. Tes fichiers ne bougent pas.", "前のバージョンで起動します。ファイルはそのまま残ります。")
                    : f.t("The new version is downloaded and ready.", "La nouvelle version est téléchargée et prête.", "新しいバージョンをダウンロードしました。")
                Bouton { pal: f.pal; principal: true; text: f.t("Restart", "Redémarrer", "再起動"); Accessible.name: f.t("Restart now", "Redémarrer maintenant", "今すぐ再起動"); onClicked: f.redemarrer() }
            }
            // Chercher, et ce que ça a donné ; après un retour en arrière, les mises à jour automatiques attendent
            Ligne { id: recherche; pal: f.pal; visible: f.occupe || !(f.e && f.e.attente)
                readonly property bool pause: !!f.e && !!f.e.pause && !f.e.retour_prevu && !f.occupe && !f.souci && f.message !== "ajour"
                readonly property string fin: f.e && f.e.pause ? f.jour(new Date(f.e.pause + "T12:00:00")) : ""
                readonly property bool cherche: f.occupe && f.fait === "" && !!f.e
                glyphe: f.occupe ? "loupe" : f.souci ? "alerte" : f.message === "ajour" ? "coche" : pause ? "horloge" : "loupe"
                teinte: f.occupe ? "bleu" : f.souci ? "orange" : f.message === "ajour" ? "lagon" : pause ? "nuit" : "bleu"
                titre: cherche ? f.t("Looking for an update…", "Recherche d’une mise à jour…", "更新を確認しています…")
                    : f.occupe ? f.t("One moment…", "Un instant…", "しばらくお待ちください…")
                    : f.message === "reseau" ? f.t("No Internet connection", "Pas d’Internet", "インターネットに接続できません")
                    : f.message === "erreur" ? f.t("That didn’t work", "Ça n’a pas marché", "うまくいきませんでした")
                    : f.message === "illisible" ? f.t("Can’t read the versions", "Versions illisibles", "バージョンを読み取れません")
                    : f.message === "ajour" ? f.t("You’re up to date", "Tu es à jour", "最新の状態です")
                    : pause ? f.t("Paused until %1", "En pause jusqu’au %1", "%1まで停止中").arg(fin)
                    : f.t("Look for an update", "Chercher une mise à jour", "更新を確認")
                detail: f.occupe ? ""
                    : f.message === "reseau" ? f.t("Check your network and try again.", "Vérifie ta connexion et réessaie.", "接続を確認してもう一度お試しください。")
                    : f.message === "erreur" ? f.t("Nothing was changed. Try again in a moment.", "Rien n’a été modifié. Réessaie dans un instant.", "何も変更されていません。しばらくしてからもう一度お試しください。")
                    : f.message === "illisible" ? f.t("TippOS may not be installed in the usual way on this PC.", "TippOS n’est peut-être pas installé de la façon habituelle sur ce PC.", "TippOS が通常の方法でインストールされていない可能性があります。")
                    : f.message === "ajour" ? f.t("There is nothing new to install.", "Il n’y a rien de nouveau à installer.", "インストールする更新はありません。")
                    : pause ? f.t("You went back a version. Search to resume now.", "Tu es revenu en arrière. Cherche pour reprendre maintenant.", "確認すると、すぐに再開します。")
                    : f.t("No need to wait for the next automatic one.", "Sans attendre la prochaine mise à jour automatique.", "次の自動更新を待たずに確認できます。")
                Accessible.role: Accessible.StaticText
                dessous: Avancement { pal: f.pal; visible: f.occupe; occupe: true; width: parent.width; height: visible ? 6 : 0 }
                Text { visible: f.occupe; height: 34; verticalAlignment: Text.AlignVCenter; color: Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .6 : .78); font { pixelSize: 14; weight: Font.Medium; hintingPreference: Font.PreferNoHinting }
                    text: recherche.cherche ? f.t("A few minutes", "Quelques minutes", "数分かかります") : "" }
                Bouton { pal: f.pal; visible: !f.occupe; principal: !f.prochaine && f.message !== "ajour"
                    text: !f.e || f.souci ? f.t("Try again", "Réessayer", "再試行") : f.t("Search", "Chercher", "確認")
                    Accessible.name: f.e ? f.t("Check for updates", "Chercher une mise à jour", "更新を確認") : text
                    onClicked: f.e ? f.chercher() : f.lire() }
            }
        }

        Intertitre { pal: f.pal; visible: versions.visible; text: f.t("On this PC", "Sur ce PC", "このPCのバージョン") }
        Groupe { id: versions; pal: f.pal; width: parent.width; visible: !!f.e || f.occupe
            Ligne { pal: f.pal; glyphe: "ecran"; teinte: "nuit"; titre: f.e ? f.nom(f.e.en_cours) : "TippOS"; info: f.e ? f.precis(f.e.en_cours) : ""
                detail: f.e ? f.detail(f.t("running now", "en cours", "使用中"), f.e.en_cours) : "…"
                Signe { pal: f.pal; etat: f.e ? "ok" : "" } }
            Ligne { pal: f.pal; visible: !(f.e && f.e.retour_prevu); glyphe: "retour"; teinte: "violet"; info: f.e && f.e.avant ? f.precis(f.e.avant) : ""
                titre: f.e && f.e.avant ? f.nom(f.e.avant) : f.e ? f.t("No previous version yet", "Pas encore de version d’avant", "前のバージョンはまだありません") : f.t("Previous version", "Version d’avant", "前のバージョン")
                detail: f.e && f.e.avant ? f.detail(f.t("previous", "celle d’avant", "前のバージョン"), f.e.avant) : f.e ? f.t("It appears after the first update.", "Elle apparaît après la première mise à jour.", "最初の更新のあとに表示されます。") : "…"
                Bouton { pal: f.pal; visible: !!f.e && !!f.e.avant; enabled: !f.occupe; text: f.t("Go back…", "Revenir…", "戻す…"); Accessible.name: f.t("Go back to this version", "Revenir à cette version", "このバージョンに戻す"); onClicked: f.confirmer = true } }
        }
    }

    Dialogue { pal: f.pal; ouvert: f.confirmer; glyphe: "retour"; teinte: "violet"
        titre: f.t("Go back to the previous version?", "Revenir à la version d’avant ?", "前のバージョンに戻しますか？")
        texte: f.t("%1 will start at the next restart.\nYour files stay exactly where they are.", "%1 démarrera au prochain redémarrage.\nTes fichiers ne bougent pas.", "再起動後は %1 です。\nファイルはそのまま残ります。").arg(f.nom(f.e ? f.e.avant : null))
        oui: f.t("Go back", "Revenir", "戻す"); non: f.t("Cancel", "Annuler", "キャンセル")
        onAccepte: f.revenir(); onAnnule: f.confirmer = false }
}

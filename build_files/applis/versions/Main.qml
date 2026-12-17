import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

ApplicationWindow {
    id: f
    visible: true
    width: 600; height: 660; minimumWidth: 520; minimumHeight: 560
    title: t("TippOS versions", "Versions de TippOS", "TippOS のバージョン")
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window })
    color: Qt.alpha(systeme.window, .72)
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

    function date(s) { const d = new Date(s); return isNaN(d) ? "" : d.toLocaleDateString(Qt.locale(), Locale.LongFormat) + t(", ", " à ", " ") + d.toLocaleTimeString(Qt.locale(), Locale.ShortFormat); }
    function ver(v) { return v && v.version ? v.version : v && v.date ? date(v.date) : t("unknown", "inconnue", "不明"); }      // les versions d'avant la 1.3 ne portent pas leur numéro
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
        else if (c === "retour") { x.retour_prevu = true; x.attente = exAvant; x.avant = exEnCours; message = "retour"; fait = "retour"; }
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

    component Etiquette: Text { color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12; font.weight: Font.DemiBold; font.capitalization: Font.AllUppercase; font.letterSpacing: .6 }
    component Version: ColumnLayout {
        property var v
        spacing: 2
        Text { text: f.ver(v); color: f.pal.texte; font.pixelSize: v && v.version ? 22 : 17; font.weight: Font.Bold; Layout.fillWidth: true; elide: Text.ElideRight }
        Text { visible: text.length > 0; text: v && v.version && v.date ? f.date(v.date) : ""; color: Qt.alpha(f.pal.texte, .72); font.pixelSize: 14 }
    }

    ColumnLayout {
        anchors { fill: parent; margins: 32 }
        spacing: 14
        RowLayout { spacing: 14; Layout.fillWidth: true
            Image { source: "file:///usr/share/icons/hicolor/scalable/apps/tippos.svg"; sourceSize: Qt.size(112, 112); Layout.preferredWidth: 52; Layout.preferredHeight: 52 }
            Text { text: f.title; color: f.pal.texte; font.pixelSize: 28; font.weight: Font.Bold; Layout.fillWidth: true; wrapMode: Text.Wrap }
        }

        // Message d'état : ce qui vient de se passer, ou ce qui ne va pas
        Carte { id: bandeau; pal: f.pal; Layout.fillWidth: true; visible: f.message !== "" && !f.occupe
            readonly property bool bon: f.message === "pret" || f.message === "retour" || f.message === "ajour"
            implicitHeight: txt.implicitHeight + 28
            border.color: bon ? "#3ddc97" : "#ff6b6b"
            Text { id: txt; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 18 }
                wrapMode: Text.Wrap; color: f.pal.texte; font.pixelSize: 14
                text: ({
                    ajour: f.t("You're up to date. There is nothing new to install.", "Tu es à jour. Il n'y a rien de nouveau à installer.", "最新の状態です。インストールする更新はありません。"),
                    pret: f.t("The new version is downloaded. It starts at the next restart.", "La nouvelle version est téléchargée. Elle démarrera au prochain redémarrage.", "新しいバージョンをダウンロードしました。次回の再起動で始まります。"),
                    retour: f.t("Done. The previous version will start at the next restart.", "C'est fait. La version d'avant démarrera au prochain redémarrage.", "完了しました。次回の再起動で前のバージョンが始まります。"),
                    reseau: f.t("No Internet connection. Check your network and try again.", "Pas d'Internet. Vérifie ta connexion et réessaie.", "インターネットに接続できません。接続を確認してもう一度お試しください。"),
                    erreur: f.t("That didn't work and nothing was changed. Try again in a moment.", "Ça n'a pas marché, et rien n'a été modifié. Réessaie dans un instant.", "うまくいきませんでした。何も変更されていません。しばらくしてからもう一度お試しください。"),
                    illisible: f.t("Can't read the versions of this system. TippOS may not be installed in the usual way.", "Impossible de lire les versions de ce système. TippOS n'est peut-être pas installé de la façon habituelle.", "このシステムのバージョンを読み取れません。通常の方法でインストールされていない可能性があります。")
                })[f.message] ?? ""
            }
        }

        BusyIndicator { visible: f.occupe; running: f.occupe; Layout.alignment: Qt.AlignHCenter }
        Text { visible: f.occupe; Layout.alignment: Qt.AlignHCenter; color: Qt.alpha(f.pal.texte, .72)
            text: f.fait === "" && f.e ? f.t("Looking for an update… this can take a few minutes.", "Recherche d'une mise à jour… cela peut prendre quelques minutes.", "更新を確認しています… 数分かかることがあります。") : f.t("One moment…", "Un instant…", "しばらくお待ちください…") }

        // Prête au redémarrage
        Carte { pal: f.pal; Layout.fillWidth: true; visible: !!f.e && !!f.e.attente; implicitHeight: att.implicitHeight + 36; border.color: "#3ddc97"
            ColumnLayout { id: att; anchors { fill: parent; margins: 18 } spacing: 10
                Etiquette { text: f.t("Ready at restart", "Prête au redémarrage", "再起動で適用") }
                Version { v: f.e ? f.e.attente : null; Layout.fillWidth: true }
                Bouton { pal: f.pal; principal: true; text: f.t("Restart now", "Redémarrer maintenant", "今すぐ再起動"); onClicked: f.redemarrer() }
            }
        }

        // Après un retour en arrière : les mises à jour automatiques attendent
        Carte { pal: f.pal; Layout.fillWidth: true; visible: !!f.e && !!f.e.pause && !f.e.retour_prevu && !f.occupe; implicitHeight: pz.implicitHeight + 28
            Text { id: pz; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 18 } wrapMode: Text.Wrap; color: f.pal.texte; font.pixelSize: 14
                readonly property string jour: f.e && f.e.pause ? new Date(f.e.pause + "T12:00:00").toLocaleDateString(Qt.locale(), Locale.LongFormat) : ""
                text: f.t("You went back to this version, so TippOS won't update by itself until %1. Look for an update to resume now.", "Tu es revenu à cette version : TippOS ne se mettra pas à jour tout seul avant le %1. Pour reprendre maintenant, cherche une mise à jour.", "このバージョンに戻したため、%1まで自動更新を止めています。すぐに再開するには、更新を確認してください。").arg(jour) }
        }

        // En cours
        Carte { pal: f.pal; Layout.fillWidth: true; visible: !!f.e; implicitHeight: cur.implicitHeight + 36
            ColumnLayout { id: cur; anchors { fill: parent; margins: 18 } spacing: 10
                Etiquette { text: f.t("Running now", "En cours", "現在のバージョン") }
                Version { v: f.e ? f.e.en_cours : null; Layout.fillWidth: true }
            }
        }

        // Version d'avant
        Carte { pal: f.pal; Layout.fillWidth: true; visible: !!f.e && !f.e.retour_prevu; implicitHeight: av.implicitHeight + 36
            ColumnLayout { id: av; anchors { fill: parent; margins: 18 } spacing: 10
                Etiquette { text: f.t("Previous version", "Version d'avant", "前のバージョン") }
                Version { visible: !!f.e && !!f.e.avant; v: f.e ? f.e.avant : null; Layout.fillWidth: true }
                Text { visible: !!f.e && !f.e.avant; Layout.fillWidth: true; wrapMode: Text.Wrap; color: Qt.alpha(f.pal.texte, .72)
                    text: f.t("There is no previous version yet. It appears after the first update.", "Il n'y a pas encore de version d'avant. Elle apparaît après la première mise à jour.", "前のバージョンはまだありません。最初の更新のあとに表示されます。") }
                Bouton { visible: !!f.e && !!f.e.avant && !f.confirmer; enabled: !f.occupe; pal: f.pal; text: f.t("Go back to this one", "Revenir à celle-ci", "このバージョンに戻す"); onClicked: f.confirmer = true }
                ColumnLayout { visible: f.confirmer; spacing: 10; Layout.fillWidth: true
                    Text { Layout.fillWidth: true; wrapMode: Text.Wrap; color: f.pal.texte
                        text: f.t("Go back to this version at the next restart? Your files stay exactly where they are.", "Revenir à cette version au prochain redémarrage ? Tes fichiers ne bougent pas.", "次回の再起動でこのバージョンに戻しますか？ ファイルはそのまま残ります。") }
                    RowLayout { spacing: 10
                        Bouton { pal: f.pal; principal: true; text: f.t("Go back", "Revenir en arrière", "戻す"); onClicked: f.revenir() }
                        Bouton { pal: f.pal; text: f.t("Cancel", "Annuler", "キャンセル"); onClicked: f.confirmer = false }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
        RowLayout { Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            Bouton { visible: !(f.e && f.e.attente); pal: f.pal; enabled: !f.occupe && (!!f.e || f.message === "illisible" || f.message === "reseau" || f.message === "erreur"); text: f.e ? f.t("Check for updates", "Chercher une mise à jour", "更新を確認") : f.t("Try again", "Réessayer", "再試行")
                onClicked: f.e ? f.chercher() : f.lire() }
        }
    }
}

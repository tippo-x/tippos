import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

// Page « Connexion » : mot de passe, code PIN ou ouverture directe ; visage et empreinte si le PC a le matériel.
Item {
    id: c
    required property var f                      // la fenêtre : textes, couleurs
    property string mode: "mdp"                  // réglage en vigueur
    property string choix: "mdp"                 // carte cliquée
    property var materiel: ({ visage: false, empreinte: false, visageActif: false })
    property string avis: ""
    property bool bon: false
    property bool occupe: false
    function t(en, fr, ja) { return f.t(en, fr, ja); }
    // Rangée des chiffres : la touche compte, pas le caractère. Sur AZERTY, « & » sans Maj vaut 1.
    function chiffre(champ, ev) {
        const n = ev.nativeScanCode - 9;
        if (n < 1 || n > 10 || (ev.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) return;
        if (champ.selectedText.length > 0) champ.remove(champ.selectionStart, champ.selectionEnd);
        champ.insert(champ.cursorPosition, String(n % 10)); ev.accepted = true;
    }
    function lire() { Systeme.executer("cx-etat", ["pkexec", "/usr/libexec/tippos/connexion", "etat"]); Systeme.executer("cx-materiel", ["/usr/libexec/tippos/connexion-materiel"]); }
    Component.onCompleted: lire()

    readonly property bool complet: !occupe && mdp.text.length > 0 && (choix !== "pin" || (/^\d{4,12}$/.test(pin.text) && pin.text === pin2.text))
    function activer() {
        if (!complet) return;
        occupe = true; avis = "";
        Systeme.executerAvec("cx-" + choix, ["pkexec", "/usr/libexec/tippos/connexion", choix], mdp.text + "\n" + (choix === "pin" ? pin.text + "\n" : ""));
    }
    function choisir(x) {
        choix = x; avis = ""; mdp.clear(); pin.clear(); pin2.clear();
        if (x === "mdp" && mode !== "mdp") { occupe = true; Systeme.executer("cx-mdp", ["pkexec", "/usr/libexec/tippos/connexion", "mdp"]); }
        else if (x !== "mdp") mdp.forceActiveFocus();
    }
    // Ouverture directe : pas de verrouillage automatique non plus, sinon le mot de passe reviendrait après la veille
    function verrou(oui) {
        for (const k of ["Autolock", "LockOnResume"]) Systeme.detacher(["kwriteconfig6", "--file", "kscreenlockerrc", "--group", "Daemon", "--key", k].concat(oui ? ["--delete"] : ["--type", "bool", "false"]));
    }
    Connections {
        target: Systeme
        function onFini(id, code, sortie) {
            if (id === "cx-etat" && code === 0) { const e = JSON.parse(sortie); c.mode = c.choix = e.auto ? "auto" : e.pin ? "pin" : "mdp"; }
            else if (id === "cx-materiel" && code === 0) c.materiel = JSON.parse(sortie);
            else if (id === "cx-visage") c.lire();
            else if (id === "cx-mdp" || id === "cx-pin" || id === "cx-auto") {
                c.occupe = false; const m = id.slice(3); mdp.clear();
                if (code === 0) {
                    if ((m === "auto") !== (c.mode === "auto")) c.verrou(m !== "auto");
                    c.mode = m; pin.clear(); pin2.clear(); c.bon = true;
                    c.avis = m === "pin" ? c.t("Done. Type your PIN at the next sign-in.", "C'est fait. Tape ton PIN à la prochaine connexion.", "完了しました。次回から PIN でサインインできます。")
                           : m === "auto" ? c.t("Done. The PC will open straight to the desktop.", "C'est fait. Le PC s'ouvrira directement sur le bureau.", "完了しました。次回からそのままデスクトップが開きます。")
                           : c.t("Done. Your password will be asked.", "C'est fait. Ton mot de passe sera demandé.", "完了しました。パスワードの入力が必要になります。");
                } else {
                    c.bon = false; c.avis = code === 3 ? c.t("Wrong password.", "Mot de passe incorrect.", "パスワードが違います。") : code === 4 ? c.t("This PIN is too easy to guess.", "Ce PIN est trop facile à deviner.", "この PIN は推測されやすいため使えません。") : c.t("It didn't work. Nothing was changed.", "Ça n'a pas marché. Rien n'a été changé.", "設定できませんでした。変更はありません。");
                }
            }
        }
    }

    component Champ: TextField {
        color: c.f.pal.texte; font.pixelSize: 15; echoMode: TextInput.Password; passwordCharacter: "●"; implicitHeight: 42; leftPadding: 14; Layout.fillWidth: true; placeholderTextColor: Qt.alpha(c.f.pal.texte, .5)
        background: Rectangle { radius: 13; color: Qt.alpha(c.f.pal.texte, .07); border { width: parent.activeFocus ? 2 : 1; color: parent.activeFocus ? c.f.pal.accent : Qt.alpha(c.f.pal.texte, .14) } }
        onAccepted: c.activer()
    }
    ColumnLayout {
        anchors.fill: parent; spacing: 14
        Text { text: c.t("Signing in", "Connexion", "サインイン"); color: c.f.pal.texte; font.pixelSize: 30; font.weight: Font.Bold }
        Text { text: c.t("How do you want to open your session?", "Comment veux-tu ouvrir ta session ?", "サインインの方法を選んでください。"); color: Qt.alpha(c.f.pal.texte, .72); font.pixelSize: 15; Layout.fillWidth: true; wrapMode: Text.Wrap }
        RowLayout {
            Layout.fillWidth: true; spacing: 14
            Repeater {
                model: [{ c: "mdp", i: "dialog-password-symbolic", n: c.t("Password", "Mot de passe", "パスワード"), d: c.t("The safest choice", "Le plus sûr", "最も安全") },
                        { c: "pin", i: "input-dialpad-symbolic", n: c.t("PIN", "Code PIN", "PIN"), d: c.t("A few digits, only to sign in", "Quelques chiffres, seulement pour entrer", "数字だけでサインイン") },
                        { c: "auto", i: "user-desktop-symbolic", n: c.t("Nothing", "Rien du tout", "なし"), d: c.t("Anyone who turns on the PC gets in", "Toute personne qui allume le PC entre", "電源を入れた人は誰でも使えます") }]
                AbstractButton {
                    id: carte
                    required property var modelData
                    Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.minimumWidth: 0; implicitHeight: 92; enabled: !c.occupe
                    onClicked: c.choisir(modelData.c)
                    background: Carte { pal: c.f.pal; color: Qt.alpha(c.f.pal.texte, carte.hovered ? .10 : .06); border { width: c.choix === carte.modelData.c ? 3 : 1; color: c.choix === carte.modelData.c ? c.f.pal.accent : Qt.alpha(c.f.pal.texte, .12) } }
                    contentItem: Column {
                        padding: 14; spacing: 4
                        Row { spacing: 8
                            Text { text: carte.modelData.n; color: c.f.pal.texte; font.weight: Font.DemiBold; font.pixelSize: 16 }
                            Rectangle { visible: c.mode === carte.modelData.c; width: 18; height: 18; radius: 9; color: "#3ddc97"; anchors.verticalCenter: parent.verticalCenter; Text { anchors.centerIn: parent; text: "✓"; color: "#06281a"; font.pixelSize: 12; font.weight: Font.Bold } } }
                        Text { width: parent.width - 28; text: carte.modelData.d; color: Qt.alpha(c.f.pal.texte, .64); font.pixelSize: 13; wrapMode: Text.Wrap }
                    }
                }
            }
        }
        ColumnLayout {
            visible: c.choix !== "mdp" && (c.choix !== c.mode || c.choix === "pin"); Layout.fillWidth: true; spacing: 10
            RowLayout { Layout.fillWidth: true; spacing: 10
                Champ { id: mdp; placeholderText: c.t("Your current password", "Ton mot de passe actuel", "現在のパスワード") }
                Champ { id: pin; visible: c.choix === "pin"; placeholderText: c.t("PIN (4 to 12 digits)", "PIN (4 à 12 chiffres)", "PIN（4〜12桁）"); inputMethodHints: Qt.ImhDigitsOnly; Keys.onPressed: ev => c.chiffre(pin, ev)
                    validator: RegularExpressionValidator { regularExpression: /\d{0,12}/ } }
                Champ { id: pin2; visible: c.choix === "pin"; placeholderText: c.t("PIN again", "Encore le PIN", "もう一度"); inputMethodHints: Qt.ImhDigitsOnly; Keys.onPressed: ev => c.chiffre(pin2, ev)
                    validator: RegularExpressionValidator { regularExpression: /\d{0,12}/ } }
                Bouton { pal: c.f.pal; principal: true; enabled: c.complet; text: c.mode === "pin" && c.choix === "pin" ? c.t("Change", "Changer", "変更") : c.t("Turn on", "Activer", "有効にする"); onClicked: c.activer() } }
            Text { Layout.fillWidth: true; wrapMode: Text.Wrap; color: Qt.alpha(c.f.pal.texte, .64); font.pixelSize: 13
                text: c.choix === "pin" ? c.t("Your password still works, and stays required to change the system. After 5 wrong PINs, only the password is accepted for 15 minutes.", "Ton mot de passe marche toujours, et reste demandé pour modifier le système. Après 5 erreurs, seul le mot de passe est accepté pendant 15 minutes.", "パスワードも引き続き使えます。システムの変更にはパスワードが必要です。5 回間違えると、15 分間はパスワードのみ使えます。")
                                        : c.t("Best for a PC that never leaves home. The screen will no longer lock by itself.", "À réserver à un PC qui ne sort pas de chez toi. L'écran ne se verrouillera plus tout seul.", "自宅から持ち出さない PC 向けです。画面は自動でロックされなくなります。") }
        }
        Text { visible: text.length > 0; text: c.avis; color: c.bon ? (c.f.sombre ? "#57e3a6" : "#0d7a4b") : (c.f.sombre ? "#ffb35c" : "#a65300"); font.pixelSize: 14; font.weight: Font.DemiBold; Layout.fillWidth: true; wrapMode: Text.Wrap }
        RowLayout {
            visible: c.materiel.visage || c.materiel.empreinte; Layout.fillWidth: true; spacing: 14
            Carte { visible: c.materiel.visage; pal: c.f.pal; Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 92
                RowLayout { anchors { fill: parent; margins: 16 } spacing: 12
                    Column { Layout.fillWidth: true; spacing: 3
                        Text { text: c.t("Face", "Visage", "顔認証"); color: c.f.pal.texte; font.weight: Font.DemiBold; font.pixelSize: 16 }
                        Text { width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(c.f.pal.texte, .64); font.pixelSize: 13; text: c.materiel.visageActif ? c.t("On. Press Enter and look at the camera.", "Activé. Appuie sur Entrée et regarde la caméra.", "有効です。Enter を押してカメラを見てください。") : c.t("Infrared camera found on this PC", "Caméra infrarouge trouvée sur ce PC", "赤外線カメラが見つかりました") } }
                    Bouton { pal: c.f.pal; text: c.materiel.visageActif ? c.t("Turn off", "Désactiver", "無効にする") : c.t("Set up", "Configurer", "設定"); onClicked: Systeme.executer("cx-visage", ["/usr/libexec/tippos/connexion-visage", c.materiel.visageActif ? "non" : "oui"]) } } }
            Carte { visible: c.materiel.empreinte; pal: c.f.pal; Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 92
                RowLayout { anchors { fill: parent; margins: 16 } spacing: 12
                    Column { Layout.fillWidth: true; spacing: 3
                        Text { text: c.t("Fingerprint", "Empreinte", "指紋認証"); color: c.f.pal.texte; font.weight: Font.DemiBold; font.pixelSize: 16 }
                        Text { width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(c.f.pal.texte, .64); font.pixelSize: 13; text: c.t("Reader found on this PC", "Lecteur trouvé sur ce PC", "指紋リーダーが見つかりました") } }
                    Bouton { pal: c.f.pal; text: c.t("Set up", "Configurer", "設定"); onClicked: Systeme.detacher(["systemsettings", "kcm_users"]) } } }
        }
        Item { Layout.fillHeight: true }
    }
}

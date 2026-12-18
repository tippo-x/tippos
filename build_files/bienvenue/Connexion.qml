import QtQuick
import QtQuick.Controls.Basic

// Page « Connexion » : mot de passe, code PIN ou ouverture directe ; visage et empreinte si le PC a le matériel.
Etape {
    id: c
    property string mode: "mdp"                  // réglage en vigueur
    property string choix: "mdp"                 // carte cliquée
    property var materiel: ({ visage: false, empreinte: false, visageActif: false })
    property string avis: ""
    property bool bon: false
    property bool occupe: false
    property string fautif: ""                   // champ que le système a refusé : "mdp" ou "pin"
    function t(en, fr, ja) { return f.t(en, fr, ja); }
    // Ce qui empêche d’activer, dit avant même d’essayer
    readonly property string souci: choix !== "pin" ? "" : pin.length > 0 && pin.length < 4 && (!pin.activeFocus || pin2.length > 0) ? t("The PIN needs at least 4 digits.", "Il faut au moins 4 chiffres.", "PIN は 4 桁以上にしてください。")
        : pin2.length > 0 && pin2.text !== pin.text && (pin2.length >= pin.length || !pin2.activeFocus) ? t("The two PINs don’t match.", "Les deux PIN sont différents.", "2 つの PIN が一致しません。") : ""
    // Rangée des chiffres : la touche compte, pas le caractère. Sur AZERTY, « & » sans Maj vaut 1.
    function chiffre(champ, ev) {
        const n = ev.nativeScanCode - 9;
        if (n < 1 || n > 10 || (ev.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) return;
        if (champ.selectedText.length > 0) champ.remove(champ.selectionStart, champ.selectionEnd);
        champ.insert(champ.cursorPosition, String(n % 10)); ev.accepted = true;
    }
    function lire() { if (f.demo) return; Systeme.executer("cx-etat", ["pkexec", "/usr/libexec/tippos/connexion", "etat"]); Systeme.executer("cx-materiel", ["/usr/libexec/tippos/connexion-materiel"]); }
    Component.onCompleted: { lire(); if (f.demo) demonstration(f.demo); }
    function demonstration(cas) {                // --demo : fausses données pour regarder la page, rien n’est exécuté
        materiel = { visage: cas !== "simple", empreinte: cas !== "simple" && cas !== "visage", visageActif: cas === "visage" };
        if (cas === "pin" || cas.startsWith("erreur")) { choix = "pin"; mdp.text = "motdepasse"; pin.text = "4821"; pin2.text = cas === "erreur-differents" ? "4812" : "4821"; }
        if (cas === "pin-vide") { choix = "pin"; mdp.forceActiveFocus(); }
        if (cas === "auto") choix = "auto";
        if (cas === "erreur-facile") repondre("cx-pin", 4);
        if (cas === "erreur-mdp") repondre("cx-pin", 3);
        if (cas === "erreur") repondre("cx-pin", 1);
        if (cas === "fait") { choix = "pin"; repondre("cx-pin", 0); }
    }

    readonly property bool complet: !occupe && mdp.text.length > 0 && (choix !== "pin" || (/^\d{4,12}$/.test(pin.text) && pin.text === pin2.text))
    function activer() {
        if (!complet) return;
        occupe = true; avis = ""; fautif = "";
        Systeme.executerAvec("cx-" + choix, ["pkexec", "/usr/libexec/tippos/connexion", choix], mdp.text + "\n" + (choix === "pin" ? pin.text + "\n" : ""));
    }
    function choisir(x) {
        choix = x; avis = ""; fautif = ""; mdp.clear(); pin.clear(); pin2.clear();
        if (x === "mdp" && mode !== "mdp") { occupe = true; Systeme.executer("cx-mdp", ["pkexec", "/usr/libexec/tippos/connexion", "mdp"]); }
        else if (x !== "mdp") mdp.forceActiveFocus();
    }
    // Ouverture directe : pas de verrouillage automatique non plus, sinon le mot de passe reviendrait après la veille
    function verrou(oui) {
        for (const k of ["Autolock", "LockOnResume"]) Systeme.detacher(["kwriteconfig6", "--file", "kscreenlockerrc", "--group", "Daemon", "--key", k].concat(oui ? ["--delete"] : ["--type", "bool", "false"]));
    }
    function repondre(id, code) {
        occupe = false; const m = id.slice(3);
        if (code === 0) {
            mdp.clear(); pin.clear(); pin2.clear();
            if ((m === "auto") !== (mode === "auto") && !f.demo) verrou(m !== "auto");
            mode = m; bon = true;
            avis = m === "pin" ? t("Done. Type your PIN at the next sign-in.", "C’est fait. Tape ton PIN à la prochaine connexion.", "完了しました。次回から PIN でサインインできます。")
                 : m === "auto" ? t("Done. The PC will open straight to the desktop.", "C’est fait. Le PC s’ouvrira directement sur le bureau.", "完了しました。次回からそのままデスクトップが開きます。")
                 : t("Done. Your password will be asked.", "C’est fait. Ton mot de passe sera demandé.", "完了しました。パスワードの入力が必要になります。");
            return;
        }
        // Le champ refusé se vide et reprend la main
        bon = false; fautif = code === 3 ? "mdp" : code === 4 ? "pin" : "";
        if (code === 4) { pin.clear(); pin2.clear(); pin.forceActiveFocus(); } else { mdp.clear(); if (m !== "mdp") mdp.forceActiveFocus(); }
        avis = code === 3 ? t("Wrong password.", "Mot de passe incorrect.", "パスワードが違います。") : code === 4 ? t("This PIN is too easy to guess.", "Ce PIN est trop facile à deviner.", "この PIN は推測されやすいため使えません。") : t("It didn’t work. Nothing was changed.", "Ça n’a pas marché. Rien n’a été changé.", "設定できませんでした。変更はありません。");
    }
    Connections {
        target: Systeme
        function onFini(id, code, sortie) {
            if (id === "cx-etat" && code === 0) { const e = JSON.parse(sortie); c.mode = c.choix = e.auto ? "auto" : e.pin ? "pin" : "mdp"; }
            else if (id === "cx-materiel" && code === 0) c.materiel = JSON.parse(sortie);
            else if (id === "cx-visage") c.lire();
            else if (id === "cx-mdp" || id === "cx-pin" || id === "cx-auto") c.repondre(id, code);
        }
    }

    readonly property color alerte: f.sombre ? "#ffb35c" : "#a65300"
    readonly property bool formulaire: choix !== "mdp" && (choix !== mode || choix === "pin")
    readonly property string message: avis || souci

    component Champ: TextField {
        id: ch
        property bool faux: false
        height: 44; leftPadding: 16; rightPadding: 12; topPadding: 0; bottomPadding: 0; verticalAlignment: TextInput.AlignVCenter; clip: true
        color: c.f.pal.texte; font { pixelSize: 15; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } echoMode: TextInput.Password; passwordCharacter: "●"; placeholderTextColor: Qt.alpha(c.f.pal.texte, c.f.pal.texte.hslLightness > .5 ? .64 : .78)
        Accessible.name: placeholderText
        background: Rectangle { radius: 14; color: c.f.sombre ? Qt.alpha(c.f.pal.texte, .07) : Qt.alpha("white", .7); border { width: ch.activeFocus || ch.faux ? 2 : 1; color: ch.faux ? c.alerte : ch.activeFocus ? "#5b7dff" : Qt.alpha(c.f.pal.texte, .14) } }
        onTextEdited: if (c.avis !== "") { c.avis = ""; c.fautif = ""; }
        onAccepted: c.activer()
    }
    component Materiel: Item {
        id: mt
        property alias dessin: tuile.nom
        property alias teinte: tuile.teinte
        property string titre
        property string detail
        property string action
        signal regler()
        height: 68
        Tuile { id: tuile; x: 14; y: 14 }
        Column { x: 68; anchors.verticalCenter: parent.verticalCenter; width: reglage.x - x - 12; spacing: 1
            Texte { pal: c.f.pal; width: parent.width; h: 19; text: mt.titre; font.weight: 650; elide: Text.ElideRight; wrapMode: Text.NoWrap }
            Texte { pal: c.f.pal; second: true; width: parent.width; px: 13; h: 16; text: mt.detail; maximumLineCount: 2; elide: Text.ElideRight } }
        Bouton { id: reglage; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } implicitHeight: 34; leftPadding: 17; rightPadding: 17; font.pixelSize: 14; pal: c.f.pal; text: mt.action; Accessible.name: mt.titre + " : " + text; onClicked: mt.regler() }
    }

    titre: t("Signing in", "Connexion", "サインイン")
    phrase: t("How do you want to open your session?", "Comment veux-tu ouvrir ta session ?", "サインインの方法を選んでください。")
    Row { spacing: 16
        Repeater {
            model: [{ c: "mdp", i: "cadenas", g: ["#9aa8cc", "#5f6f9a"], n: c.t("Password", "Mot de passe", "パスワード"), d: c.t("The safest choice", "Le plus sûr", "最も安全") },
                    { c: "pin", i: "pin", g: ["#7aa2ff", "#4a66f0"], n: c.t("PIN", "Code PIN", "PIN"), d: c.t("A few digits to get in", "Quelques chiffres pour entrer", "数字だけでサインイン") },
                    { c: "auto", i: "entrer", g: ["#ffb978", "#f07a3c"], n: c.t("Nothing", "Rien du tout", "なし"), d: c.t("The PC opens for anyone", "Le PC s’ouvre à tout le monde", "電源を入れた人は誰でも使えます") }]
            Choix {
                id: carte
                required property var modelData
                width: 264; height: 142; pal: c.f.pal; enabled: !c.occupe; text: modelData.n; choisie: c.choix === modelData.c; Accessible.description: modelData.d
                onClicked: c.choisir(modelData.c)
                contentItem: Item {
                    Tuile { x: 18; y: 18; width: 48; height: 48; radius: 13; taille: 26; nom: carte.modelData.i; teinte: carte.modelData.g }
                    Coche { x: 264 - 20 - 16; y: 16; pal: c.f.pal; visible: c.mode === carte.modelData.c; Accessible.name: c.t("In use", "En service", "使用中") }
                    Texte { pal: c.f.pal; x: 18; y: 84; width: 228; h: 19; text: carte.modelData.n; font.weight: 650 }
                    Texte { pal: c.f.pal; second: true; x: 18; y: 105; width: 228; px: 13; h: 17; text: carte.modelData.d; elide: Text.ElideRight; wrapMode: Text.NoWrap }
                }
            }
        }
    }
    Item {
        id: saisie
        y: 160; width: parent.width; height: 44; visible: c.formulaire
        readonly property real champs: c.choix === "pin" ? (width - valider.width - 36) / 3 : width - valider.width - 12
        Champ { id: mdp; width: saisie.champs; placeholderText: c.t("Current password", "Mot de passe actuel", "現在のパスワード"); faux: c.fautif === "mdp" }
        Champ { id: pin; x: saisie.champs + 12; width: saisie.champs; visible: c.choix === "pin"; placeholderText: c.t("PIN (4 to 12 digits)", "PIN (4 à 12 chiffres)", "PIN（4〜12桁）"); inputMethodHints: Qt.ImhDigitsOnly; Keys.onPressed: ev => c.chiffre(pin, ev); faux: c.fautif === "pin" || c.souci !== "" && length < 4
            validator: RegularExpressionValidator { regularExpression: /\d{0,12}/ } }
        Champ { id: pin2; x: 2 * (saisie.champs + 12); width: saisie.champs; visible: c.choix === "pin"; placeholderText: c.t("PIN again", "Encore le PIN", "もう一度"); inputMethodHints: Qt.ImhDigitsOnly; Keys.onPressed: ev => c.chiffre(pin2, ev); faux: c.fautif === "pin" || c.souci !== "" && pin.length >= 4
            validator: RegularExpressionValidator { regularExpression: /\d{0,12}/ } }
        Bouton { id: valider; anchors.right: parent.right; implicitHeight: 44; implicitWidth: Math.max(112, implicitContentWidth + 44); pal: c.f.pal; principal: true; enabled: c.complet; text: c.mode === "pin" && c.choix === "pin" ? c.t("Change", "Changer", "変更") : c.t("Turn on", "Activer", "有効にする"); onClicked: c.activer() }
    }
    // Une seule place pour l’explication, l’erreur ou la réussite : rien ne bouge quand le message change
    Texte { pal: c.f.pal; second: true; visible: c.formulaire && c.message === ""; x: 4; y: 216; width: parent.width - 8; px: 13; h: 19
        text: c.choix === "pin" ? c.t("Your password still works, and stays required to change the system.\nAfter 5 wrong PINs, only the password is accepted for 15 minutes.", "Ton mot de passe marche toujours, et reste demandé pour modifier le système.\nAprès 5 erreurs, seul le mot de passe est accepté pendant 15 minutes.", "パスワードも引き続き使えます。システムの変更にはパスワードが必要です。\n5 回間違えると、15 分間はパスワードのみ使えます。")
                                : c.t("Best for a PC that never leaves home.\nThe screen will no longer lock by itself.", "À réserver à un PC qui ne sort pas de chez toi.\nL’écran ne se verrouillera plus tout seul.", "自宅から持ち出さない PC 向けです。\n画面は自動でロックされなくなります。") }
    Row {
        id: retour
        readonly property bool reussi: c.bon && c.avis !== ""
        visible: c.message !== ""; x: 4; y: c.formulaire ? 216 : 162; spacing: 8
        Dessin { nom: retour.reussi ? "coche" : "attention"; taille: 18; y: 1; color: avisTexte.color }
        Texte { id: avisTexte; pal: c.f.pal; width: 780; px: 14; h: 20; text: c.message; font.weight: Font.DemiBold; color: retour.reussi ? (c.f.sombre ? "#57e3a6" : "#0d7a4b") : c.alerte; Accessible.role: Accessible.AlertMessage; Accessible.name: text }
    }

    Carte {
        visible: c.materiel.visage || c.materiel.empreinte
        pal: c.f.pal; width: parent.width; height: 68
        y: c.formulaire ? 278 : c.message !== "" ? 204 : 158
        Row {
            id: capteurs
            readonly property bool deux: c.materiel.visage && c.materiel.empreinte
            anchors.fill: parent
            Materiel { visible: c.materiel.visage; width: capteurs.deux ? capteurs.width / 2 : capteurs.width; dessin: "visage"; teinte: ["#b08cff", "#7a4df0"]; titre: c.t("Face", "Visage", "顔認証")
                detail: c.materiel.visageActif ? c.t("Press Enter, look at the camera", "Entrée, puis regarde la caméra", "Enter を押してカメラを見ます") : c.t("Infrared camera found", "Caméra infrarouge trouvée", "赤外線カメラを検出")
                action: c.materiel.visageActif ? c.t("Turn off", "Désactiver", "無効にする") : c.t("Set up", "Configurer", "設定"); onRegler: Systeme.executer("cx-visage", ["/usr/libexec/tippos/connexion-visage", c.materiel.visageActif ? "non" : "oui"]) }
            Materiel { visible: c.materiel.empreinte; width: capteurs.deux ? capteurs.width / 2 : capteurs.width; dessin: "empreinte"; teinte: ["#63d8d0", "#2596b8"]; titre: c.t("Fingerprint", "Empreinte", "指紋認証"); detail: c.t("Reader found", "Lecteur trouvé", "リーダーを検出")
                action: c.t("Set up", "Configurer", "設定"); onRegler: Systeme.detacher(["systemsettings", "kcm_users"]) }
        }
        Rectangle { visible: capteurs.deux; x: parent.width / 2; y: 14; width: 1; height: 40; color: Qt.alpha(c.f.pal.texte, .09) }
    }
}

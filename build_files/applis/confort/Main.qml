import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

ApplicationWindow {
    id: f
    visible: true
    width: 760; height: 800; minimumWidth: 640; minimumHeight: 560
    title: t("Comfort", "Confort", "見やすさ・聞きやすさ")
    SystemPalette { id: systeme }
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window, ok: systeme.window.hslLightness < .5 ? "#3ddc97" : "#0b7a4b", alerte: systeme.window.hslLightness < .5 ? "#ff7b7b" : "#c22f2f" })
    color: "transparent"; background: Rectangle { color: Qt.alpha(systeme.window, .80) }      // jamais dans color : Qt y oublie de doser la teinte, et la page devenait plus claire que la barre de titre
    font.family: Qt.application.font.family; font.weight: Font.Medium; font.pixelSize: 14

    readonly property int l: Qt.locale().name.startsWith("fr") ? 1 : Qt.locale().name.startsWith("ja") ? 2 : 0
    function t(en, fr, ja) { return l === 1 ? fr : l === 2 ? ja : en; }

    // --demo <cas> --capture <fichier> : montre un état avec de fausses données, sans toucher au système
    function arg(n) { const i = Qt.application.arguments.indexOf(n); return i > 0 ? Qt.application.arguments[i + 1] : ""; }
    readonly property string demo: arg("--demo")
    readonly property string programme: "/usr/libexec/tippos/confort"
    property var e: null                 // dernier état connu (voir `confort etat`)
    property bool occupe: false
    property string message: ""          // "", "erreur", "absente", "illisible"

    readonly property var vide: ({ texte: "normal", curseur: "normal", daltonisme: "aucun", animations: "normales", police: "defaut", polices: { atkinson: true, opendyslexic: true },
                                   loupe: true, lecteur: { disponible: true, actif: false }, souris: [], modifie: false })
    function cas(c) {
        const x = Object.assign({}, vide); message = ""; occupe = false;
        if (c === "grand") { x.texte = "enorme"; x.curseur = "tres-grand"; x.animations = "reduites"; x.modifie = true; }
        else if (c === "daltonien") { x.daltonisme = "deuteranopie"; x.police = "atkinson"; x.texte = "grand"; x.modifie = true; }
        else if (c === "bas") { x.loupe = true; x.lecteur = { disponible: true, actif: true }; x.modifie = true; }
        else if (c === "absente") { x.polices = { atkinson: false, opendyslexic: false }; x.lecteur = { disponible: false, actif: false }; }
        else if (c === "erreur") { message = "erreur"; x.texte = "grand"; x.modifie = true; }
        else if (c === "occupe") occupe = true;
        else if (c === "souris") x.souris = [{ id: "event7", nom: "USB Optical Mouse", vitesse: 0.3, defilement: 1.5, naturel: false, plate: true }];
        else if (c === "souris2") x.souris = [{ id: "event7", nom: "USB Optical Mouse", vitesse: 0, defilement: 1, naturel: false, plate: false }, { id: "event9", nom: "Bluetooth Mouse M720", vitesse: -0.3, defilement: 2.5, naturel: true, plate: false }];
        e = x;
    }
    // Une souris : KWin change la valeur tout de suite, kcminputrc la garde (même clés que les Réglages de KDE)
    function souris(id, reglage, valeur) {
        if (occupe) return;
        message = "";
        if (demo) { const x = Object.assign({}, e); x.souris = e.souris.map(s => { if (s.id !== id) return s; const y = Object.assign({}, s); y[reglage] = reglage === "naturel" || reglage === "plate" ? valeur === "oui" : parseFloat(valeur); return y; }); x.modifie = true; e = x; return; }
        occupe = true; Systeme.executer("souris", [programme, "souris", id, reglage, valeur]);
    }
    function proche(v, liste) { for (const x of liste) if (Math.abs(x - v) < 0.06) return String(x); return ""; }
    function lire() { occupe = true; Systeme.executer("etat", [programme, "etat"]); }
    function regler(nom, valeur) {
        message = "";
        if (demo) { const x = Object.assign({}, e); x[nom] = nom === "lecteur" ? { disponible: true, actif: valeur === "oui" } : nom === "loupe" ? valeur === "oui" : valeur; x.modifie = true; e = x; return; }
        occupe = true; Systeme.executer("regler", [programme, "regler", nom, valeur]);
    }
    function toutRemettre() {
        message = "";
        if (demo) { cas("normal"); return; }
        occupe = true; Systeme.executer("defaut", [programme, "defaut"]);
    }

    Component.onCompleted: {
        Systeme.verre(f);
        if (demo) { cas(demo); if (arg("--capture")) minuteur.start(); if (demo === "bas" || demo.startsWith("souris")) bas.start(); } else lire();
    }
    // Une commande rapide ne doit rien faire clignoter : l'attente ne se montre qu'au bout d'un moment
    property bool lent: false
    onOccupeChanged: lent = false
    Timer { interval: 400; running: f.occupe; onTriggered: f.lent = true }
    Timer { id: bas; interval: 500; onTriggered: defil.contentY = Math.max(0, defil.contentHeight - defil.height) }
    Timer { id: minuteur; interval: 1400; onTriggered: { Systeme.capturer(f, f.arg("--capture")); Qt.quit(); } }

    Connections {
        target: Systeme
        function onFini(id, code, sortie) {
            f.occupe = false;
            if (id !== "etat" && id !== "regler" && id !== "defaut" && id !== "souris") return;
            if (code === 4 && id === "regler") { f.message = "absente"; f.lire(); return; }
            if (code !== 0 && id !== "etat") { f.message = "erreur"; f.lire(); return; }
            try { f.e = JSON.parse(sortie); } catch (x) { f.message = "illisible"; }
            if (code !== 0) f.message = "illisible";
        }
    }

    readonly property color doux: Qt.alpha(pal.texte, .72)
    readonly property int largeurVignette: Math.max(90, Math.min(112, (width - 302) / 4))
    function choisir(nom, valeur) { if (!occupe) regler(nom, valeur); }

    component Rubrique: Intertitre { pal: f.pal; color: f.doux }
    component Reglage: Ligne { pal: f.pal; couleurDetail: f.doux }
    component Choix: Vignettes { pal: f.pal; largeur: f.largeurVignette }
    component Bascule: Interrupteur {
        property bool etat
        signal demande(string v)
        pal: f.pal; checked: etat
        onToggled: { if (f.occupe) checked = Qt.binding(() => etat); else demande(checked ? "oui" : "non"); }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }
    readonly property var vitesses: [{ v: "-0.6", label: t("Very slow", "Très lent", "とても遅い"), lettres: "1" }, { v: "-0.3", label: t("Slow", "Lent", "遅い"), lettres: "2" }, { v: "0", label: t("Normal", "Normal", "ふつう"), lettres: "3" },
                                     { v: "0.3", label: t("Fast", "Rapide", "速い"), lettres: "4" }, { v: "0.6", label: t("Very fast", "Très rapide", "とても速い"), lettres: "5" }]
    readonly property var defilements: [{ v: "0.5", label: t("Very slow", "Très lent", "とても遅い"), lettres: "1" }, { v: "0.75", label: t("Slow", "Lent", "遅い"), lettres: "2" }, { v: "1", label: t("Normal", "Normal", "ふつう"), lettres: "3" },
                                        { v: "1.5", label: t("Fast", "Rapide", "速い"), lettres: "4" }, { v: "2.5", label: t("Very fast", "Très rapide", "とても速い"), lettres: "5" }]
    component Touche: Row {
        property string touches
        property string effet
        spacing: 8
        Rectangle { width: tt.implicitWidth + 18; height: 26; radius: 7; color: Qt.alpha(f.pal.texte, .10); border { width: 1; color: Qt.alpha(f.pal.texte, .18) }
            Text { id: tt; anchors.centerIn: parent; text: touches; color: f.pal.texte; font { pixelSize: 13; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting } } }
        Text { anchors.verticalCenter: parent.verticalCenter; text: effet; color: f.doux; font { pixelSize: 13; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } }
    }

    Attente { pal: f.pal; taille: 28; anchors.centerIn: parent; visible: f.lent && !f.e }

    Defilement {
        id: defil
        anchors.fill: parent; pal: f.pal; bottomMargin: avis.visible ? avis.height + 12 : 0
        EnTete { width: parent.width; pal: f.pal; icone: "tippos-confort"; titre: f.title
            phrase: f.t("See, read and hear more easily.", "Voir, lire et entendre mieux.", "見やすく、読みやすく、聞きやすく。")
            Item { width: remise.width + 32; height: remise.height
                Attente { pal: f.pal; visible: f.lent && !!f.e; y: (parent.height - height) / 2; x: remise.enabled ? 0 : parent.width - width }
                Bouton { id: remise; anchors.right: parent.right; pal: f.pal; enabled: !!f.e && f.e.modifie; opacity: enabled ? 1 : 0; Accessible.ignored: !enabled
                    Behavior on opacity { NumberAnimation { duration: Systeme.entree } }
                    text: f.t("Put everything back as before", "Tout remettre comme avant", "すべて元に戻す"); onClicked: if (!f.occupe) f.toutRemettre() }
            }
        }

        Column { id: pile; width: parent.width; spacing: 10; visible: !!f.e; opacity: f.lent ? .6 : 1
            Behavior on opacity { NumberAnimation { duration: Systeme.entree } }

            Rubrique { text: f.t("Seeing and reading", "Voir et lire", "見る・読む") }
            Groupe { pal: f.pal; width: parent.width
                Reglage { id: rt; titre: f.t("Text size", "Taille du texte", "文字の大きさ")
                    detail: f.t("For the system and most apps", "Pour le système et presque toutes les applis", "システムとほとんどのアプリ")
                    info: f.t("A few apps need to be closed and opened again.", "Quelques applis demandent d’être fermées puis rouvertes.", "一部のアプリは、いったん閉じて開き直す必要があります。")
                    Choix { sujet: rt.titre; courant: f.e ? f.e.texte : ""; onChoisi: v => f.choisir("texte", v)
                        options: [{ v: "normal", label: f.t("Normal", "Normal", "ふつう"), lettres: "Aa", taille: 18 }, { v: "grand", label: f.t("Large", "Grand", "大きい"), lettres: "Aa", taille: 23 },
                                  { v: "tres-grand", label: f.t("Very large", "Très grand", "とても大きい"), lettres: "Aa", taille: 29 }, { v: "enorme", label: f.t("Huge", "Énorme", "特大"), lettres: "Aa", taille: 37 }] }
                }
                Reglage { id: rc; titre: f.t("Pointer", "Curseur", "マウスカーソル")
                    detail: f.t("Easier to find on the screen", "Plus facile à retrouver à l’écran", "画面で見つけやすくなります")
                    info: f.t("Apps that are already open may keep the old size until you reopen them.", "Les applis déjà ouvertes gardent parfois l’ancienne taille jusqu’à leur réouverture.", "すでに開いているアプリは、開き直すまで前の大きさのままのことがあります。")
                    Choix { sujet: rc.titre; courant: f.e ? f.e.curseur : ""; onChoisi: v => f.choisir("curseur", v)
                        options: [{ v: "normal", label: f.t("Normal", "Normal", "ふつう"), curseur: 24 }, { v: "grand", label: f.t("Large", "Grand", "大きい"), curseur: 36 },
                                  { v: "tres-grand", label: f.t("Very large", "Très grand", "とても大きい"), curseur: 48 }] }
                }
                Reglage { id: rp; visible: !!f.e && (f.e.polices.atkinson || f.e.polices.opendyslexic)
                    titre: f.t("Easier font", "Police plus lisible", "読みやすいフォント")
                    detail: f.t("For dyslexia or tired eyes", "Pour la dyslexie ou la vue fatiguée", "ディスレクシアや見えにくさに")
                    info: f.t("It applies to the text of the system and of most apps.", "Elle s’applique au texte du système et de la plupart des applis.", "システムとほとんどのアプリの文字に使われます。")
                    Choix { sujet: rp.titre; courant: f.e ? f.e.police : ""; onChoisi: v => f.choisir("police", v)
                        options: [{ v: "defaut", label: f.t("Usual", "Habituelle", "いつもの"), lettres: "Abc 123" }]
                            .concat(f.e && f.e.polices.atkinson ? [{ v: "atkinson", label: "Atkinson Hyperlegible", lettres: "Abc 123", famille: "Atkinson Hyperlegible Next" }] : [])
                            .concat(f.e && f.e.polices.opendyslexic ? [{ v: "opendyslexic", label: "OpenDyslexic", lettres: "Abc 123", taille: 18, famille: "OpenDyslexic" }] : []) }
                }
            }

            Rubrique { text: f.t("Colors for color blindness", "Couleurs pour les daltoniens", "色覚のための色補正") }
            Groupe { pal: f.pal; width: parent.width
                Reglage { id: rd; titre: f.t("Correction", "Correction", "色の補正")
                    detail: f.t("Changes the colors of the whole screen", "Change les couleurs de tout l’écran", "画面全体の色を変えます")
                    info: f.t("Pick the kind that fits you, and look at the colors below.", "Choisis celle qui te convient, et regarde les couleurs juste dessous.", "合うものを選び、下の色を見て確かめてください。")
                    Choix { sujet: f.t("Colors for color blindness", "Couleurs pour les daltoniens", "色覚のための色補正"); courant: f.e ? f.e.daltonisme : ""; onChoisi: v => f.choisir("daltonisme", v)
                        options: [{ v: "aucun", label: f.t("None", "Aucune", "なし"), couleurs: [1, 1, 1] },
                                  { v: "protanopie", label: f.t("Little red", "Peu de rouge", "赤が弱い"), note: f.t("Protanopia", "Protanopie", "1型"), couleurs: [0, 1, 1] },
                                  { v: "deuteranopie", label: f.t("Little green", "Peu de vert", "緑が弱い"), note: f.t("Deuteranopia", "Deutéranopie", "2型"), couleurs: [1, 0, 1] },
                                  { v: "tritanopie", label: f.t("Little blue", "Peu de bleu", "青が弱い"), note: f.t("Tritanopia", "Tritanopie", "3型"), couleurs: [1, 1, 0] }] }
                }
                Reglage { titre: f.t("Try it", "Essaie", "確かめる"); detail: f.t("Can you tell these colors apart?", "Distingues-tu bien ces couleurs ?", "色を見分けられますか？")
                    Row { width: f.largeurVignette * 4 + 30
                        Repeater { model: [{ c: "#e53935", n: f.t("Red", "Rouge", "赤") }, { c: "#fb8c00", n: f.t("Orange", "Orange", "橙") }, { c: "#fdd835", n: f.t("Yellow", "Jaune", "黄") }, { c: "#43a047", n: f.t("Green", "Vert", "緑") },
                                            { c: "#00acc1", n: f.t("Cyan", "Cyan", "水色") }, { c: "#1e5bd8", n: f.t("Blue", "Bleu", "青") }, { c: "#8e24aa", n: f.t("Purple", "Violet", "紫") }, { c: "#ec407a", n: f.t("Pink", "Rose", "ピンク") }]
                            Column { required property var modelData; width: parent.width / 8; spacing: 6; topPadding: 4; bottomPadding: 2
                                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 34; height: 34; radius: 17; color: modelData.c; border { width: 1; color: Qt.alpha(f.pal.texte, .22) } }
                                Text { width: parent.width; text: modelData.n; horizontalAlignment: Text.AlignHCenter; color: f.doux; font { pixelSize: 12; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } }
                            }
                        }
                    }
                }
            }

            Repeater { model: f.e ? f.e.souris : []
                Column { id: sm; required property var modelData; width: pile.width; spacing: 10
                    Rubrique { text: f.e.souris.length > 1 ? sm.modelData.nom : f.t("Mouse", "Souris", "マウス"); width: parent.width; elide: Text.ElideRight }
                    Groupe { pal: f.pal; width: parent.width
                        Reglage { id: rv; titre: f.t("Pointer speed", "Vitesse du pointeur", "ポインターの速さ")
                            detail: f.t("How far the pointer goes when you move the mouse", "Jusqu’où va le pointeur quand tu bouges la souris", "マウスを動かしたときのポインターの進み方")
                            Choix { largeur: 88; sujet: rv.titre; courant: f.proche(sm.modelData.vitesse, [-0.6, -0.3, 0, 0.3, 0.6]); options: f.vitesses; onChoisi: v => f.souris(sm.modelData.id, "vitesse", v) } }
                        Reglage { id: rs; titre: f.t("Scroll speed", "Vitesse de défilement", "スクロールの速さ")
                            detail: f.t("How fast pages move with the wheel", "À quelle vitesse les pages avancent avec la molette", "ホイールでページが動く速さ")
                            Choix { largeur: 88; sujet: rs.titre; courant: f.proche(sm.modelData.defilement, [0.5, 0.75, 1, 1.5, 2.5]); options: f.defilements; onChoisi: v => f.souris(sm.modelData.id, "defilement", v) } }
                        Reglage { id: rn; glyphe: "souris"; teinte: "bleu"; titre: f.t("Natural scrolling", "Défilement naturel", "ナチュラルスクロール")
                            detail: f.t("The page follows your finger, like on a phone", "La page suit le doigt, comme sur un téléphone", "スマートフォンのように、ページが指に付いてきます")
                            Bascule { etat: sm.modelData.naturel; Accessible.name: rn.titre; onDemande: v => f.souris(sm.modelData.id, "naturel", v) } }
                        Reglage { id: rj; glyphe: "manette"; teinte: "violet"; titre: f.t("Gaming pointer", "Pointeur « jeu »", "ゲーム用ポインター")
                            detail: f.t("No acceleration: the pointer moves exactly like your hand", "Sans accélération : le pointeur suit ta main au millimètre", "加速なし。ポインターが手の動きどおりに動きます")
                            info: f.t("Best for games and precise work. Turn it off if the pointer feels slow on a big screen.", "Idéal pour les jeux et les travaux précis. Désactive-le si le pointeur te semble lent sur un grand écran.", "ゲームや細かい作業に向いています。大きな画面でポインターが遅く感じるときはオフにしてください。")
                            Bascule { etat: sm.modelData.plate; Accessible.name: rj.titre; onDemande: v => f.souris(sm.modelData.id, "plate", v) } }
                    }
                }
            }

            Rubrique { text: f.t("Help", "Aides", "補助機能") }
            Groupe { pal: f.pal; width: parent.width
                Reglage { id: ra; glyphe: "vent"; teinte: "lagon"; titre: f.t("Reduce animations", "Réduire les animations", "アニメーションを減らす")
                    detail: f.t("Calmer for the eyes: windows appear at once", "Plus calme pour les yeux : les fenêtres apparaissent d’un coup", "目にやさしく、ウィンドウがすぐに表示されます")
                    Bascule { etat: !!f.e && f.e.animations === "reduites"; Accessible.name: ra.titre; onDemande: v => f.regler("animations", v === "oui" ? "reduites" : "normales") }
                }
                Reglage { id: rl; glyphe: "loupe"; teinte: "bleu"; titre: f.t("Screen magnifier", "Loupe de l’écran", "画面拡大鏡")
                    detail: f.t("Zooms into a part of the screen", "Agrandit une partie de l’écran", "画面の一部を拡大します")
                    dessous: Flow { width: parent.width; spacing: 8; topPadding: 2; visible: !!f.e && f.e.loupe; height: visible ? implicitHeight : 0
                        Touche { touches: "Win  +"; effet: f.t("zoom in", "agrandir", "拡大"); rightPadding: 8 }
                        Touche { touches: "Win  −"; effet: f.t("zoom out", "réduire", "縮小"); rightPadding: 8 }
                        Touche { touches: "Win  0"; effet: f.t("normal size", "taille normale", "元に戻す") }
                    }
                    Bascule { etat: !!f.e && f.e.loupe; Accessible.name: rl.titre; onDemande: v => f.regler("loupe", v) }
                }
                Reglage { id: re; visible: !!f.e && f.e.lecteur.disponible; glyphe: "son"; teinte: "violet"; titre: f.t("Screen reader", "Lecteur d’écran", "スクリーンリーダー")
                    detail: f.t("Reads aloud what is on the screen", "Lit à voix haute ce qui est à l’écran", "画面の内容を声で読み上げます")
                    Bascule { etat: !!f.e && f.e.lecteur.actif; Accessible.name: re.titre; onDemande: v => f.regler("lecteur", v) }
                }
            }
        }
    }

    // Un problème se voit où qu'on soit dans la page, sans rien déplacer
    Rectangle {
        id: avis
        readonly property bool montre: f.message !== "" && !f.occupe
        readonly property var mots: ({
            erreur: [f.t("That didn’t work", "Ça n’a pas marché", "うまくいきませんでした"), f.t("Try again in a moment.", "Réessaie dans un instant.", "しばらくしてからもう一度お試しください。")],
            absente: [f.t("Nothing was changed", "Rien n’a changé", "変更していません"), f.t("This font is not on this computer.", "Cette police n’est pas sur cet ordinateur.", "このフォントはこのコンピューターにありません。")],
            illisible: [f.t("Can’t read the current settings", "Impossible de lire les réglages actuels", "現在の設定を読み取れません"), f.t("You can still try a change.", "Tu peux quand même essayer un changement.", "変更はお試しいただけます。")]
        })[f.message] ?? dernier
        property var dernier: ["", ""]
        onMotsChanged: dernier = mots
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 28; rightMargin: 28; bottomMargin: montre ? 20 : 12 }
        height: lg.height; radius: 16; color: Qt.tint(f.pal.fond, Qt.alpha(f.pal.alerte, .14)); border { width: 1; color: Qt.alpha(f.pal.alerte, .55) }
        opacity: montre ? 1 : 0; visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Systeme.entree } }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: Systeme.entree; easing.type: Easing.OutCubic } }
        Ligne { id: lg; pal: f.pal; glyphe: "alerte"; teinte: "orange"; titre: avis.mots[0]; detail: avis.mots[1]; couleurDetail: Qt.alpha(f.pal.texte, .8); Accessible.role: Accessible.AlertMessage }
    }
}

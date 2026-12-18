import QtQuick
import QtQuick.Controls.Basic
// La touche à droite d’Espace dit quel clavier c’est ; la disposition, les langues et un essai dessous
Etape {
    id: p
    function entrer() { capteur.forceActiveFocus(); }
    titre: f.t("Your keyboard", "Ton clavier", "キーボード")
    phrase: f.toucheVue === "jis" ? f.t("Japanese keyboard detected and set up.", "Clavier japonais reconnu et configuré.", "日本語キーボードを検出し、設定しました。")
          : f.toucheVue ? f.t("Not a Japanese keyboard. Check the layout below.", "Ce n’est pas un clavier japonais. Vérifie la disposition ci-dessous.", "日本語キーボードではありません。下の配列を確認してください。")
          : f.t("Press the key just to the right of the space bar.", "Appuie sur la touche juste à droite de la barre Espace.", "スペースキーのすぐ右にあるキーを押してください。")

    Item { id: capteur; focus: true
        // Touche à droite d’Espace : 変換 (code 100) sur un clavier japonais, Alt droite ou autre ailleurs.
        Keys.onPressed: ev => {
            const f = p.f, k = ev.nativeScanCode;
            if (k === 100 || k === 101 || k === 102) { f.toucheVue = "jis"; f.disposition = "jp"; f.variante = ""; if (!f.langues.includes("ja")) f.langues = f.langues.concat(["ja"]); f.appliquerClavier(); ev.accepted = true; }
            else if (k === 108 || k === 134 || k === 135 || k === 105) { f.toucheVue = "autre"; if (f.disposition === "jp") { f.disposition = "us"; f.variante = ""; f.appliquerClavier(); } ev.accepted = true; }
        }
    }

    // Deux rangées de touches qui se fondent vers les bords
    component Touche: Rectangle {
        property real force: 1
        height: 46; radius: 11; opacity: force
        color: p.f.sombre ? Qt.alpha("white", .10) : Qt.alpha("white", .75); border { width: 1; color: Qt.alpha(p.f.pal.texte, .13) }
    }
    function fondu(x) { return Math.max(0, 1 - Math.abs(x - 412) / 440); }
    Item {
        id: touches
        readonly property int bas: p.f.serre ? 0 : 52
        y: -8; width: parent.width; height: bas + 46
        Repeater { model: p.f.serre ? 0 : 13; Touche { required property int index; x: 22 + index * 60; width: 54; force: .65 * p.fondu(x + 27) } }
        Repeater { model: [[18, 70], [94, 54], [154, 54], [214, 60], [280, 262], [616, 54], [676, 54], [736, 54]]; Touche { required property var modelData; x: modelData[0]; y: touches.bas; width: modelData[1]; force: modelData[1] > 200 ? 1 : p.fondu(x + width / 2) } }
        Image { id: lueur; x: 509; y: touches.bas - 28; width: 140; height: 110; source: "dessins/lueur.svg"; sourceSize: Qt.size(140, 110)
            // Trois battements pour attirer l'œil, puis plus rien ne bouge
            SequentialAnimation { running: p.active && !p.f.toucheVue && p.f.pal.k > 0; loops: 3
                OpacityAnimator { target: lueur; from: 1; to: .25; duration: 700; easing.type: Easing.InOutSine }
                OpacityAnimator { target: lueur; from: .25; to: 1; duration: 700; easing.type: Easing.InOutSine } } }
        Rectangle { x: 548; y: touches.bas; width: 62; height: 46; radius: 11
            gradient: Gradient { GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
            border { width: 1; color: Qt.alpha("white", .24) }
            Dessin { anchors.centerIn: parent; visible: p.f.toucheVue === "autre"; nom: "coche"; taille: 20 }
            Text { anchors.centerIn: parent; visible: p.f.toucheVue !== "autre"; text: p.f.toucheVue === "jis" ? "変換" : "?"; color: "white"; font { pixelSize: p.f.toucheVue === "jis" ? 16 : 19; weight: Font.Bold; hintingPreference: Font.PreferNoHinting } } }
    }

    Grid {
        id: grille
        y: touches.height + 14; columns: 4; spacing: 12
        Repeater { model: p.f.dispositions
            Choix { id: dp; required property var modelData
                width: 197; height: 54; rayon: 14; pal: p.f.pal; focusPolicy: Qt.TabFocus; text: modelData.n; choisie: p.f.disposition === modelData.c && p.f.variante === modelData.v
                Accessible.description: modelData.s
                onClicked: { p.f.disposition = modelData.c; p.f.variante = modelData.v; p.f.appliquerClavier(); capteur.forceActiveFocus(); }
                contentItem: Item {
                    Texte { pal: p.f.pal; y: 9; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: dp.text; h: 19; font.weight: 650; elide: Text.ElideRight; wrapMode: Text.NoWrap }
                    Texte { pal: p.f.pal; second: true; y: 28; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: dp.modelData.s; px: 13; h: 17; elide: Text.ElideRight; wrapMode: Text.NoWrap } } } }
    }
    Carte {
        id: ecrire
        y: grille.y + 120 + 16; width: parent.width; height: 108; pal: p.f.pal
        Texte { pal: p.f.pal; x: 18; height: 54; verticalAlignment: Text.AlignVCenter; text: p.f.t("I also type in", "J’écris aussi en", "次の言語も入力する"); font.weight: 650 }
        Row { anchors { right: parent.right; rightMargin: 12 } y: 10; spacing: 8
            Repeater { model: [{ c: "ja", n: "日本語" }, { c: "ko", n: "한국어" }]
                Choix { id: lg; required property var modelData
                    width: 84; height: 34; rayon: 17; pal: p.f.pal; focusPolicy: Qt.TabFocus; text: modelData.n; choisie: p.f.langues.includes(modelData.c); Accessible.role: Accessible.CheckBox
                    onClicked: { p.f.langues = choisie ? p.f.langues.filter(x => x !== modelData.c) : p.f.langues.concat([modelData.c]); p.f.appliquerClavier(); capteur.forceActiveFocus(); }
                    contentItem: Text { text: lg.text; color: p.f.pal.texte; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font { pixelSize: 14; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting } } } } }
        Rectangle { x: 18; y: 54; width: parent.width - 36; height: 1; color: Qt.alpha(p.f.pal.texte, .08) }
        TextField { id: essai; x: 2; y: 55; width: parent.width - 4; height: 51; leftPadding: 16; rightPadding: 16; topPadding: 0; bottomPadding: 0; verticalAlignment: TextInput.AlignVCenter; color: p.f.pal.texte; font { pixelSize: 15; weight: Font.Medium; hintingPreference: Font.PreferNoHinting }
            placeholderText: p.f.t("Try typing here", "Essaie de taper ici", "ここで入力を試す"); placeholderTextColor: Qt.alpha(p.f.pal.texte, p.f.pal.texte.hslLightness > .5 ? .64 : .78)
            background: Rectangle { anchors { fill: parent; margins: 3 } radius: 13; color: "transparent"; border { width: essai.activeFocus ? 2 : 0; color: "#5b7dff" } } }
    }
    Texte { pal: p.f.pal; second: true; y: ecrire.y + ecrire.height + (p.f.serre ? 12 : 16); width: parent.width; horizontalAlignment: Text.AlignHCenter; px: 13; h: 18; textFormat: Text.StyledText; opacity: p.f.langues.length > 0 ? 1 : 0
        Behavior on opacity { OpacityAnimator { duration: p.f.pal.k * 200 } }
        text: p.f.disposition === "jp" ? p.f.t("<b>変換</b> Japanese &nbsp; · &nbsp; <b>無変換</b> Latin letters &nbsp; · &nbsp; <b>半角/全角</b> or <b>Win + Space</b> to switch", "<b>変換</b> japonais &nbsp; · &nbsp; <b>無変換</b> lettres latines &nbsp; · &nbsp; <b>半角/全角</b> ou <b>Win + Espace</b> pour basculer", "<b>変換</b> 日本語 &nbsp; · &nbsp; <b>無変換</b> 英数 &nbsp; · &nbsp; <b>半角/全角</b> または <b>Win + Space</b> で切り替え")
            : p.f.t("<b>Win + Space</b> or <b>Alt + `</b> to switch language", "<b>Win + Espace</b> ou <b>Alt + `</b> pour changer de langue", "<b>Win + Space</b> または <b>Alt + `</b> で言語を切り替え") }
}

import QtQuick

// Un clavier dessiné : les touches de `allumees` (["Meta", "Shift", "T"]) s'allument. Trois dispositions : azerty, qwerty, jis.
Item {
    id: c
    property var app
    property string disposition: "qwerty"
    property var allumees: []
    readonly property real u: Math.min(36, width / 18.3)
    implicitWidth: 18.3 * u; implicitHeight: 6.4 * u

    // Chaque touche : [légende, légende avec Maj, largeur, hauteur]
    function modele(d) {
        const out = [];
        const rang = (y, items, x) => { x = x || 0; for (const it of items) { if (typeof it === "number") x += it; else { out.push({ x: x, y: y, w: it[2] || 1, h: it[3] || 1, b: it[0], s: it[1] || "" }); x += it[2] || 1; } } };
        const L = s => s.split("").map(ch => [ch]);
        const fn = []; for (let i = 1; i <= 12; i++) fn.push(["F" + i]);
        rang(0, [["Esc"], 1].concat(fn.slice(0, 4), [.5], fn.slice(4, 8), [.5], fn.slice(8, 12)));
        rang(0, [["Print"]], 15.3);
        rang(1.4, [["Del"], ["PgUp"], ["PgDown"]], 15.3);
        rang(4.4, [1, ["Up"]], 15.3); rang(5.4, [["Left"], ["Down"], ["Right"]], 15.3);
        const bas = (altgr) => [["Ctrl", "", 1.25], ["Meta", "", 1.25], ["Alt", "", 1.25], ["Space", "", 6.25], [altgr, "", 1.25], ["Meta", "", 1.25], ["Menu", "", 1.25], ["Ctrl", "", 1.25]];
        if (d === "azerty") {
            rang(1.4, [["²"], ["&", "1"], ["é", "2"], ['"', "3"], ["'", "4"], ["(", "5"], ["-", "6"], ["è", "7"], ["_", "8"], ["ç", "9"], ["à", "0"], [")", "°"], ["=", "+"], ["Backspace", "", 2]]);
            rang(2.4, [["Tab", "", 1.5]].concat(L("AZERTYUIOP"), [["^", "¨"], ["$", "£"], ["Enter", "", 1.5, 2]]));
            rang(3.4, [["Caps", "", 1.5]].concat(L("QSDFGHJKLM"), [["ù", "%"], ["*", "µ"]]));
            rang(4.4, [["Shift", "", 1.25], ["<", ">"]].concat(L("WXCVBN"), [[",", "?"], [";", "."], [":", "/"], ["!", "§"], ["Shift", "", 2.75]]));
            rang(5.4, bas("AltGr"));
        } else if (d === "jis") {
            rang(1.4, [["Zenkaku"], ["1", "!"], ["2", '"'], ["3", "#"], ["4", "$"], ["5", "%"], ["6", "&"], ["7", "'"], ["8", "("], ["9", ")"], ["0"], ["-", "="], ["^", "~"], ["¥", "|"], ["Backspace"]]);
            rang(2.4, [["Tab", "", 1.5]].concat(L("QWERTYUIOP"), [["@", "`"], ["[", "{"], ["Enter", "", 1.5, 2]]));
            rang(3.4, [["Caps", "", 1.5]].concat(L("ASDFGHJKL"), [[";", "+"], [":", "*"], ["]", "}"]]));
            rang(4.4, [["Shift", "", 2.25]].concat(L("ZXCVBNM"), [[",", "<"], [".", ">"], ["/", "?"], ["\\", "_"], ["Shift", "", 1.75]]));
            rang(5.4, [["Ctrl", "", 1.25], ["Meta", "", 1.25], ["Alt", "", 1.25], ["Muhenkan", "", 1.25], ["Space", "", 4.5], ["Henkan", "", 1.25], ["Kana", "", 1.25], ["Menu", "", 1.5], ["Ctrl", "", 1.5]]);
        } else {
            rang(1.4, [["`", "~"], ["1", "!"], ["2", "@"], ["3", "#"], ["4", "$"], ["5", "%"], ["6", "^"], ["7", "&"], ["8", "*"], ["9", "("], ["0", ")"], ["-", "_"], ["=", "+"], ["Backspace", "", 2]]);
            rang(2.4, [["Tab", "", 1.5]].concat(L("QWERTYUIOP"), [["[", "{"], ["]", "}"], ["\\", "|", 1.5]]));
            rang(3.4, [["Caps", "", 1.75]].concat(L("ASDFGHJKL"), [[";", ":"], ["'", '"'], ["Enter", "", 2.25]]));
            rang(4.4, [["Shift", "", 2.25]].concat(L("ZXCVBNM"), [[",", "<"], [".", ">"], ["/", "?"], ["Shift", "", 2.75]]));
            rang(5.4, bas("Alt"));
        }
        return out;
    }
    // Les touches à allumer : celles du raccourci ; un caractère qui demande Maj sur ce clavier allume aussi Maj.
    function actives(touches, tous) {
        const set = touches.slice();
        for (const t of touches) {
            if (tous.some(k => k.b === t)) continue;
            if (tous.some(k => k.s === t)) set.push("Shift");
        }
        return set;
    }
    function nom(k) {
        const m = { Meta: "Super", Shift: "⇧", Caps: "⇪", Tab: "⇥", Backspace: "⌫", Enter: "⏎", Space: "", Up: "↑", Down: "↓", Left: "←", Right: "→", Zenkaku: "半/全", Muhenkan: "無変換", Henkan: "変換", Kana: "かな", PgDown: "PgDn",
            Esc: app.t("Esc", "Échap", "Esc"), Print: app.t("Print", "Impr", "Print"), Del: app.t("Del", "Suppr", "Del") };
        return m[k] !== undefined ? m[k] : k;
    }

    readonly property var touchesDessin: modele(disposition)
    readonly property var lumiere: actives(allumees, touchesDessin)

    Repeater {
        model: c.touchesDessin
        delegate: Item {
            id: k
            required property var modelData
            readonly property bool allume: c.lumiere.indexOf(modelData.b) >= 0 || (modelData.s !== "" && c.lumiere.indexOf(modelData.s) >= 0 && c.allumees.indexOf(modelData.b) < 0 && !c.touchesDessin.some(z => z.b === modelData.s))
            x: modelData.x * c.u; y: modelData.y * c.u; width: modelData.w * c.u; height: modelData.h * c.u
            Rectangle {
                id: halo
                anchors { fill: face; margins: -c.u * .16 }
                radius: face.radius + c.u * .16
                color: c.app.pal.accent
                property real pouls: .35
                opacity: k.allume ? pouls : 0
                visible: opacity > 0
                SequentialAnimation on pouls { running: k.allume; loops: Animation.Infinite
                    NumberAnimation { to: .6; duration: 700; easing.type: Easing.InOutSine }
                    NumberAnimation { to: .25; duration: 700; easing.type: Easing.InOutSine } }
                Behavior on opacity { enabled: !k.allume; NumberAnimation { duration: 220 } }
            }
            Rectangle {
                id: face
                anchors { fill: parent; margins: c.u * .05 }
                radius: c.u * .2
                color: k.allume ? c.app.pal.accent : Qt.alpha(c.app.pal.texte, .07)
                border { width: 1; color: k.allume ? Qt.alpha("white", .55) : Qt.alpha(c.app.pal.texte, .16) }
                scale: k.allume ? 1.07 : 1
                Behavior on color { ColorAnimation { duration: 160 } }
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                Text {
                    visible: modelData.s !== "" && !/^[A-Z]$/.test(modelData.b)
                    anchors { left: parent.left; top: parent.top; leftMargin: c.u * .12; topMargin: c.u * .06 }
                    text: modelData.s; font.pixelSize: c.u * .27; color: k.allume ? "white" : Qt.alpha(c.app.pal.texte, .55)
                }
                Text {
                    anchors { fill: parent; margins: c.u * .06 }
                    anchors.topMargin: modelData.s !== "" && !/^[A-Z]$/.test(modelData.b) ? c.u * .22 : c.u * .06
                    text: c.nom(modelData.b)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: modelData.s !== "" && !/^[A-Z]$/.test(modelData.b) ? Text.AlignBottom : Text.AlignVCenter
                    font.pixelSize: modelData.b.length > 3 ? c.u * .26 : c.u * .38; font.weight: Font.Medium
                    fontSizeMode: Text.Fit; minimumPixelSize: 6
                    color: k.allume ? "white" : Qt.alpha(c.app.pal.texte, .85)
                    elide: Text.ElideNone
                }
            }
        }
    }
}

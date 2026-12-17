import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
// De petits bureaux dessinés d’avance (apercu.h) : clair, sombre ou automatique, avec le Dock ou la barre choisie dessous
Etape {
    id: p
    titre: f.t("Appearance", "Apparence", "外観")
    phrase: f.t("You can change it any time in Settings.", "Modifiable à tout moment dans les Réglages.", "設定からいつでも変更できます。")
    component Bureau: Image { required property string dessin; readonly property real e: Screen.devicePixelRatio; source: "image://apercu/" + dessin; sourceSize: Qt.size(Math.round(width * e), Math.round(height * e)); asynchronous: true; retainWhileLoading: true }

    Row { spacing: 16
        Repeater { model: [{ c: "clair", n: p.f.t("Light", "Clair", "ライト") }, { c: "sombre", n: p.f.t("Dark", "Sombre", "ダーク") }, { c: "auto", n: p.f.t("Automatic", "Automatique", "自動") }]
            AbstractButton { id: th; required property var modelData; readonly property bool choisi: p.f.theme === modelData.c
                width: 264; height: 190; padding: 0; text: modelData.n
                Accessible.role: Accessible.RadioButton; Accessible.name: text; Accessible.checkable: true; Accessible.checked: choisi
                Keys.onReturnPressed: click()
                onClicked: { p.f.theme = modelData.c; Systeme.executer("theme", ["/usr/libexec/tippos/apparence", modelData.c]); }
                scale: down ? .985 : 1
                Behavior on scale { ScaleAnimator { duration: p.f.pal.k * 120; easing.type: Easing.OutCubic } }
                contentItem: Item {
                    Rectangle { x: -5; y: -5; width: 274; height: 166; radius: 19; color: "transparent"; border { width: 2; color: th.choisi ? "#5b7dff" : Qt.alpha(p.f.pal.texte, .7) } opacity: th.choisi || th.visualFocus ? 1 : 0; Behavior on opacity { OpacityAnimator { duration: p.f.pal.k * 120 } } }
                    Bureau { width: 264; height: 156; dessin: th.modelData.c + "/dock/bureau" }
                    Bureau { width: 264; height: 156; dessin: th.modelData.c + "/barre/bureau"; opacity: p.f.barre === "windows" ? 1 : 0; Behavior on opacity { OpacityAnimator { duration: p.f.pal.k * 200 } } }
                    Texte { pal: p.f.pal; y: 170; width: parent.width; horizontalAlignment: Text.AlignHCenter; h: 20; text: th.text; font.weight: 650; opacity: th.choisi || th.hovered ? 1 : .7 }
                }
            } } }
    Row { y: 238; spacing: 16
        Repeater { model: [{ c: "dock", i: "dock", n: p.f.t("Dock", "Dock", "Dock"), d: p.f.t("Floating glass, slim bar on top", "Verre flottant, barre fine en haut", "浮かぶガラスと上部の細いバー") }, { c: "windows", i: "barre", n: p.f.t("Taskbar", "Barre des tâches", "タスクバー"), d: p.f.t("A single bar at the bottom", "Une seule barre, en bas", "下に1本だけのバー") }]
            Choix { id: cb; required property var modelData; width: 404; height: 92; pal: p.f.pal; text: modelData.n; choisie: p.f.barre === modelData.c; Accessible.description: modelData.d
                onClicked: { p.f.barre = modelData.c; Systeme.executer("barre", ["/usr/libexec/tippos/barre", modelData.c]); }
                contentItem: Item {
                    Bureau { x: 12; y: 12; width: 152; height: 68; dessin: (p.f.theme === "clair" || p.f.theme === "auto" && !p.f.sombre ? "clair/" : "sombre/") + cb.modelData.i + "/bas" }
                    Column { x: 182; width: parent.width - 196; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                        Texte { pal: p.f.pal; width: parent.width; h: 20; text: cb.modelData.n; font.weight: 650 }
                        Texte { pal: p.f.pal; second: true; width: parent.width; px: 13; h: 18; text: cb.modelData.d } } } } } }
}

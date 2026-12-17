import QtQuick
// Les raccourcis, en vraies touches
Etape {
    id: p
    titre: f.t("You’re all set", "C’est prêt", "準備完了")
    phrase: f.t("The shortcuts you already know.", "Les raccourcis que tu connais déjà.", "おなじみのショートカットがそのまま使えます。")
    readonly property var raccourcis: [ [f.t("Start menu", "Menu Démarrer", "スタートメニュー"), "Win"], [f.t("Files", "Fichiers", "エクスプローラー"), "Win", "E"], [f.t("Clipboard history", "Historique du presse-papiers", "クリップボードの履歴"), "Win", "V"], [f.t("Screenshot", "Capture d’écran", "スクリーンショット"), "Win", "Shift", "S"], [f.t("All windows", "Toutes les fenêtres", "タスクビュー"), "Win", "Tab"],
        [f.t("Task Manager", "Gestionnaire des tâches", "タスクマネージャー"), "Ctrl", "Shift", "Esc"], [f.t("Snap windows", "Ancrer les fenêtres", "ウィンドウのスナップ"), "Win", "←", "→", "↑"], [f.t("Emoji", "Emoji", "絵文字"), "Win", "."], [f.t("Settings", "Réglages", "設定"), "Win", "I"], [f.t("Lock", "Verrouiller", "ロック"), "Win", "L"] ]
    Carte { width: parent.width; height: 276; pal: p.f.pal
        Repeater { model: p.raccourcis
            Item { id: r; required property int index; required property var modelData; readonly property int rang: index % 5
                x: index < 5 ? 20 : 432; y: 8 + rang * 52; width: 372; height: 52
                Rectangle { visible: r.rang > 0; width: parent.width; height: 1; color: Qt.alpha(p.f.pal.texte, .08) }
                Texte { pal: p.f.pal; height: parent.height; width: parent.width - caps.width - 10; verticalAlignment: Text.AlignVCenter; text: r.modelData[0]; font.weight: Font.DemiBold; elide: Text.ElideRight; wrapMode: Text.NoWrap }
                Row { id: caps; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 5
                    Repeater { model: r.modelData.slice(1)
                        Rectangle { id: tc; required property string modelData; width: Math.max(28, Math.ceil(nom.implicitWidth) + 18); height: 28; radius: 8; border { width: 1; color: Qt.alpha(p.f.pal.texte, p.f.sombre ? .13 : .12) }
                            gradient: Gradient { GradientStop { position: 0; color: p.f.sombre ? Qt.alpha("white", .17) : "white" } GradientStop { position: 1; color: p.f.sombre ? Qt.alpha("white", .09) : "#eff1f7" } }
                            Texte { id: nom; pal: p.f.pal; anchors.centerIn: parent; text: tc.modelData; px: 13; font.weight: Font.DemiBold; wrapMode: Text.NoWrap } } } }
            } }
    }
    Texte { pal: p.f.pal; second: true; y: 302; width: parent.width; horizontalAlignment: Text.AlignHCenter; h: 22
        text: p.f.t("Windows programs (.exe) open with a double-click.\nUpdates install on their own.", "Les programmes Windows (.exe) s’ouvrent d’un double-clic.\nLes mises à jour se font toutes seules.", "Windows のプログラム（.exe）はダブルクリックで開きます。\n更新は自動で行われます。") }
}

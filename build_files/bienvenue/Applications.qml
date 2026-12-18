import QtQuick
import QtQuick.Controls.impl
// Seize applis d’un coup d'œil
Etape {
    id: p
    titre: f.t("Add your apps", "Ajoute tes applis", "アプリを追加")
    phrase: f.t("Nothing is preselected. They install in the background.", "Rien n’est coché d’avance. Elles s’installent en arrière-plan.", "何も選択されていません。バックグラウンドでインストールされます。")
    Grid { columns: 4; spacing: 12
        Repeater { model: p.f.catalogue
            Choix { id: a; required property var modelData; width: 197; height: 84; rayon: 16; pal: p.f.pal; text: modelData.n; choisie: p.f.applis.includes(modelData.id)
                Accessible.role: Accessible.CheckBox; Accessible.name: text; Accessible.checkable: true; Accessible.checked: choisie; Accessible.description: modelData.d
                onClicked: p.f.applis = choisie ? p.f.applis.filter(x => x !== modelData.id) : p.f.applis.concat([modelData.id])
                contentItem: Item {
                    IconImage { x: 14; y: 20; width: 44; height: 44; name: a.modelData.i ?? a.modelData.id; source: a.modelData.s ?? ""; sourceSize: Qt.size(88, 88) }
                    Column { x: 70; width: 197 - 70 - 10; anchors.verticalCenter: parent.verticalCenter; spacing: 1
                        Texte { pal: p.f.pal; width: parent.width; h: 19; text: a.modelData.n; font.weight: 650; elide: Text.ElideRight; wrapMode: Text.NoWrap }
                        Texte { pal: p.f.pal; second: true; width: parent.width; px: 13; h: 16; text: a.modelData.d } }
                    Coche { x: 45; y: 49; pal: p.f.pal; opacity: a.choisie ? 1 : 0; scale: a.choisie ? 1 : .6
                        Behavior on opacity { OpacityAnimator { duration: p.f.pal.k * 120 } }
                        Behavior on scale { ScaleAnimator { duration: p.f.pal.k * 200; easing.type: Easing.OutCubic } } } } } }
    }
}

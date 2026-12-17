// TippOS : Réglages rapides
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils
import org.kde.plasma.landingpage.kcm

KCMUtils.SimpleKCM {
    id: root

    readonly property real echelle: Kirigami.Theme.defaultFont.pointSize / 10
    readonly property string langue: Qt.locale().name.substring(0, 2)
    function t(en, fr, ja) { return langue === "fr" ? fr : langue === "ja" ? ja : en }
    readonly property var reglages: kcm.globalsSettings

    implicitWidth: Kirigami.Units.gridUnit * 40
    implicitHeight: Kirigami.Units.gridUnit * 33
    leftPadding: 28 * echelle
    rightPadding: 28 * echelle
    topPadding: 0
    bottomPadding: 28 * echelle

    function theme(auto, paquet) {
        reglages.automaticLookAndFeel = auto;
        if (!auto) reglages.lookAndFeelPackage = paquet;
        kcm.save();
    }

    component Intertitre: Mot {
        Layout.fillWidth: true
        Layout.leftMargin: 4 * root.echelle
        Layout.topMargin: Math.round(20 * root.echelle)
        Layout.bottomMargin: Math.round(9 * root.echelle)
        taille: 14
        font.weight: 650
        opacity: .62
        Accessible.role: Accessible.Heading
    }

    ColumnLayout {
        spacing: 0

        Intertitre {
            Layout.topMargin: Math.round(10 * root.echelle)
            text: root.t("Theme", "Thème", "テーマ")
        }
        Carte {
            Layout.fillWidth: true
            implicitHeight: themes.implicitHeight + 36 * root.echelle
            Flow {
                id: themes
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 * root.echelle }
                spacing: 22 * root.echelle

                LookAndFeelBox {
                    text: packageId === "org.tippos.light" ? root.t("Light", "Clair", "ライト") : nomTheme
                    choixTexte: root.t("Choose another light theme", "Choisir un autre thème clair", "別のライトテーマを選ぶ")
                    packageId: root.reglages.defaultLightLookAndFeel
                    variant: LookAndFeel.Variant.Light
                    choisi: !root.reglages.automaticLookAndFeel && root.reglages.lookAndFeelPackage === packageId
                    onClicked: root.theme(false, packageId)
                    onAccepted: id => { root.reglages.defaultLightLookAndFeel = id; root.theme(false, id) }
                }
                LookAndFeelBox {
                    text: packageId === "org.tippos.dark" ? root.t("Dark", "Sombre", "ダーク") : nomTheme
                    choixTexte: root.t("Choose another dark theme", "Choisir un autre thème sombre", "別のダークテーマを選ぶ")
                    packageId: root.reglages.defaultDarkLookAndFeel
                    variant: LookAndFeel.Variant.Dark
                    choisi: !root.reglages.automaticLookAndFeel && root.reglages.lookAndFeelPackage === packageId
                    onClicked: root.theme(false, packageId)
                    onAccepted: id => { root.reglages.defaultDarkLookAndFeel = id; root.theme(false, id) }
                }
                LookAndFeelBox {
                    automatique: true
                    text: root.t("Automatic", "Automatique", "自動")
                    choisi: root.reglages.automaticLookAndFeel
                    onClicked: root.theme(true, "")
                    QQC2.ToolTip.text: root.t("Light by day, dark at night", "Clair le jour, sombre la nuit", "昼はライト、夜はダーク")
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
                }
            }
        }

        Intertitre { text: root.t("Files and folders", "Fichiers et dossiers", "ファイルとフォルダー") }
        Carte {
            Layout.fillWidth: true
            implicitHeight: fichiers.implicitHeight
            ColumnLayout {
                id: fichiers
                anchors { left: parent.left; right: parent.right }
                spacing: 0
                Ligne {
                    text: root.t("Open with a single click", "Ouvrir d’un seul clic", "シングルクリックで開く")
                    precision: root.t("Otherwise one click selects and two open", "Sinon, un clic sélectionne et deux ouvrent", "オフの場合は1回で選択、2回で開きます")
                    chevron: false
                    Accessible.role: Accessible.CheckBox
                    Accessible.checked: root.reglages.singleClick
                    onClicked: { root.reglages.singleClick = !root.reglages.singleClick; kcm.save() }
                    KCMUtils.SettingStateBinding { configObject: kcm.globalsSettings; settingName: "singleClick" }
                    droite: Rectangle {
                        width: Math.round(46 * root.echelle)
                        height: Math.round(28 * root.echelle)
                        radius: height / 2
                        color: Qt.alpha(Kirigami.Theme.textColor, .16)
                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            opacity: root.reglages.singleClick ? 1 : 0
                            gradient: Gradient {
                                GradientStop { position: 0; color: "#6a8dff" }
                                GradientStop { position: 1; color: "#4f6dff" }
                            }
                            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                        }
                        Kirigami.ShadowedRectangle {
                            x: root.reglages.singleClick ? parent.width - width - 3 : 3
                            y: 3
                            height: parent.height - 6
                            width: height
                            radius: height / 2
                            color: "white"
                            shadow { size: 5; yOffset: 2; color: Qt.rgba(0, 0, .08, .3) }
                            Behavior on x { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
                        }
                    }
                }
                Ligne {
                    id: anim
                    readonly property var vitesses: [
                        { f: 2, n: root.t("Slow", "Lente", "遅い") },
                        { f: 1, n: root.t("Normal", "Normale", "標準") },
                        { f: .5, n: root.t("Fast", "Rapide", "速い") },
                        { f: 0, n: root.t("None", "Aucune", "なし") }]
                    trait: true
                    text: root.t("Animations", "Animations", "アニメーション")
                    precision: root.t("Speed of effects", "Vitesse des effets", "効果の速さ")
                    valeur: vitesses.find(v => Math.abs(v.f - root.reglages.animationDurationFactor) < .01)?.n ?? root.t("Custom", "Personnalisée", "カスタム")
                    Accessible.role: Accessible.ButtonMenu
                    onClicked: menu.popup(anim, anim.width - menu.width - 8, anim.height - 8)
                    KCMUtils.SettingStateBinding { configObject: kcm.globalsSettings; settingName: "animationDurationFactor" }
                    QQC2.Menu {
                        id: menu
                        Instantiator {
                            model: anim.vitesses
                            delegate: QQC2.MenuItem {
                                required property var modelData
                                text: modelData.n
                                checkable: true
                                checked: Math.abs(modelData.f - root.reglages.animationDurationFactor) < .01
                                onTriggered: { root.reglages.animationDurationFactor = modelData.f; kcm.save() }
                            }
                            onObjectAdded: (i, o) => menu.insertItem(i, o)
                            onObjectRemoved: (i, o) => menu.removeItem(o)
                        }
                        QQC2.MenuSeparator {}
                        QQC2.MenuItem {
                            text: root.t("More settings", "Plus de réglages", "その他の設定")
                            onTriggered: kcm.openKCM("kcm_animations")
                        }
                    }
                }
            }
        }

        Intertitre { text: root.t("Go further", "Aller plus loin", "さらに設定") }
        Carte {
            Layout.fillWidth: true
            implicitHeight: plusLoin.implicitHeight
            ColumnLayout {
                id: plusLoin
                anchors { left: parent.left; right: parent.right }
                spacing: 0
                Ligne {
                    text: root.t("Wallpaper", "Fond d’écran", "壁紙")
                    precision: root.t("A picture, a slideshow or a color", "Une image, un diaporama ou une couleur", "画像、スライドショー、または単色")
                    onClicked: kcm.openKCM("kcm_wallpaper")
                }
                Ligne {
                    trait: true
                    text: root.t("Colors and themes", "Couleurs et thèmes", "色とテーマ")
                    precision: root.t("Accent color, icons, pointer", "Couleur d’accent, icônes, pointeur", "アクセントカラー、アイコン、ポインター")
                    onClicked: kcm.openKCM("kcm_colors")
                }
            }
        }
    }
}

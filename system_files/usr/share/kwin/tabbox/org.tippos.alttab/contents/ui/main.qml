// Alt+Tab de TippOS : un aperçu par fenêtre, l'icône et le titre dessous, la fenêtre choisie cerclée de bleu.
// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQuick.Window
import Qt5Compat.GraphicalEffects
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWin
import org.kde.plasma.core as PlasmaCore
import "titres.js" as Titres

KWin.TabBoxSwitcher {
    id: tabBox

    Instantiator {
        active: tabBox.visible
        delegate: PlasmaCore.Dialog {
            id: fenetre
            location: PlasmaCore.Types.Floating
            visible: true
            // À garder, même vide : sans lui, une carte graphique qui redémarre arrête KWin, donc toute la session
            onSceneGraphError: () => {}
            flags: Qt.ToolTip | Qt.X11BypassWindowManagerHint
            x: Math.round(tabBox.screenGeometry.x + (tabBox.screenGeometry.width - width) / 2)
            y: Math.round(tabBox.screenGeometry.y + (tabBox.screenGeometry.height - height) / 2)

            mainItem: FocusScope {
                id: contenu
                focus: true
                readonly property int nombre: grille.count
                readonly property real echelle: Math.max(1, Math.min(1.5, Kirigami.Theme.defaultFont.pointSize / 10))
                readonly property int placeL: tabBox.screenGeometry.width * .88
                readonly property int placeH: tabBox.screenGeometry.height * .80
                // Peu de fenêtres : grandes vignettes ; beaucoup : plus petites, jamais coupées par le bord de l'écran
                readonly property var plan: {
                    for (const l of [256, 224, 192, 168, 144]) {
                        const c = Math.min(Math.max(1, nombre), Math.max(1, Math.floor(placeL / (l + 8))));
                        const colonnes = nombre <= 5 && nombre <= c ? nombre : Math.min(c, Math.max(4, Math.ceil(Math.sqrt(nombre * 1.8))));
                        const rangs = Math.ceil(nombre / Math.max(1, colonnes)), h = Math.round((l - 20) * .6) + 20 + 36 * echelle;
                        if (rangs * (h + 8) <= placeH || l === 144) return { l: l, h: Math.round(h), c: Math.max(1, colonnes), r: rangs };
                    }
                }
                readonly property int bord: 8           // avec la marge du verre (au moins 8) et celle de la case : 24 autour des aperçus
                width: Math.max(300, plan.c * (plan.l + 8) - 8 + 2 * bord)
                height: nombre === 0 ? 120 : Math.min(placeH, plan.r * (plan.h + 8) - 8 + 2 * bord)

                GridView {
                    id: grille
                    anchors { fill: parent; margins: contenu.bord; rightMargin: contenu.bord - 8; bottomMargin: contenu.bord - 8 }
                    focus: true
                    clip: contentHeight > height + 8
                    boundsBehavior: Flickable.StopAtBounds
                    model: tabBox.model
                    currentIndex: tabBox.currentIndex
                    onCurrentIndexChanged: tabBox.currentIndex = currentIndex
                    cellWidth: contenu.plan.l + 8
                    cellHeight: contenu.plan.h + 8
                    keyNavigationWraps: true
                    highlightMoveDuration: 0
                    highlight: Item {
                        z: 0
                        Rectangle {
                            width: contenu.plan.l; height: contenu.plan.h; radius: 16
                            color: Qt.alpha(Kirigami.Theme.textColor, .13)
                            border { width: 2.5; color: "#6a8dff" }
                        }
                    }
                    delegate: MouseArea {
                        id: vignette
                        required property int index
                        required property var model
                        readonly property bool choisie: GridView.isCurrentItem
                        readonly property string nom: Titres.titre(model.caption, apercu.client?.desktopFileName, apercu.client?.resourceClass, Qt.locale().name)
                        width: contenu.plan.l; height: contenu.plan.h
                        hoverEnabled: true
                        onClicked: tabBox.model.activate(index)
                        Accessible.role: Accessible.Button; Accessible.name: nom; Accessible.selected: choisie

                        Rectangle {
                            anchors.fill: parent; radius: 16
                            color: Kirigami.Theme.textColor
                            opacity: vignette.containsMouse && !vignette.choisie ? .06 : 0
                        }
                        Item {
                            id: cadre
                            x: 10; y: 10
                            width: parent.width - 20; height: Math.round(width * .6)
                            KWin.WindowThumbnail {
                                id: apercu; anchors.fill: parent; wId: vignette.model.windowId
                                // Une fenêtre réduite perd les coins arrondis de KWin : on les redonne (même masque que la vue d'ensemble, seulement pour celles-là)
                                layer.enabled: vignette.model.minimized ?? false
                                layer.smooth: true
                                layer.effect: OpacityMask { maskSource: Rectangle { width: apercu.width; height: apercu.height; radius: 6 } }
                            }
                        }
                        Kirigami.Icon {
                            id: icone
                            anchors { left: cadre.left; top: cadre.bottom; topMargin: 10 }
                            width: 24; height: 24
                            source: vignette.model.icon
                            opacity: vignette.model.minimized ? .6 : 1
                        }
                        Text {
                            anchors { left: icone.right; leftMargin: 8; right: cadre.right; rightMargin: fermer.visible ? 30 : 0; verticalCenter: icone.verticalCenter }
                            text: vignette.nom
                            textFormat: Text.PlainText
                            elide: Text.ElideRight; maximumLineCount: 1
                            color: Kirigami.Theme.textColor
                            font { family: Kirigami.Theme.defaultFont.family; pixelSize: Math.round(14 * contenu.echelle); weight: 600; letterSpacing: -.08; hintingPreference: Font.PreferNoHinting }
                            renderType: Screen.devicePixelRatio % 1 === 0 ? Text.NativeRendering : Text.QtRendering
                        }
                        MouseArea {
                            id: fermer
                            visible: (vignette.model.closeable ?? false) && typeof tabBox.model.close !== "undefined" && (vignette.containsMouse || containsMouse)
                            anchors { right: cadre.right; verticalCenter: icone.verticalCenter }
                            width: 26; height: 26
                            hoverEnabled: true
                            onClicked: tabBox.model.close(vignette.index)
                            Accessible.role: Accessible.Button
                            Accessible.name: (Qt.locale().name.startsWith("fr") ? "Fermer " : Qt.locale().name.startsWith("ja") ? "閉じる " : "Close ") + vignette.nom
                            Accessible.onPressAction: tabBox.model.close(vignette.index)
                            Rectangle { anchors { fill: parent; margins: 1 } radius: 12; color: Qt.alpha(Kirigami.Theme.textColor, fermer.containsPress ? .26 : fermer.containsMouse ? .20 : .12) }
                            Repeater { model: [45, -45]; Rectangle { required property int modelData; anchors.centerIn: parent; width: 10; height: 1.5; radius: .75; rotation: modelData; color: Kirigami.Theme.textColor; antialiasing: true } }
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: contenu.nombre === 0
                    text: i18ndc("kwin", "@info:placeholder no entries in the task switcher", "No open windows")
                    color: Kirigami.Theme.textColor; opacity: .75
                    font { family: Kirigami.Theme.defaultFont.family; pixelSize: 15; weight: 600 }
                }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Left) grille.moveCurrentIndexLeft();
                    else if (event.key === Qt.Key_Right) grille.moveCurrentIndexRight();
                    else if (event.key === Qt.Key_Up) grille.moveCurrentIndexUp();
                    else if (event.key === Qt.Key_Down) grille.moveCurrentIndexDown();
                    else return;
                    event.accepted = true;
                }
            }
        }
    }
}

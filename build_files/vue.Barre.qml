// Vue d'ensemble de TippOS : les bureaux en haut de l'écran. D'après DesktopBar.qml de KWin (mêmes gestes, même clavier), redessiné.
// SPDX-FileCopyrightText: 2021 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
// SPDX-FileCopyrightText: 2022 ivan tkachenko <me@ratijas.tk>
// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQuick.Templates as T
import Qt5Compat.GraphicalEffects
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents
import "titres.js" as Titres

Item {
    id: bar

    readonly property real desktopHeight: 90
    readonly property real desktopWidth: Math.round(desktopHeight * targetScreen.geometry.width / targetScreen.geometry.height)
    readonly property real columnHeight: desktopHeight + 9 + 18
    readonly property int desktopCount: desktopRepeater.count
    readonly property color encre: Kirigami.Theme.textColor

    property bool verticalDesktopBar
    property KWinComponents.WindowModel windowModel
    property alias desktopModel: desktopRepeater.model
    property QtObject selectedDesktop: null
    property var heap

    implicitHeight: 20 + columnHeight + 7
    implicitWidth: desktopWidth + 40

    // Cercle d'accent : bureau affiché, choisi au clavier, survolé, ou sur lequel on s'apprête à lâcher une fenêtre
    component Anneau: Rectangle {
        property bool actif
        property bool survol
        anchors { fill: parent; margins: -5 }
        radius: 19
        color: "transparent"
        border { width: 2.5; color: "#6a8dff" }
        opacity: actif ? 1 : survol ? .5 : 0
        Behavior on opacity { NumberAnimation { duration: Math.min(120, Kirigami.Units.longDuration) } }
    }
    component Nom: Text {
        color: Kirigami.Theme.textColor
        elide: Text.ElideRight
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        font { family: Kirigami.Theme.defaultFont.family; pixelSize: 13; weight: 600; letterSpacing: -.06; hintingPreference: Font.PreferNoHinting }
        renderType: Screen.devicePixelRatio % 1 === 0 ? Text.NativeRendering : Text.QtRendering
    }

    Flickable {
        anchors.fill: parent
        leftMargin: Math.max((width - contentWidth) / 2, 20)
        rightMargin: 20
        topMargin: bar.verticalDesktopBar ? Math.max((height - contentHeight) / 2, 20) : 20
        bottomMargin: bar.verticalDesktopBar ? 20 : 0
        contentWidth: grille.width
        contentHeight: grille.height
        interactive: contentWidth + 40 > width || (bar.verticalDesktopBar && contentHeight + 40 > height)
        clip: interactive
        flickableDirection: bar.verticalDesktopBar ? Flickable.VerticalFlick : Flickable.HorizontalFlick

        Grid {
            id: grille
            spacing: 20
            columns: bar.verticalDesktopBar ? 1 : bar.desktopCount + 1

            Repeater {
                id: desktopRepeater

                Column {
                    id: delegate
                    activeFocusOnTab: true
                    width: bar.desktopWidth
                    height: bar.columnHeight
                    spacing: 9

                    required property KWinComponents.VirtualDesktop desktop
                    required property int index
                    readonly property bool choisi: activeFocus || bar.selectedDesktop === desktop

                    Accessible.role: Accessible.Button
                    Accessible.name: desktop.name

                    Keys.onEnterPressed: activate();
                    Keys.onReturnPressed: activate();
                    Keys.onSpacePressed: activate();
                    Keys.onDeletePressed: remove();
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_F2) {
                            event.accepted = true;
                            label.renommer = true;
                        }
                    }
                    Keys.onLeftPressed: nextItemInFocusChain(LayoutMirroring.enabled).forceActiveFocus(Qt.BacktabFocusReason);
                    Keys.onRightPressed: nextItemInFocusChain(!LayoutMirroring.enabled).forceActiveFocus(Qt.TabFocusReason);

                    function activate() {
                        if (KWinComponents.SceneView.currentDesktop === delegate.desktop) {
                            effect.deactivate()
                        } else {
                            KWinComponents.SceneView.currentDesktop = delegate.desktop;
                        }
                    }
                    function remove() {
                        if (desktopRepeater.count === 1) {
                            return;
                        }
                        if (delegate.activeFocus) {
                            desktopRepeater.itemAt(delegate.index === 0 ? 1 : delegate.index - 1).forceActiveFocus();
                        }
                        bar.desktopModel.remove(delegate.index);
                    }

                    Item {
                        width: bar.desktopWidth
                        height: bar.desktopHeight

                        HoverHandler { id: thumbnailHover }

                        Kirigami.ShadowedRectangle {
                            anchors { fill: parent; margins: 1 }
                            radius: 14
                            color: Kirigami.Theme.backgroundColor
                            shadow { size: 22; yOffset: 8; color: Qt.rgba(0, 0, .08, .34) }
                        }
                        DesktopView {
                            id: thumbnail
                            width: targetScreen.geometry.width
                            height: targetScreen.geometry.height
                            windowModel: bar.windowModel
                            desktop: delegate.desktop
                            scale: bar.desktopHeight / targetScreen.geometry.height
                            transformOrigin: Item.TopLeft

                            // Deux fois la taille affichée : les fenêtres restent lisibles en si petit
                            layer.textureSize: Qt.size(bar.desktopWidth * 2 * Screen.devicePixelRatio, bar.desktopHeight * 2 * Screen.devicePixelRatio)
                            layer.enabled: true
                            layer.smooth: true
                            layer.effect: OpacityMask {
                                maskSource: Rectangle {
                                    width: thumbnail.width
                                    height: thumbnail.height
                                    radius: 14 / thumbnail.scale
                                }
                            }
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: 14
                            color: "transparent"
                            border { width: 1; color: Qt.alpha(bar.encre, .20) }
                        }
                        Anneau { actif: delegate.choisi || depot.containsDrag; survol: thumbnailHover.hovered }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton
                            onClicked: mouse => {
                                mouse.accepted = true;
                                delegate.activate();
                            }
                        }
                        Loader {
                            LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
                            active: !bar.heap?.dragActive && (hoverHandler.hovered || Kirigami.Settings.tabletMode || Kirigami.Settings.hasTransientTouchInput) && bar.desktopCount > 1
                            anchors { right: parent.right; top: parent.top; margins: 6 }
                            sourceComponent: Rond {
                                taille: 24
                                text: i18nd("kwin", "Delete Virtual Desktop")
                                onClicked: delegate.remove()
                            }
                        }
                        DropArea {
                            id: depot
                            anchors.fill: parent
                            onEntered: drag => {
                                drag.accepted = true;
                            }
                            onDropped: drop => {
                                drop.accepted = true;
                                // dragging a KWin::Window
                                if (drag.source.desktops.length === 0 || drag.source.desktops.indexOf(delegate.desktop) !== -1) {
                                    drop.action = Qt.IgnoreAction;
                                    return;
                                }
                                drag.source.desktops = [delegate.desktop];
                            }
                        }
                    }

                    Item {
                        id: label
                        property bool renommer: false
                        width: bar.desktopWidth
                        height: 18

                        Nom {
                            anchors.fill: parent
                            text: delegate.desktop.name
                            visible: !label.renommer
                            opacity: delegate.choisi ? 1 : .62
                        }
                        MouseArea {
                            anchors { fill: parent; margins: -4 }
                            cursorShape: Qt.IBeamCursor
                            onPressed: mouse => {
                                mouse.accepted = true;
                                label.renommer = true;
                            }
                        }
                        Loader {
                            active: label.renommer
                            anchors { fill: parent; margins: -5 }
                            sourceComponent: T.TextField {
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                leftPadding: 10; rightPadding: 10
                                text: delegate.desktop.name
                                color: bar.encre
                                selectionColor: "#5d7dff"; selectedTextColor: "#fff"
                                font { family: Kirigami.Theme.defaultFont.family; pixelSize: 13; weight: 600 }
                                background: Rectangle { radius: 14; color: Qt.alpha(bar.encre, .10); border { width: 1.5; color: "#6a8dff" } }
                                onEditingFinished: {
                                    if (text.trim().length > 0) delegate.desktop.name = text.trim();
                                    label.renommer = false;
                                }
                                Keys.onEscapePressed: label.renommer = false;
                                Component.onCompleted: { forceActiveFocus(); selectAll(); }
                            }
                        }
                    }

                    HoverHandler { id: hoverHandler }
                }
            }

            T.Button {
                id: ajouter
                width: bar.desktopWidth
                height: bar.columnHeight
                enabled: bar.desktopCount < bar.desktopModel.maximum
                opacity: enabled ? 1 : .35
                text: enabled ? Titres.choisir({ en: "New desktop", fr: "Nouveau bureau", ja: "新しいデスクトップ", ko: "새 데스크톱", de: "Neuer Desktop", es: "Nuevo escritorio" }, Qt.locale().name)
                              : i18nd("kwin", "Virtual Desktop limit reached")
                Accessible.name: text
                activeFocusOnTab: true
                focusPolicy: Qt.TabFocus            // un clic ne laisse pas le cercle d'accent dessus

                contentItem: Item {
                    Rectangle {
                        width: parent.width; height: bar.desktopHeight
                        radius: 14
                        color: Qt.alpha(bar.encre, ajouter.pressed ? .16 : ajouter.hovered ? .11 : .07)
                        border { width: 1; color: Qt.alpha(bar.encre, .16) }
                        Repeater {
                            model: 2
                            Rectangle {
                                required property int index
                                anchors.centerIn: parent
                                width: index ? 2 : 18; height: index ? 18 : 2; radius: 1
                                color: bar.encre; opacity: .85
                            }
                        }
                        Anneau { actif: ajouter.activeFocus || depotNouveau.containsDrag; survol: false }
                    }
                    Nom { y: bar.desktopHeight + 9; width: parent.width; height: 18; text: ajouter.text; opacity: .62 }
                }

                Keys.onReturnPressed: clicked()
                Keys.onEnterPressed: clicked()
                Keys.onLeftPressed: nextItemInFocusChain(LayoutMirroring.enabled).forceActiveFocus(Qt.BacktabFocusReason);
                Keys.onRightPressed: nextItemInFocusChain(!LayoutMirroring.enabled).forceActiveFocus(Qt.TabFocusReason);

                onClicked: bar.desktopModel.create(bar.desktopModel.rowCount())

                DropArea {
                    id: depotNouveau
                    anchors.fill: parent
                    onEntered: drag => {
                        drag.accepted = bar.desktopCount < bar.desktopModel.maximum;
                    }
                    onDropped: drag => {
                        drag.source.desktops = [bar.desktopModel.create(bar.desktopModel.rowCount())];
                    }
                }
            }
        }
    }
}

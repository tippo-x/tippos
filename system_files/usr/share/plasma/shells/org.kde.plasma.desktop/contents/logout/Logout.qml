/*
    SPDX-FileCopyrightText: 2014 Aleix Pol Gonzalez <aleixpol@blue-systems.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

// Écran pour quitter : celui de KDE (Plasma 6.8), fond et boutons TippOS. Si TipposQuitter.qml ne se charge pas, les boutons de KDE reviennent.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Window

import org.kde.kirigami as Kirigami

import "timer.js" as AutoTriggerTimer
import "controlsowner.js" as ControlsOwner

Item {
    id: root
    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

    signal logoutRequested()
    signal haltRequested()
    signal haltUpdateRequested()
    signal suspendRequested(int spdMethod)
    signal rebootRequested()
    signal rebootRequested2(int opt)
    signal rebootUpdateRequested()
    signal cancelRequested()
    signal lockScreenRequested()
    signal cancelSoftwareUpdateRequested()

    function sleepRequested() {
        root.suspendRequested(2);
    }

    function hibernateRequested() {
        root.suspendRequested(4);
    }

    property real timeout: 30
    property real remainingTime: root.timeout
    readonly property bool countingDown: countDownTimer.running

    property var currentAction: {
        switch (sdtype) {
        case ShutdownType.ShutdownTypeReboot:
            return () => softwareUpdatePending ? rebootUpdateRequested() : rebootRequested();
        case ShutdownType.ShutdownTypeHalt:
            return () => softwareUpdatePending ? haltUpdateRequested() : haltRequested();
        default:
            return () => logoutRequested();
        }
    }

    readonly property bool showAllOptions: sdtype === ShutdownType.ShutdownTypeDefault

    function ensureControlsExist() {
        if (!ControlsOwner.controls) {
            const c = Qt.createComponent("TipposQuitter.qml");
            let o = c.status === Component.Ready ? c.createObject(root) : null;
            if (!o) {
                console.warn("TippOS : écran pour quitter illisible, celui de KDE le remplace :", c.errorString());
                o = Qt.createComponent("LogoutControls.qml").createObject(root);
            }
            ControlsOwner.controls = o;
        }
    }

    Component.onCompleted: ensureControlsExist()

    // Not MouseArea: hovering a LogoutButton steals
    // the pointer from it, so containsMouse would flicker and the row would
    // flash in and out. HoverHandler is non-blocking, so it just tracks the
    // pointer position and stays accurate.
    HoverHandler {
        onHoveredChanged: {
            if (hovered) {
                if (root.Window.window) {
                    root.Window.window.requestActivate();
                }
                if (ControlsOwner.controls && ControlsOwner.controls.parent !== root) {
                    ControlsOwner.controls.parent = root;
                }
            }
        }
    }

    QQC2.Action {
        onTriggered: root.cancelRequested()
        shortcut: "Escape"
    }

    onRemainingTimeChanged: {
        if (remainingTime <= 0) {
            (currentAction)();
        }
    }

    Timer {
        id: countDownTimer
        running: !showAllOptions
        repeat: true
        interval: 1000
        onTriggered: remainingTime--
        Component.onCompleted: {
            AutoTriggerTimer.addCancelAutoTriggerCallback(function() {
                countDownTimer.running = false;
            });
        }
    }

    // Le bureau flou (KWin), assombri. Un peu plus en thème clair : des fenêtres blanches rendraient le texte blanc illisible.
    Rectangle {
        anchors.fill: parent
        readonly property bool clair: Application.styleHints.colorScheme === Qt.ColorScheme.Light
        color: clair ? Qt.rgba(8 / 255, 10 / 255, 56 / 255, 0.58) : Qt.rgba(8 / 255, 8 / 255, 24 / 255, 0.48)
    }
    MouseArea {
        anchors.fill: parent
        onClicked: root.cancelRequested()
    }
}

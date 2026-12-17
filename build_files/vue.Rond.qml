// Petit bouton rond de fermeture, posé sur une vignette
// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQuick.Templates as T

T.Button {
    id: rond
    property int taille: 28
    implicitWidth: taille; implicitHeight: taille
    Accessible.name: text
    background: Rectangle {
        radius: rond.taille / 2
        color: rond.pressed ? "#d8344a" : rond.hovered ? "#ef4b60" : Qt.rgba(.086, .086, .165, .88)
        border { width: 1; color: Qt.rgba(1, 1, 1, .26) }
    }
    contentItem: Item {
        Repeater {
            model: [45, -45]
            Rectangle {
                required property int modelData
                anchors.centerIn: parent
                width: Math.round(rond.taille * .4); height: 1.6; radius: .8
                rotation: modelData
                color: "#fff"; antialiasing: true
            }
        }
    }
}

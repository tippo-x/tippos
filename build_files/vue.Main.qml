// Coquille de la vue d'ensemble. C'est elle que KWin ouvre ; à garder la plus simple possible.
// KWin ne survit pas à un écran qui échoue pendant son ouverture : il détruit deux fois le même objet et la session s'arrête.
// Ici, l'échec reste dans le Loader, et la vue de KWin prend la place de la nôtre tout de suite.
// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import org.kde.kwin as KWinComponents

FocusScope {
    id: coquille
    focus: true

    // À garder, même vide : sans personne à l'écoute, Qt peut arrêter KWin, donc toute la session, quand la carte graphique redémarre
    Connections {
        target: coquille.Window.window
        ignoreUnknownSignals: true
        function onSceneGraphError(error, message) {}
    }
    Loader {
        id: vue
        anchors.fill: parent
        focus: status !== Loader.Error
        source: "Vue.qml"
    }
    Loader {
        anchors.fill: parent
        active: vue.status === Loader.Error
        focus: active
        source: "Secours.qml"
        onActiveChanged: if (active) console.warn("Vue TippOS : reprise de la vue d'ensemble de KWin");
        onStatusChanged: if (status === Loader.Error) coquille.KWinComponents.SceneView.effect.deactivate();
    }
}

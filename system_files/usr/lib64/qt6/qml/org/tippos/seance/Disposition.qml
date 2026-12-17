import QtQuick
import org.kde.plasma.workspace.components as PW
import org.kde.ki18n

// Disposition du clavier, seulement quand il y en a plusieurs. La molette les fait aussi défiler.
BoutonRond {
    id: d
    visible: choix.hasMultipleKeyboardLayouts
    lettres: (choix.layoutNames.displayName || choix.layoutNames.shortName).slice(0, 3).toUpperCase()
    text: choix.layoutNames.longName
    Accessible.description: KI18n.i18ndc("plasma_shell_org.kde.plasma.desktop", "Button to change keyboard layout", "Switch layout")
    onClicked: choix.keyboardLayout.switchToNextLayout()
    PW.KeyboardLayoutSwitcher { id: choix; anchors.fill: parent; acceptedButtons: Qt.NoButton }
}

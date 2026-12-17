// Icône d'une fenêtre. Fichier à part : si Kirigami manquait, seule l'icône disparaîtrait.
import QtQuick
import org.kde.kirigami as Kirigami

Kirigami.Icon {
    property var fenetre: null
    source: fenetre ? fenetre.icon : ""
    fallback: "application-x-executable"
}

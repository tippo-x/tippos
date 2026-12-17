// TippOS : carte arrondie, comme dans les applis TippOS
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    radius: 16 * Kirigami.Theme.defaultFont.pointSize / 10
    color: Qt.alpha(Kirigami.Theme.textColor, .055)
    border.width: 1
    border.color: Qt.alpha(Kirigami.Theme.textColor, .07)
}

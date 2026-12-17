// TippOS : une ligne de la barre latérale (34 px, tuile de 24, sélection arrondie de 10)
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.ItemDelegate {
    id: delegate

    readonly property real echelle: Kirigami.Theme.defaultFont.pointSize / 10
    property bool showArrow: false
    required property bool showDefaultIndicator
    required property QtObject /*QAction*/ auxiliaryAction

    width: ListView.view?.width ?? 0
    implicitHeight: Math.round(34 * echelle)
    leftPadding: 23 * echelle
    rightPadding: 19 * echelle
    hoverEnabled: true

    Accessible.name: text
    Accessible.onPressAction: clicked()

    background: Item {
        Rectangle {
            anchors { fill: parent; leftMargin: 12 * delegate.echelle; rightMargin: 12 * delegate.echelle }
            radius: 10 * delegate.echelle
            color: Qt.alpha(Kirigami.Theme.textColor, delegate.highlighted ? .13 : delegate.down ? .1 : delegate.hovered && delegate.enabled ? .055 : 0)
            border.width: delegate.visualFocus ? 2 : 0
            border.color: Kirigami.Theme.highlightColor
        }
    }

    contentItem: RowLayout {
        spacing: 11 * delegate.echelle

        Kirigami.Icon {
            Layout.preferredWidth: Math.round(24 * delegate.echelle)
            Layout.preferredHeight: Layout.preferredWidth
            roundToIconSize: false
            source: delegate.icon.name
        }
        Mot {
            id: nom
            Layout.fillWidth: true
            text: delegate.text
        }
        Rectangle {
            Layout.preferredWidth: 7
            Layout.preferredHeight: 7
            radius: 3.5
            color: Kirigami.Theme.highlightColor
            visible: delegate.showDefaultIndicator && systemsettings.defaultsIndicatorsVisible
        }

        Component {
            id: bouton
            T.AbstractButton {
                id: b
                implicitWidth: Math.round(24 * delegate.echelle)
                implicitHeight: implicitWidth
                Accessible.name: delegate.auxiliaryAction.text
                onClicked: delegate.auxiliaryAction.trigger()
                contentItem: Kirigami.Icon {
                    source: systemsettings.actionIconName(delegate.auxiliaryAction)
                    scale: .75
                }
                background: Rectangle {
                    radius: 7
                    color: Qt.alpha(Kirigami.Theme.textColor, b.down ? .16 : b.hovered || b.visualFocus ? .1 : 0)
                }
            }
        }
        Component {
            id: interrupteur
            T.AbstractButton {
                id: i
                readonly property bool allume: delegate.auxiliaryAction?.checked ?? false
                implicitWidth: Math.round(32 * delegate.echelle)
                implicitHeight: Math.round(20 * delegate.echelle)
                Accessible.role: Accessible.CheckBox
                Accessible.name: delegate.auxiliaryAction?.text ?? ""
                Accessible.checked: allume
                onClicked: delegate.auxiliaryAction.trigger()
                background: Rectangle {
                    radius: height / 2
                    color: i.allume ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, .18)
                    border.width: i.visualFocus ? 2 : 0
                    border.color: Kirigami.Theme.textColor
                    Rectangle {
                        y: 2
                        x: i.allume ? parent.width - width - 2 : 2
                        width: parent.height - 4
                        height: width
                        radius: width / 2
                        color: "white"
                        Behavior on x { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
        Loader {
            enabled: delegate.auxiliaryAction?.enabled ?? false
            visible: status === Loader.Ready
            sourceComponent: {
                const action = delegate.auxiliaryAction;
                return action && action.visible ? (action.checkable ? interrupteur : bouton) : null;
            }
        }
        Kirigami.Icon {
            Layout.preferredWidth: Math.round(14 * delegate.echelle)
            Layout.preferredHeight: Layout.preferredWidth
            roundToIconSize: false
            source: LayoutMirroring.enabled ? "go-next-symbolic-rtl" : "go-next-symbolic"
            opacity: .45
            visible: delegate.showArrow && !(delegate.auxiliaryAction?.visible ?? false)
        }
    }

    T.ToolTip.text: text
    T.ToolTip.visible: hovered && nom.truncated
    T.ToolTip.delay: Kirigami.Units.toolTipDelay
}

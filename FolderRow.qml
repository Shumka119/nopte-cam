import QtQuick
import QtQuick.Controls

Column {
    id: root

    property string label: ""
    property string pathText: ""
    property bool hasCustomPath: false

    signal browseClicked()
    signal resetClicked()

    spacing: Theme.dp(6)
    opacity: enabled ? 1.0 : 0.5

    Item {
        width: parent.width
        height: labelText.implicitHeight

        Text {
            id: labelText
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: Theme.dp(4)
            text: root.label
            color: Theme.foreground
            font.pixelSize: Theme.fontSmall
        }

        Text {
            id: resetText
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            rightPadding: Theme.dp(4)
            visible: root.hasCustomPath && root.enabled
            text: qsTr("Reset")
            color: resetMouse.containsMouse ? Theme.foreground : Theme.mutedText
            font.pixelSize: Theme.fontSmall

            MouseArea {
                id: resetMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.resetClicked()
            }
        }
    }

    Button {
        id: pathButton
        width: parent.width
        height: Theme.dp(44)
        padding: 0
        hoverEnabled: true
        enabled: root.enabled

        AppToolTip {
            visible: pathButton.hovered && root.pathText !== ""
            text: root.pathText
        }

        background: Rectangle {
            radius: height / 2
            color: pathButton.hovered ? Theme.controlHighlight : Theme.control
            border.width: pathButton.pressed ? 2 : 0
            border.color: Theme.foreground
            Behavior on color { ColorAnimation { duration: Theme.animShort } }
        }

        contentItem: Text {
            leftPadding: Theme.dp(16)
            rightPadding: Theme.dp(16)
            text: root.pathText
            color: Theme.foreground
            font.pixelSize: Theme.fontSmall
            elide: Text.ElideMiddle
            verticalAlignment: Text.AlignVCenter
        }

        onClicked: root.browseClicked()
    }
}

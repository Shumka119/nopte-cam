import QtQuick

Item {
    id: control

    property string label: ""
    property bool checked: false
    signal toggled(bool checked)

    implicitHeight: Theme.dp(44)
    opacity: enabled ? 1.0 : 0.5

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: control.toggled(!control.checked)
    }

    Text {
        anchors.left: parent.left
        anchors.right: track.left
        anchors.rightMargin: Theme.dp(12)
        anchors.verticalCenter: parent.verticalCenter
        leftPadding: Theme.dp(4)
        text: control.label
        color: Theme.foreground
        font.pixelSize: Theme.fontControl
        elide: Text.ElideRight
    }

    Rectangle {
        id: track
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.dp(48)
        height: Theme.dp(28)
        radius: height / 2
        color: control.checked ? Theme.accentOnSolid : Theme.control

        Behavior on color { ColorAnimation { duration: Theme.animShort } }

        Rectangle {
            width: Theme.dp(22)
            height: Theme.dp(22)
            radius: width / 2
            color: Theme.foreground
            anchors.verticalCenter: parent.verticalCenter
            x: control.checked ? parent.width - width - Theme.dp(3) : Theme.dp(3)

            Behavior on x { NumberAnimation { duration: Theme.animShort; easing.type: Easing.InOutCubic } }
        }
    }
}

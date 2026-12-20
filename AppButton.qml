import QtQuick
import QtQuick.Controls

Button {
    id: control

    property url iconSource
    property real iconSize: Theme.dp(36)
    property color fillColor: Theme.glass
    property int pressedBorderWidth: 3
    property string toolTipText: ""
    default property alias content: contentHolder.data

    width: Theme.dp(64)
    height: Theme.dp(64)
    padding: 0
    hoverEnabled: true
    opacity: enabled ? 1.0 : 0.5

    AppToolTip {
        visible: control.hovered && control.toolTipText !== ""
        text: control.toolTipText
    }

    background: Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: control.fillColor
        border.width: control.pressed ? control.pressedBorderWidth : 0
        border.color: control.pressed ? Theme.foreground : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.animShort } }
    }

    contentItem: Item {
        anchors.fill: parent

        Image {
            anchors.centerIn: parent
            width: control.iconSize
            height: control.iconSize
            visible: control.iconSource.toString() !== ""
            source: control.iconSource
            sourceSize.width: control.iconSize * 2
            sourceSize.height: control.iconSize * 2
            fillMode: Image.PreserveAspectFit
        }

        Item {
            id: contentHolder
            anchors.fill: parent
        }
    }

    scale: control.pressed ? 0.9 : 1.0
    Behavior on scale { NumberAnimation { duration: Theme.animPress } }
}

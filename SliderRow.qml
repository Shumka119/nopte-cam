import QtQuick
import QtQuick.Controls

Column {
    id: root

    property string label: ""
    property string valueText: ""
    property real from: 0
    property real to: 1
    property real value: 0
    property real stepSize: 0

    signal sliderMoved(real value)

    spacing: Theme.dp(4)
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
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            rightPadding: Theme.dp(4)
            text: root.valueText
            color: Theme.mutedText
            font.pixelSize: Theme.fontSmall
        }
    }

    Slider {
        id: slider
        width: parent.width
        height: Theme.dp(32)
        from: root.from
        to: root.to
        value: root.value
        stepSize: root.stepSize
        enabled: root.enabled

        onMoved: root.sliderMoved(slider.value)

        background: Rectangle {
            x: slider.leftPadding
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            width: slider.availableWidth
            height: Theme.dp(6)
            radius: height / 2
            color: Theme.control

            Rectangle {
                width: slider.visualPosition * parent.width
                height: parent.height
                radius: height / 2
                color: Theme.accentOnSolid
            }
        }

        handle: Rectangle {
            x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            width: Theme.dp(18)
            height: Theme.dp(18)
            radius: width / 2
            color: Theme.foreground
            scale: slider.pressed ? 1.15 : 1.0

            Behavior on scale { NumberAnimation { duration: Theme.animPress } }
        }
    }
}

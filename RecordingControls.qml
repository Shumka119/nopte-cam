import QtQuick
import QtQuick.Controls

Column {
    id: root

    property bool canSnap: false
    property bool paused: false
    signal snapClicked()
    signal pauseClicked()
    signal stopClicked()

    spacing: 16

    Button {
        id: snapDuringRecordButton
        width: 64
        height: 64
        padding: 0
        enabled: root.canSnap
        anchors.horizontalCenter: parent.horizontalCenter

        background: Rectangle {
            radius: width / 2
            color: Theme.glass
        }
        contentItem: Item {
            Rectangle {
                anchors.centerIn: parent
                width: 38
                height: 38
                radius: width / 2
                color: snapDuringRecordButton.enabled ? Theme.foreground : Theme.disabled
            }
        }

        scale: snapDuringRecordButton.pressed ? 0.9 : 1.0
        Behavior on scale { NumberAnimation { duration: Theme.animPress } }

        onClicked: root.snapClicked()
    }

    Item {
        width: 64
        height: 136
        anchors.horizontalCenter: parent.horizontalCenter

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theme.glass
        }

        Button {
            id: pauseButton
            width: 64
            height: 64
            padding: 0
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter

            background: Item {}
            contentItem: Item {
                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    visible: !root.paused
                    Rectangle { width: 10; height: 28; radius: 4; color: Theme.foreground }
                    Rectangle { width: 10; height: 28; radius: 4; color: Theme.foreground }
                }

                Canvas {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    visible: root.paused
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.fillStyle = "white"
                        ctx.strokeStyle = "white"
                        ctx.lineWidth = 6
                        ctx.lineJoin = "round"
                        ctx.beginPath()
                        ctx.moveTo(7, 5)
                        ctx.lineTo(7, 23)
                        ctx.lineTo(23, 14)
                        ctx.closePath()
                        ctx.fill()
                        ctx.stroke()
                    }
                }
            }

            scale: pauseButton.pressed ? 0.9 : 1.0
            Behavior on scale { NumberAnimation { duration: Theme.animPress } }

            onClicked: root.pauseClicked()
        }

        Button {
            id: stopButton
            width: 64
            height: 64
            padding: 0
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter

            background: Item {}
            contentItem: Item {
                Rectangle {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    radius: 6
                    color: Theme.foreground
                }
            }

            scale: stopButton.pressed ? 0.9 : 1.0
            Behavior on scale { NumberAnimation { duration: Theme.animPress } }

            onClicked: root.stopClicked()
        }
    }
}

import QtQuick
import QtQuick.Controls

Column {
    id: root

    property bool canSnap: false
    property bool paused: false
    signal snapClicked()
    signal pauseClicked()
    signal stopClicked()

    spacing: Theme.dp(16)

    Button {
        id: snapDuringRecordButton
        width: Theme.dp(64)
        height: Theme.dp(64)
        padding: 0
        hoverEnabled: true
        enabled: root.canSnap
        anchors.horizontalCenter: parent.horizontalCenter

        AppToolTip {
            visible: snapDuringRecordButton.hovered
            text: qsTr("Take photo")
        }

        background: Rectangle {
            radius: width / 2
            color: Theme.glass
        }
        contentItem: Item {
            Rectangle {
                anchors.centerIn: parent
                width: Theme.dp(38)
                height: Theme.dp(38)
                radius: width / 2
                color: snapDuringRecordButton.enabled ? Theme.foreground : Theme.disabled
            }
        }

        scale: snapDuringRecordButton.pressed ? 0.9 : 1.0
        Behavior on scale { NumberAnimation { duration: Theme.animPress } }

        onClicked: root.snapClicked()
    }

    Item {
        width: Theme.dp(64)
        height: Theme.dp(136)
        anchors.horizontalCenter: parent.horizontalCenter

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theme.glass
        }

        Button {
            id: pauseButton
            width: Theme.dp(64)
            height: Theme.dp(64)
            padding: 0
            hoverEnabled: true
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter

            AppToolTip {
                visible: pauseButton.hovered
                text: root.paused ? qsTr("Resume recording (P)") : qsTr("Pause recording (P)")
            }

            background: Item {}
            contentItem: Item {
                Row {
                    anchors.centerIn: parent
                    spacing: Theme.dp(6)
                    visible: !root.paused
                    Rectangle { width: Theme.dp(10); height: Theme.dp(28); radius: Theme.dp(4); color: Theme.foreground }
                    Rectangle { width: Theme.dp(10); height: Theme.dp(28); radius: Theme.dp(4); color: Theme.foreground }
                }

                Canvas {
                    anchors.centerIn: parent
                    width: Theme.dp(28)
                    height: Theme.dp(28)
                    visible: root.paused
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.scale(width / 28, height / 28)
                        ctx.fillStyle = Theme.foreground
                        ctx.strokeStyle = Theme.foreground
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
                    onWidthChanged: requestPaint()
                }
            }

            scale: pauseButton.pressed ? 0.9 : 1.0
            Behavior on scale { NumberAnimation { duration: Theme.animPress } }

            onClicked: root.pauseClicked()
        }

        Button {
            id: stopButton
            width: Theme.dp(64)
            height: Theme.dp(64)
            padding: 0
            hoverEnabled: true
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter

            AppToolTip {
                visible: stopButton.hovered
                text: qsTr("Stop recording (Space)")
            }

            background: Item {}
            contentItem: Item {
                Rectangle {
                    anchors.centerIn: parent
                    width: Theme.dp(28)
                    height: Theme.dp(28)
                    radius: Theme.dp(6)
                    color: Theme.foreground
                }
            }

            scale: stopButton.pressed ? 0.9 : 1.0
            Behavior on scale { NumberAnimation { duration: Theme.animPress } }

            onClicked: root.stopClicked()
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls

AppButton {
    id: control

    property int delay: 0
    signal delaySelected(int value)

    width: control.delay > 0 ? timerContent.implicitWidth + Theme.dp(28) : Theme.dp(64)
    fillColor: control.delay > 0 ? Theme.accentOn : Theme.glass

    Behavior on width { NumberAnimation { duration: Theme.animShort } }

    Row {
        id: timerContent
        anchors.centerIn: parent
        spacing: Theme.dp(6)

        Image {
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.dp(36)
            height: Theme.dp(36)
            source: "resources/icons/timer-icon.svg"
            sourceSize.width: Theme.dp(64)
            sourceSize.height: Theme.dp(64)
            fillMode: Image.PreserveAspectFit
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: control.delay > 0
            text: control.delay + "s"
            color: Theme.foreground
            font.pixelSize: Theme.fontBody
            font.bold: true
        }
    }

    onClicked: timerPopup.open()

    Popup {
        id: timerPopup
        x: (control.width - width) / 2
        y: control.height + Theme.dp(8)
        width: Theme.dp(140)
        padding: Theme.dp(8)

        background: Rectangle {
            radius: Theme.dp(16)
            color: Theme.surface
            border.width: 1
            border.color: Theme.divider
        }

        contentItem: Column {
            spacing: Theme.dp(2)

            Repeater {
                model: [0, 3, 5, 10]

                delegate: ItemDelegate {
                    id: optionDelegate
                    required property int modelData
                    width: parent.width
                    height: Theme.dp(44)

                    contentItem: Text {
                        text: optionDelegate.modelData === 0 ? qsTr("Off") : optionDelegate.modelData + "s"
                        color: Theme.foreground
                        font.pixelSize: Theme.fontMedium
                        font.bold: control.delay === optionDelegate.modelData
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: Theme.dp(8)
                    }

                    background: Rectangle {
                        radius: Theme.dp(12)
                        color: control.delay === optionDelegate.modelData ? Theme.controlHighlight
                               : (optionDelegate.hovered ? Theme.control : "transparent")
                    }

                    onClicked: {
                        control.delaySelected(optionDelegate.modelData)
                        timerPopup.close()
                    }
                }
            }
        }
    }
}

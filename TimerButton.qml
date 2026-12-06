import QtQuick
import QtQuick.Controls

AppButton {
    id: control

    property int delay: 0
    signal delaySelected(int value)

    width: control.delay > 0 ? timerContent.implicitWidth + 28 : 64
    fillColor: control.delay > 0 ? "#2f6b3f" : "#802f2f2f"

    Behavior on width { NumberAnimation { duration: 150 } }

    Row {
        id: timerContent
        anchors.centerIn: parent
        spacing: 6

        Image {
            anchors.verticalCenter: parent.verticalCenter
            width: 36
            height: 36
            source: "resources/icons/timer-icon.svg"
            sourceSize.width: 64
            sourceSize.height: 64
            fillMode: Image.PreserveAspectFit
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: control.delay > 0
            text: control.delay + "s"
            color: "white"
            font.pixelSize: 18
            font.bold: true
        }
    }

    onClicked: timerPopup.open()

    Popup {
        id: timerPopup
        x: (control.width - width) / 2
        y: control.height + 8
        width: 140
        padding: 8

        background: Rectangle {
            radius: 16
            color: "#2f2f2f"
            border.width: 1
            border.color: "#33ffffff"
        }

        contentItem: Column {
            spacing: 2

            Repeater {
                model: [0, 3, 5, 10]

                delegate: ItemDelegate {
                    id: optionDelegate
                    width: parent.width
                    height: 44

                    contentItem: Text {
                        text: modelData === 0 ? qsTr("Off") : modelData + "s"
                        color: "white"
                        font.pixelSize: 16
                        font.bold: control.delay === modelData
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: 8
                    }

                    background: Rectangle {
                        radius: 12
                        color: control.delay === modelData ? "#4a4a4a"
                               : (optionDelegate.hovered ? "#3a3a3a" : "transparent")
                    }

                    onClicked: {
                        control.delaySelected(modelData)
                        timerPopup.close()
                    }
                }
            }
        }
    }
}

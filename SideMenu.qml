import QtQuick
import QtQuick.Controls

Rectangle {
    id: root

    property real progress: 0
    property bool recordingUi: false
    property var devices
    property var audio
    property var cam
    readonly property bool muted: root.audio ? root.audio.muted : false
    signal closeRequested()

    x: -width * (1 - root.progress)
    visible: root.progress > 0
    color: "#252525"

    Rectangle {
        anchors.right: parent.right
        width: 3
        height: parent.height
        color: Theme.divider
    }

    Row {
        id: menuHeader
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 16
        anchors.rightMargin: 16
        width: parent.width - 32
        spacing: 0

        Text {
            width: menuHeader.width - closeMenuButton.width
            height: closeMenuButton.height
            text: qsTr("Settings")
            color: Theme.foreground
            font.pixelSize: Theme.fontTitle
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        AppButton {
            id: closeMenuButton
            fillColor: Theme.surface

            Rectangle { anchors.centerIn: parent; width: 28; height: 4; radius: 2; color: Theme.foreground; rotation: 45 }
            Rectangle { anchors.centerIn: parent; width: 28; height: 4; radius: 2; color: Theme.foreground; rotation: -45 }

            onClicked: root.closeRequested()
        }
    }

    Rectangle {
        id: sourcesSection
        anchors.top: menuHeader.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 24
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        height: sourcesColumn.implicitHeight + 24
        radius: 20
        color: "#2b2b2b"
        border.width: 2
        border.color: Theme.divider

        Column {
            id: sourcesColumn
            anchors.fill: parent
            anchors.margins: 12
            spacing: 12

            Text {
                text: qsTr("Sources")
                color: "#aaaaaa"
                font.pixelSize: Theme.fontSmall
                font.bold: true
                leftPadding: 4
            }

            Row {
                id: micRow
                width: parent.width
                spacing: 12

                SelectorBox {
                    id: micSelector
                    width: micRow.width - micToggleButton.width - micRow.spacing
                    model: root.devices ? root.devices.audioInputs : []
                    textRole: "description"
                    enabled: !root.recordingUi

                    onActivated: (index) => {
                        root.audio.device = root.devices.audioInputs[index]
                    }

                    Component.onCompleted: {
                        if (!root.devices)
                            return
                        for (var i = 0; i < root.devices.audioInputs.length; i++) {
                            if (root.devices.audioInputs[i].id === root.devices.defaultAudioInput.id) {
                                currentIndex = i
                                break
                            }
                        }
                    }
                }

                AppButton {
                    id: micToggleButton
                    width: 48
                    height: 48
                    iconSize: 24
                    pressedBorderWidth: 2
                    enabled: !root.recordingUi
                    fillColor: root.muted ? Theme.accentMuted : Theme.control
                    iconSource: root.muted ? "resources/icons/mic-off.svg" : "resources/icons/mic-on.svg"
                    onClicked: root.audio.muted = !root.audio.muted
                }
            }

            SelectorBox {
                id: cameraSelector
                width: parent.width
                model: root.devices ? root.devices.videoInputs : []
                textRole: "description"
                enabled: !root.recordingUi

                onActivated: (index) => {
                    root.cam.cameraDevice = root.devices.videoInputs[index]
                    root.cam.pickBestFormat()
                }

                Component.onCompleted: {
                    if (!root.devices || !root.cam)
                        return
                    for (var i = 0; i < root.devices.videoInputs.length; i++) {
                        if (root.devices.videoInputs[i].id === root.cam.cameraDevice.id) {
                            currentIndex = i
                            break
                        }
                    }
                }
            }
        }
    }
}

import QtQuick

Rectangle {
    id: root

    property real progress: 0
    property bool recordingUi: false
    property bool mirrorPreview: false
    property bool gridEnabled: false
    property var devices
    property var audio
    property var cam
    readonly property bool muted: root.audio ? root.audio.muted : false

    signal closeRequested()
    signal mirrorToggled(bool enabled)
    signal gridToggled(bool enabled)
    signal cameraSelected(string deviceId)
    signal micSelected(string deviceId)

    component SectionCard: Rectangle {
        id: card
        property string heading: ""
        default property alias content: sectionColumn.data

        width: parent.width
        height: sectionColumn.implicitHeight + Theme.dp(24)
        radius: Theme.dp(20)
        color: Theme.section
        border.width: 2
        border.color: Theme.divider

        Column {
            id: sectionColumn
            anchors.fill: parent
            anchors.margins: Theme.dp(12)
            spacing: Theme.dp(12)

            Text {
                text: card.heading
                color: Theme.mutedText
                font.pixelSize: Theme.fontSmall
                font.bold: true
                leftPadding: Theme.dp(4)
            }
        }
    }

    function deviceIdKey(device) {
        if (!device || !device.id)
            return ""
        var raw = device.id
        if (raw instanceof ArrayBuffer) {
            if (raw.byteLength === 0)
                return ""
            var bytes = new Uint8Array(raw)
            var out = ""
            for (var i = 0; i < bytes.length; i++)
                out += (bytes[i] < 16 ? "0" : "") + bytes[i].toString(16)
            return out
        }
        return String(raw)
    }

    function syncMicIndex() {
        if (!root.devices || !root.audio)
            return
        var inputs = root.devices.audioInputs
        var targetId = root.deviceIdKey(root.audio.device)
        if (targetId === "")
            targetId = root.deviceIdKey(root.devices.defaultAudioInput)
        var idx = -1
        if (targetId !== "") {
            for (var i = 0; i < inputs.length; i++) {
                if (root.deviceIdKey(inputs[i]) === targetId) {
                    idx = i
                    break
                }
            }
        }
        micSelector.currentIndex = idx
    }

    function syncCameraIndex() {
        if (!root.devices || !root.cam)
            return
        var inputs = root.devices.videoInputs
        var targetId = root.deviceIdKey(root.cam.cameraDevice)
        var idx = -1
        if (targetId !== "") {
            for (var i = 0; i < inputs.length; i++) {
                if (root.deviceIdKey(inputs[i]) === targetId) {
                    idx = i
                    break
                }
            }
        }
        cameraSelector.currentIndex = idx
    }

    Connections {
        target: root.devices
        function onAudioInputsChanged() { Qt.callLater(root.syncMicIndex) }
        function onVideoInputsChanged() { Qt.callLater(root.syncCameraIndex) }
    }

    Connections {
        target: root.audio
        function onDeviceChanged() { Qt.callLater(root.syncMicIndex) }
    }

    Connections {
        target: root.cam
        function onCameraDeviceChanged() { Qt.callLater(root.syncCameraIndex) }
    }

    Component.onCompleted: {
        syncMicIndex()
        syncCameraIndex()
    }

    x: -width * (1 - root.progress)
    visible: root.progress > 0
    color: Theme.panel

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
        anchors.topMargin: Theme.dp(16)
        anchors.rightMargin: Theme.dp(16)
        width: parent.width - Theme.dp(32)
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
            toolTipText: qsTr("Close settings (Esc)")

            Rectangle { anchors.centerIn: parent; width: Theme.dp(28); height: Theme.dp(4); radius: Theme.dp(2); color: Theme.foreground; rotation: 45 }
            Rectangle { anchors.centerIn: parent; width: Theme.dp(28); height: Theme.dp(4); radius: Theme.dp(2); color: Theme.foreground; rotation: -45 }

            onClicked: root.closeRequested()
        }
    }

    Flickable {
        anchors.top: menuHeader.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: Theme.dp(24)
        anchors.leftMargin: Theme.dp(16)
        anchors.rightMargin: Theme.dp(16)
        anchors.bottomMargin: Theme.dp(16)
        contentWidth: width
        contentHeight: sectionsColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: sectionsColumn
            width: parent.width
            spacing: Theme.dp(16)

            SectionCard {
                heading: qsTr("Sources")

                Row {
                    id: micRow
                    width: parent.width
                    spacing: Theme.dp(12)

                    SelectorBox {
                        id: micSelector
                        width: micRow.width - micToggleButton.width - micRow.spacing
                        model: root.devices ? root.devices.audioInputs : []
                        textRole: "description"
                        enabled: !root.recordingUi && count > 0

                        onActivated: (index) => {
                            if (!root.devices || !root.audio || index < 0 || index >= root.devices.audioInputs.length)
                                return
                            var chosen = root.devices.audioInputs[index]
                            root.audio.device = chosen
                            root.micSelected(root.deviceIdKey(chosen))
                        }
                    }

                    AppButton {
                        id: micToggleButton
                        width: Theme.dp(48)
                        height: Theme.dp(48)
                        iconSize: Theme.dp(24)
                        pressedBorderWidth: 2
                        enabled: !root.recordingUi
                        fillColor: root.muted ? Theme.accentMuted : Theme.control
                        iconSource: root.muted ? "resources/icons/mic-off.svg" : "resources/icons/mic-on.svg"
                        toolTipText: root.muted ? qsTr("Unmute microphone (M)") : qsTr("Mute microphone (M)")
                        onClicked: root.audio.muted = !root.audio.muted
                    }
                }

                SelectorBox {
                    id: cameraSelector
                    width: parent.width
                    model: root.devices ? root.devices.videoInputs : []
                    textRole: "description"
                    enabled: !root.recordingUi && count > 0

                    onActivated: (index) => {
                        if (!root.devices || !root.cam || index < 0 || index >= root.devices.videoInputs.length)
                            return
                        var chosen = root.devices.videoInputs[index]
                        root.cam.cameraDevice = chosen
                        root.cam.pickBestFormat()
                        root.cameraSelected(root.deviceIdKey(chosen))
                    }
                }
            }

            SectionCard {
                heading: qsTr("View")

                ToggleRow {
                    width: parent.width
                    label: qsTr("Mirror preview")
                    checked: root.mirrorPreview
                    onToggled: (enabled) => root.mirrorToggled(enabled)
                }

                ToggleRow {
                    width: parent.width
                    label: qsTr("Composition grid")
                    checked: root.gridEnabled
                    onToggled: (enabled) => root.gridToggled(enabled)
                }
            }
        }
    }
}

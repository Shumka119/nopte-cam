import QtQuick
import QtMultimedia

Rectangle {
    id: root

    property real progress: 0
    property bool recordingUi: false
    property bool mirrorPreview: false
    property bool gridEnabled: false
    property string photosDirDisplay: ""
    property string videosDirDisplay: ""
    property bool hasCustomPhotosDir: false
    property bool hasCustomVideosDir: false
    property MediaDevices devices
    property AudioInput audio
    property Camera cam
    readonly property bool muted: root.audio ? root.audio.muted : false

    property var formatEntries: []
    property var whiteBalanceOptions: []
    property var focusOptions: []
    property bool hasZoom: false
    property bool hasExposure: false
    readonly property bool hasCameraControls: hasZoom || hasExposure || whiteBalanceOptions.length > 1 || focusOptions.length > 1

    signal closeRequested()
    signal mirrorToggled(bool enabled)
    signal gridToggled(bool enabled)
    signal cameraSelected(string deviceId)
    signal micSelected(string deviceId)
    signal formatSelected(string formatKey)
    signal browsePhotosRequested()
    signal resetPhotosRequested()
    signal browseVideosRequested()
    signal resetVideosRequested()

    component SectionCard: Rectangle {
        id: card
        property string heading: ""
        property string actionText: ""
        signal actionClicked()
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

            Item {
                width: parent.width
                height: headingText.implicitHeight

                Text {
                    id: headingText
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.heading
                    color: Theme.mutedText
                    font.pixelSize: Theme.fontSmall
                    font.bold: true
                    leftPadding: Theme.dp(4)
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    rightPadding: Theme.dp(4)
                    visible: card.actionText !== ""
                    text: card.actionText
                    color: actionMouse.containsMouse ? Theme.foreground : Theme.mutedText
                    font.pixelSize: Theme.fontSmall

                    MouseArea {
                        id: actionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.actionClicked()
                    }
                }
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

    function formatKey(fmt) {
        if (!fmt || !fmt.resolution)
            return ""
        return fmt.resolution.width + "x" + fmt.resolution.height + "@" + Math.round(fmt.maxFrameRate)
    }

    function rebuildFormatEntries() {
        if (!root.cam || root.deviceIdKey(root.cam.cameraDevice) === "") {
            root.formatEntries = []
            formatSelector.currentIndex = -1
            return
        }

        var formats = root.cam.cameraDevice.videoFormats
        var byKey = {}
        var keys = []

        for (var i = 0; i < formats.length; i++) {
            var f = formats[i]
            if (f.resolution.width <= 0 || f.resolution.height <= 0)
                continue
            var key = root.formatKey(f)
            if (!byKey[key]) {
                byKey[key] = f
                keys.push(key)
            } else if (f.minFrameRate > byKey[key].minFrameRate) {
                byKey[key] = f
            }
        }

        var list = []
        for (var j = 0; j < keys.length; j++) {
            var fmt = byKey[keys[j]]
            list.push({
                key: keys[j],
                format: fmt,
                pixels: fmt.resolution.width * fmt.resolution.height,
                fps: Math.round(fmt.maxFrameRate),
                label: fmt.resolution.width + " \u00d7 " + fmt.resolution.height + " \u00b7 " + Math.round(fmt.maxFrameRate) + " fps"
            })
        }

        list.sort(function(a, b) {
            if (b.pixels !== a.pixels)
                return b.pixels - a.pixels
            return b.fps - a.fps
        })

        root.formatEntries = list
        Qt.callLater(root.syncFormatIndex)
    }

    function syncFormatIndex() {
        if (!root.cam || root.formatEntries.length === 0) {
            formatSelector.currentIndex = -1
            return
        }
        var activeKey = root.formatKey(root.cam.cameraFormat)
        var idx = -1
        for (var i = 0; i < root.formatEntries.length; i++) {
            if (root.formatEntries[i].key === activeKey) {
                idx = i
                break
            }
        }
        formatSelector.currentIndex = idx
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

    function refreshCameraControls() {
        if (!root.cam || root.deviceIdKey(root.cam.cameraDevice) === "") {
            root.hasZoom = false
            root.hasExposure = false
            root.whiteBalanceOptions = []
            root.focusOptions = []
            return
        }

        root.hasZoom = root.cam.maximumZoomFactor > 1.01
        root.hasExposure = (root.cam.supportedFeatures & Camera.ExposureCompensation) !== 0

        var wbCandidates = [
            { mode: Camera.WhiteBalanceAuto, label: qsTr("Auto") },
            { mode: Camera.WhiteBalanceSunlight, label: qsTr("Sunlight") },
            { mode: Camera.WhiteBalanceCloudy, label: qsTr("Cloudy") },
            { mode: Camera.WhiteBalanceShade, label: qsTr("Shade") },
            { mode: Camera.WhiteBalanceTungsten, label: qsTr("Tungsten") },
            { mode: Camera.WhiteBalanceFluorescent, label: qsTr("Fluorescent") },
            { mode: Camera.WhiteBalanceFlash, label: qsTr("Flash") }
        ]
        var wbSupported = []
        for (var i = 0; i < wbCandidates.length; i++) {
            if (root.cam.isWhiteBalanceModeSupported(wbCandidates[i].mode))
                wbSupported.push(wbCandidates[i])
        }
        root.whiteBalanceOptions = wbSupported

        var focusCandidates = [
            { mode: Camera.FocusModeAuto, label: qsTr("Auto") },
            { mode: Camera.FocusModeAutoNear, label: qsTr("Near") },
            { mode: Camera.FocusModeAutoFar, label: qsTr("Far") },
            { mode: Camera.FocusModeInfinity, label: qsTr("Infinity") },
            { mode: Camera.FocusModeManual, label: qsTr("Manual") }
        ]
        var focusSupported = []
        for (var j = 0; j < focusCandidates.length; j++) {
            if (root.cam.isFocusModeSupported(focusCandidates[j].mode))
                focusSupported.push(focusCandidates[j])
        }
        root.focusOptions = focusSupported

        Qt.callLater(root.syncWhiteBalanceIndex)
        Qt.callLater(root.syncFocusIndex)
    }

    function syncWhiteBalanceIndex() {
        if (!root.cam)
            return
        var idx = -1
        for (var i = 0; i < root.whiteBalanceOptions.length; i++) {
            if (root.whiteBalanceOptions[i].mode === root.cam.whiteBalanceMode) {
                idx = i
                break
            }
        }
        whiteBalanceSelector.currentIndex = idx
    }

    function syncFocusIndex() {
        if (!root.cam)
            return
        var idx = -1
        for (var i = 0; i < root.focusOptions.length; i++) {
            if (root.focusOptions[i].mode === root.cam.focusMode) {
                idx = i
                break
            }
        }
        focusSelector.currentIndex = idx
    }

    function resetCameraControls() {
        if (!root.cam)
            return
        if (root.hasZoom)
            root.cam.zoomFactor = Math.max(root.cam.minimumZoomFactor, 1.0)
        if (root.hasExposure)
            root.cam.exposureCompensation = 0.0
        if (root.cam.isWhiteBalanceModeSupported(Camera.WhiteBalanceAuto))
            root.cam.whiteBalanceMode = Camera.WhiteBalanceAuto
        if (root.cam.isFocusModeSupported(Camera.FocusModeAuto))
            root.cam.focusMode = Camera.FocusModeAuto
    }

    AudioLevelMonitor {
        id: audioMonitor
        active: root.progress > 0.5 && !root.recordingUi && !root.muted
    }

    Binding {
        target: audioMonitor
        property: "device"
        when: root.audio !== null && root.devices !== null
        value: root.audio && root.deviceIdKey(root.audio.device) !== ""
               ? root.audio.device
               : root.devices.defaultAudioInput
    }

    Connections {
        target: root.devices
        function onAudioInputsChanged() { Qt.callLater(root.syncMicIndex) }
        function onVideoInputsChanged() {
            Qt.callLater(root.syncCameraIndex)
            Qt.callLater(root.rebuildFormatEntries)
        }
    }

    Connections {
        target: root.audio
        function onDeviceChanged() { Qt.callLater(root.syncMicIndex) }
    }

    Connections {
        target: root.cam
        function onCameraDeviceChanged() {
            Qt.callLater(root.syncCameraIndex)
            Qt.callLater(root.rebuildFormatEntries)
            Qt.callLater(root.refreshCameraControls)
        }
        function onCameraFormatChanged() { Qt.callLater(root.syncFormatIndex) }
        function onActiveChanged() { Qt.callLater(root.refreshCameraControls) }
        function onSupportedFeaturesChanged() { Qt.callLater(root.refreshCameraControls) }
        function onMaximumZoomFactorChanged() { Qt.callLater(root.refreshCameraControls) }
        function onWhiteBalanceModeChanged() { Qt.callLater(root.syncWhiteBalanceIndex) }
        function onFocusModeChanged() { Qt.callLater(root.syncFocusIndex) }
    }

    Component.onCompleted: {
        syncMicIndex()
        syncCameraIndex()
        rebuildFormatEntries()
        refreshCameraControls()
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

                AudioMeterBar {
                    width: parent.width
                    level: audioMonitor.level
                    muted: root.muted
                    enabled: !root.recordingUi && micSelector.count > 0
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
                        root.cameraSelected(root.deviceIdKey(chosen))
                    }
                }

                SelectorBox {
                    id: formatSelector
                    width: parent.width
                    model: root.formatEntries
                    textRole: "label"
                    enabled: !root.recordingUi && count > 0

                    onActivated: (index) => {
                        if (!root.cam || index < 0 || index >= root.formatEntries.length)
                            return
                        var entry = root.formatEntries[index]
                        root.cam.cameraFormat = entry.format
                        root.formatSelected(entry.key)
                    }
                }
            }

            SectionCard {
                heading: qsTr("Camera")
                actionText: qsTr("Reset")
                visible: root.hasCameraControls
                onActionClicked: root.resetCameraControls()

                SliderRow {
                    width: parent.width
                    visible: root.hasZoom
                    label: qsTr("Zoom")
                    from: root.cam ? root.cam.minimumZoomFactor : 1.0
                    to: root.cam ? Math.max(root.cam.minimumZoomFactor + 0.1, root.cam.maximumZoomFactor) : 2.0
                    value: root.cam ? root.cam.zoomFactor : 1.0
                    stepSize: 0.1
                    valueText: (root.cam ? root.cam.zoomFactor : 1.0).toFixed(1) + "\u00d7"
                    onSliderMoved: (val) => {
                        if (root.cam)
                            root.cam.zoomFactor = val
                    }
                }

                SliderRow {
                    width: parent.width
                    visible: root.hasExposure
                    label: qsTr("Exposure")
                    from: -2.0
                    to: 2.0
                    value: root.cam ? root.cam.exposureCompensation : 0.0
                    stepSize: 0.25
                    valueText: {
                        var ev = root.cam ? root.cam.exposureCompensation : 0.0
                        return (ev > 0 ? "+" : "") + ev.toFixed(2) + " EV"
                    }
                    onSliderMoved: (val) => {
                        if (root.cam)
                            root.cam.exposureCompensation = val
                    }
                }

                Column {
                    width: parent.width
                    spacing: Theme.dp(6)
                    visible: root.whiteBalanceOptions.length > 1

                    Text {
                        leftPadding: Theme.dp(4)
                        text: qsTr("White balance")
                        color: Theme.foreground
                        font.pixelSize: Theme.fontSmall
                    }

                    SelectorBox {
                        id: whiteBalanceSelector
                        width: parent.width
                        model: root.whiteBalanceOptions
                        textRole: "label"
                        onActivated: (index) => {
                            if (root.cam && index >= 0 && index < root.whiteBalanceOptions.length)
                                root.cam.whiteBalanceMode = root.whiteBalanceOptions[index].mode
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: Theme.dp(6)
                    visible: root.focusOptions.length > 1

                    Text {
                        leftPadding: Theme.dp(4)
                        text: qsTr("Focus")
                        color: Theme.foreground
                        font.pixelSize: Theme.fontSmall
                    }

                    SelectorBox {
                        id: focusSelector
                        width: parent.width
                        model: root.focusOptions
                        textRole: "label"
                        onActivated: (index) => {
                            if (root.cam && index >= 0 && index < root.focusOptions.length)
                                root.cam.focusMode = root.focusOptions[index].mode
                        }
                    }
                }
            }

            SectionCard {
                heading: qsTr("Storage")

                FolderRow {
                    width: parent.width
                    label: qsTr("Photos")
                    pathText: root.photosDirDisplay
                    hasCustomPath: root.hasCustomPhotosDir
                    enabled: !root.recordingUi
                    onBrowseClicked: root.browsePhotosRequested()
                    onResetClicked: root.resetPhotosRequested()
                }

                FolderRow {
                    width: parent.width
                    label: qsTr("Videos")
                    pathText: root.videosDirDisplay
                    hasCustomPath: root.hasCustomVideosDir
                    enabled: !root.recordingUi
                    onBrowseClicked: root.browseVideosRequested()
                    onResetClicked: root.resetVideosRequested()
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

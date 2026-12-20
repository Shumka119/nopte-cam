import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtMultimedia
import QtCore
import QtQuick.Effects

Window {
    id: window
    width: 1280
    height: 720
    minimumWidth: 640
    minimumHeight: 480
    visible: true
    title: qsTr("NopteCam")
    color: Theme.windowBackground

    property bool videoMode: false
    property bool recordingUi: recorder.recorderState !== MediaRecorder.StoppedState
    property int timerDelay: 0
    property bool flashEnabled: false
    property bool mirrorPreview: false
    property bool gridEnabled: false
    property bool photoFlashActive: false
    property int countdownValue: 0
    property bool closePending: false
    property bool cameraWanted: true
    property string lastCaptureSecond: ""
    property int captureSeq: 0
    property string lastPhotoUrl: ""

    property bool menuOpen: false
    property real menuWidth: Math.min(Theme.dp(320), width * 0.6)
    property real menuProgress: menuOpen ? 1 : 0
    readonly property int statusLeftMargin: Math.round(Theme.dp(16) + (1.0 - menuProgress) * Theme.dp(80))

    Behavior on menuProgress {
        NumberAnimation { duration: Theme.animMenu; easing.type: Easing.InOutCubic }
    }

    Binding {
        target: Theme
        property: "ui"
        value: Math.max(0.8, Math.min(1.4, 1.0 + (Math.min(window.width, window.height) - 720) / 1440))
    }

    Settings {
        id: appSettings
        property int windowWidth: 1280
        property int windowHeight: 720
        property alias videoMode: window.videoMode
        property alias timerDelay: window.timerDelay
        property alias flashEnabled: window.flashEnabled
        property alias mirrorPreview: window.mirrorPreview
        property alias gridEnabled: window.gridEnabled
        property alias audioMuted: audioInput.muted
        property string preferredCameraId: ""
        property string preferredMicId: ""
    }

    Component.onCompleted: {
        width = Math.max(minimumWidth, appSettings.windowWidth)
        height = Math.max(minimumHeight, appSettings.windowHeight)
    }

    onClosing: (close) => {
        if (window.visibility === Window.Windowed) {
            appSettings.windowWidth = window.width
            appSettings.windowHeight = window.height
        }
        if (window.closePending) {
            if (videoFixer.busy)
                videoFixer.cancel()
            close.accepted = true
            return
        }
        if (window.recordingUi) {
            window.closePending = true
            close.accepted = false
            recorder.stop()
            return
        }
        if (videoFixer.busy) {
            window.closePending = true
            close.accepted = false
            return
        }
    }

    VideoFixer {
        id: videoFixer
        onFinished: (path) => {
            console.log("Video fixed successfully:", path)
            toastBanner.show(qsTr("Video saved"), false)
            if (window.closePending)
                Qt.callLater(window.close)
        }
        onFailed: (message) => {
            console.log("Video fix failed:", message)
            toastBanner.show(message, true)
            if (window.closePending)
                Qt.callLater(window.close)
        }
    }

    function localPath(u) {
        var s = u.toString()
        var prefix = (Qt.platform.os === "windows") ? "file:///" : "file://"
        if (s.indexOf(prefix) === 0)
            s = s.substring(prefix.length)
        return decodeURIComponent(s)
    }

    function fileUrl(path) {
        var s = localPath(path).replace(/\\/g, "/")
        if (s === "")
            return ""
        if (Qt.platform.os === "windows" && s.charAt(0) !== "/")
            s = "/" + s
        return "file://" + s
    }

    function makeTimestamp() {
        var d = new Date()
        var pad = function(n) { return n < 10 ? "0" + n : String(n) }
        var ts = d.getFullYear() +
                 pad(d.getMonth() + 1) +
                 pad(d.getDate()) + "_" +
                 pad(d.getHours()) +
                 pad(d.getMinutes()) +
                 pad(d.getSeconds())
        if (ts === window.lastCaptureSecond) {
            window.captureSeq += 1
            return ts + "_" + window.captureSeq
        }
        window.lastCaptureSecond = ts
        window.captureSeq = 0
        return ts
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

    function findDeviceById(devicesList, targetId) {
        if (!targetId || targetId === "")
            return null
        for (var i = 0; i < devicesList.length; i++) {
            if (window.deviceIdKey(devicesList[i]) === targetId)
                return devicesList[i]
        }
        return null
    }

    function capturePhoto() {
        var picturesDir = StandardPaths.writableLocation(StandardPaths.PicturesLocation)
        var filePath = localPath(picturesDir) + "/NopteCam_" + makeTimestamp() + ".jpg"
        imageCapture.captureToFile(filePath)
    }

    function startRecording() {
        recorder.recorderFailed = false
        var moviesDir = StandardPaths.writableLocation(StandardPaths.MoviesLocation).toString()
        if (moviesDir.endsWith("/"))
            moviesDir = moviesDir.slice(0, -1)
        recorder.outputLocation = moviesDir + "/NopteCam_" + makeTimestamp() + ".mp4"
        recorder.record()
    }

    function togglePauseRecording() {
        if (recorder.recorderState === MediaRecorder.RecordingState)
            recorder.pause()
        else if (recorder.recorderState === MediaRecorder.PausedState)
            recorder.record()
    }

    function performCapture() {
        if (!camera.active || window.closePending || window.photoFlashActive)
            return
        if (window.videoMode) {
            if (!videoFixer.busy)
                window.startRecording()
        } else if (imageCapture.readyForCapture) {
            if (window.flashEnabled) {
                window.photoFlashActive = true
                flashShotTimer.restart()
            } else {
                window.capturePhoto()
            }
        }
    }

    function requestCapture() {
        if (!camera.active || window.closePending || window.photoFlashActive)
            return
        if (window.videoMode && videoFixer.busy)
            return
        if (!window.videoMode && !imageCapture.readyForCapture)
            return
        if (window.timerDelay > 0)
            window.countdownValue = window.timerDelay
        else
            window.performCapture()
    }

    function cancelCountdown() {
        window.countdownValue = 0
    }

    Shortcut {
        sequences: ["Space", "Return"]
        enabled: !window.menuOpen && window.countdownValue === 0 && !window.closePending
        autoRepeat: false
        onActivated: {
            if (window.recordingUi)
                recorder.stop()
            else
                window.requestCapture()
        }
    }

    Shortcut {
        sequence: "Escape"
        autoRepeat: false
        onActivated: {
            if (window.countdownValue > 0)
                window.cancelCountdown()
            else if (window.menuOpen)
                window.menuOpen = false
            else if (window.visibility === Window.FullScreen)
                window.showNormal()
        }
    }

    Shortcut {
        sequence: "P"
        enabled: window.recordingUi && !window.menuOpen
        autoRepeat: false
        onActivated: window.togglePauseRecording()
    }

    Shortcut {
        sequence: "M"
        enabled: !window.recordingUi
        autoRepeat: false
        onActivated: {
            audioInput.muted = !audioInput.muted
            toastBanner.show(audioInput.muted ? qsTr("Microphone muted") : qsTr("Microphone unmuted"), false)
        }
    }

    Shortcut {
        sequence: "F"
        enabled: !window.menuOpen
        autoRepeat: false
        onActivated: window.flashEnabled = !window.flashEnabled
    }

    Shortcut {
        sequence: "V"
        enabled: !window.recordingUi && !window.menuOpen && window.countdownValue === 0
        autoRepeat: false
        onActivated: window.videoMode = !window.videoMode
    }

    Shortcut {
        sequence: "G"
        enabled: !window.menuOpen
        autoRepeat: false
        onActivated: window.gridEnabled = !window.gridEnabled
    }

    Shortcut {
        sequence: "H"
        enabled: !window.menuOpen
        autoRepeat: false
        onActivated: window.mirrorPreview = !window.mirrorPreview
    }

    Shortcut {
        sequence: "F11"
        autoRepeat: false
        onActivated: {
            if (window.visibility === Window.FullScreen)
                window.showNormal()
            else
                window.showFullScreen()
        }
    }

    Timer {
        id: countdownTimer
        interval: 1000
        repeat: true
        running: window.countdownValue > 0
        onTriggered: {
            window.countdownValue -= 1
            if (window.countdownValue === 0)
                window.performCapture()
        }
    }

    Timer {
        id: flashShotTimer
        interval: 350
        onTriggered: {
            if (camera.active && imageCapture.readyForCapture)
                window.capturePhoto()
            flashEndTimer.restart()
        }
    }

    Timer {
        id: flashEndTimer
        interval: 250
        onTriggered: window.photoFlashActive = false
    }

    MediaDevices {
        id: mediaDevices
        onVideoInputsChanged: {
            var inputs = mediaDevices.videoInputs
            var currentId = window.deviceIdKey(camera.cameraDevice)
            if (window.findDeviceById(inputs, currentId) === null) {
                var preferred = window.findDeviceById(inputs, appSettings.preferredCameraId)
                camera.cameraDevice = preferred !== null ? preferred : mediaDevices.defaultVideoInput
                camera.pickBestFormat()
                if (window.cameraWanted && window.deviceIdKey(camera.cameraDevice) !== "")
                    camera.start()
            }
        }
        onAudioInputsChanged: {
            var inputs = mediaDevices.audioInputs
            var currentId = window.deviceIdKey(audioInput.device)
            if (window.findDeviceById(inputs, currentId) === null) {
                var preferred = window.findDeviceById(inputs, appSettings.preferredMicId)
                audioInput.device = preferred !== null ? preferred : mediaDevices.defaultAudioInput
            }
        }
    }

    CaptureSession {
        id: captureSession
        camera: Camera {
            id: camera
            cameraDevice: mediaDevices.defaultVideoInput
            function pickBestFormat() {
                if (window.deviceIdKey(cameraDevice) === "")
                    return
                var formats = cameraDevice.videoFormats
                var best = null
                for (var i = 0; i < formats.length; i++) {
                    var f = formats[i]
                    if (f.maxFrameRate < 29)
                        continue
                    if (best === null ||
                        f.resolution.width * f.resolution.height > best.resolution.width * best.resolution.height)
                        best = f
                }
                if (best !== null) {
                    cameraFormat = best
                    console.log("Using format:", best.resolution.width + "x" + best.resolution.height,
                                "fps", best.minFrameRate + "-" + best.maxFrameRate, "pixelFormat", best.pixelFormat)
                }
            }

            Component.onCompleted: {
                var preferred = window.findDeviceById(mediaDevices.videoInputs, appSettings.preferredCameraId)
                if (preferred !== null)
                    cameraDevice = preferred
                pickBestFormat()
                if (window.deviceIdKey(cameraDevice) !== "")
                    active = true
            }
        }
        imageCapture: ImageCapture {
            id: imageCapture
            onImageCaptured: {
                if (!window.flashEnabled)
                    flashOverlay.triggerShutter()
            }
            onImageSaved: (requestId, fileName) => {
                console.log(fileName)
                window.lastPhotoUrl = window.fileUrl(fileName)
                toastBanner.show(qsTr("Photo saved"), false)
            }
            onErrorOccurred: (requestId, error, message) => {
                console.log("Capture error:", message)
                toastBanner.show(message, true)
            }
        }
        recorder: MediaRecorder {
            id: recorder
            property bool hadActiveRecording: false
            property bool recorderFailed: false
            mediaFormat {
                fileFormat: MediaFormat.MPEG4
                videoCodec: MediaFormat.VideoCodec.H264
                audioCodec: MediaFormat.AudioCodec.AAC
            }
            quality: MediaRecorder.NormalQuality
            onErrorOccurred: (error, errorString) => {
                console.log("Recorder error:", errorString)
                recorder.recorderFailed = true
                toastBanner.show(errorString, true)
                if (window.closePending && !videoFixer.busy)
                    Qt.callLater(window.close)
            }
            onRecorderStateChanged: {
                if (recorder.recorderState === MediaRecorder.RecordingState ||
                    recorder.recorderState === MediaRecorder.PausedState) {
                    recorder.hadActiveRecording = true
                } else if (recorder.recorderState === MediaRecorder.StoppedState && recorder.hadActiveRecording) {
                    recorder.hadActiveRecording = false
                    var actual = recorder.actualLocation.toString()
                    if (!recorder.recorderFailed && actual !== "") {
                        console.log("Video saved:", recorder.actualLocation)
                        videoFixer.fix(recorder.actualLocation)
                    } else if (window.closePending) {
                        Qt.callLater(window.close)
                    }
                }
            }
        }
        audioInput: AudioInput {
            id: audioInput
            Component.onCompleted: {
                var preferred = window.findDeviceById(mediaDevices.audioInputs, appSettings.preferredMicId)
                if (preferred !== null)
                    device = preferred
            }
        }
        videoOutput: videoOutput
    }

    Item {
        id: contentArea
        x: window.menuWidth * window.menuProgress
        y: 0
        width: window.width - x
        height: window.height

        VideoOutput {
            id: videoOutput
            anchors.fill: parent
            fillMode: VideoOutput.PreserveAspectFit
            transform: Scale {
                origin.x: videoOutput.width / 2
                xScale: window.mirrorPreview ? -1 : 1
            }
        }

        GridOverlay {
            anchors.fill: videoOutput
            frameRect: videoOutput.contentRect
            visible: window.gridEnabled && camera.active
        }

        Rectangle {
            anchors.centerIn: parent
            width: Theme.dp(400)
            height: Theme.dp(80)
            color: Theme.scrimMedium
            radius: Theme.dp(8)
            visible: camera.errorString !== "" || mediaDevices.videoInputs.length === 0

            Text {
                anchors.centerIn: parent
                width: parent.width - Theme.dp(24)
                text: camera.errorString !== "" ? camera.errorString : qsTr("No camera found")
                color: Theme.foreground
                font.pixelSize: Theme.fontSmall
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }

        FlashOverlay {
            id: flashOverlay
            anchors.fill: parent
            fullActive: window.photoFlashActive
            ringActive: window.flashEnabled && window.videoMode && window.recordingUi
        }

        Row {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.topMargin: Theme.dp(16)
            anchors.leftMargin: window.statusLeftMargin
            spacing: Theme.dp(8)
            visible: window.recordingUi

            Rectangle {
                width: Theme.dp(14)
                height: Theme.dp(14)
                radius: Theme.dp(7)
                color: recorder.recorderState === MediaRecorder.PausedState ? Theme.disabled : Theme.accentRecord
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                color: Theme.foreground
                font.pixelSize: Theme.fontBody
                font.bold: true
                style: Text.Outline
                styleColor: "black"
                text: {
                    var total = Math.floor(recorder.duration / 1000)
                    var m = Math.floor(total / 60)
                    var s = total % 60
                    return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
                }
            }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.topMargin: Theme.dp(16)
            anchors.leftMargin: window.statusLeftMargin
            width: processingText.implicitWidth + Theme.dp(24)
            height: processingText.implicitHeight + Theme.dp(12)
            radius: Theme.dp(6)
            color: Theme.scrim
            visible: videoFixer.busy

            Text {
                id: processingText
                anchors.centerIn: parent
                color: Theme.foreground
                font.pixelSize: Theme.fontMedium
                text: window.closePending ? qsTr("Finishing video before exit...") : qsTr("Processing video...")
            }
        }

        Column {
            anchors.right: parent.right
            anchors.rightMargin: Theme.dp(16)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.dp(16)

            Item {
                width: takePhoto_VideoButton.width
                height: galleryButton.height
                visible: !window.recordingUi

                AppButton {
                    id: video_photoButton
                    anchors.horizontalCenter: parent.horizontalCenter
                    iconSource: window.videoMode ? "resources/icons/camera-icon.svg" : "resources/icons/video-icon.svg"
                    toolTipText: window.videoMode ? qsTr("Switch to photo (V)") : qsTr("Switch to video (V)")
                    onClicked: window.videoMode = !window.videoMode
                }
            }

            Button {
                id: takePhoto_VideoButton
                enabled: camera.active && (window.videoMode ? !videoFixer.busy : imageCapture.readyForCapture) && !window.photoFlashActive && !window.closePending
                visible: !window.recordingUi
                hoverEnabled: true

                width: Theme.dp(72)
                height: Theme.dp(72)
                padding: 0

                AppToolTip {
                    visible: takePhoto_VideoButton.hovered
                    text: window.videoMode ? qsTr("Start recording (Space)") : qsTr("Take photo (Space)")
                }

                background: Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: window.videoMode ? (takePhoto_VideoButton.enabled ? Theme.foreground : Theme.disabled) : "transparent"
                    border.width: 4
                    border.color: takePhoto_VideoButton.enabled ? Theme.foreground : Theme.disabled
                }

                contentItem: Item {
                    Rectangle {
                        anchors.centerIn: parent
                        width: window.videoMode ? Theme.dp(32) : Theme.dp(66)
                        height: window.videoMode ? Theme.dp(32) : Theme.dp(66)
                        radius: width / 2
                        color: window.videoMode ? (takePhoto_VideoButton.enabled ? Theme.accentRecord : Theme.recordDisabled) : (takePhoto_VideoButton.enabled ? Theme.foreground : Theme.disabled)

                        scale: takePhoto_VideoButton.pressed ? 0.8 : 1.0

                        Behavior on scale {
                            NumberAnimation { duration: Theme.animPress }
                        }

                        Behavior on width {
                            NumberAnimation { duration: Theme.animPress }
                        }

                        Behavior on height {
                            NumberAnimation { duration: Theme.animPress }
                        }
                    }
                }

                onClicked: window.requestCapture()
            }

            Item {
                width: takePhoto_VideoButton.width
                height: galleryButton.height
                visible: !window.recordingUi

                AppButton {
                    id: galleryButton
                    anchors.horizontalCenter: parent.horizontalCenter
                    iconSource: window.lastPhotoUrl === "" ? "resources/icons/image-icon.svg" : ""
                    toolTipText: window.videoMode ? qsTr("Open Videos folder") : qsTr("Open Pictures folder")

                    Item {
                        anchors.fill: parent
                        anchors.margins: Theme.dp(4)
                        visible: window.lastPhotoUrl !== ""

                        Image {
                            id: lastPhotoImage
                            anchors.fill: parent
                            source: window.lastPhotoUrl
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: Theme.dp(128)
                            sourceSize.height: Theme.dp(128)
                            visible: false
                            layer.enabled: true
                        }

                        Rectangle {
                            id: lastPhotoMask
                            anchors.fill: parent
                            radius: width / 2
                            visible: false
                            layer.enabled: true
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: lastPhotoImage
                            maskEnabled: true
                            maskSource: lastPhotoMask
                        }
                    }

                    onClicked: {
                        var dir = window.videoMode ? StandardPaths.MoviesLocation : StandardPaths.PicturesLocation
                        var url = window.fileUrl(StandardPaths.writableLocation(dir))
                        if (url === "")
                            return
                        if (!Qt.openUrlExternally(url)) {
                            console.warn("Failed to open gallery folder:", url)
                            toastBanner.show(qsTr("Could not open folder"), true)
                        }
                    }
                }
            }
        }

        RecordingControls {
            visible: window.recordingUi
            anchors.right: parent.right
            anchors.rightMargin: Theme.dp(16)
            anchors.verticalCenter: parent.verticalCenter
            canSnap: camera.active && imageCapture.readyForCapture
            paused: recorder.recorderState === MediaRecorder.PausedState
            onSnapClicked: window.capturePhoto()
            onPauseClicked: window.togglePauseRecording()
            onStopClicked: recorder.stop()
        }

        AppButton {
            id: cameraToggleButton
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: Theme.dp(16)
            anchors.bottomMargin: Theme.dp(16)
            enabled: !window.recordingUi
            iconSource: camera.active ? "resources/icons/eye-open.svg" : "resources/icons/eye-off.svg"
            toolTipText: camera.active ? qsTr("Turn camera off") : qsTr("Turn camera on")
            onClicked: {
                if (camera.active) {
                    window.cameraWanted = false
                    camera.stop()
                } else {
                    window.cameraWanted = true
                    camera.start()
                }
            }
        }

        AppButton {
            id: menuButton
            x: Theme.dp(16)
            y: Theme.dp(16)
            enabled: !window.menuOpen
            opacity: 1.0 - window.menuProgress
            visible: opacity > 0
            toolTipText: qsTr("Settings")

            Column {
                anchors.centerIn: parent
                spacing: Theme.dp(6)
                Rectangle { width: Theme.dp(28); height: Theme.dp(4); radius: Theme.dp(2); color: Theme.foreground }
                Rectangle { width: Theme.dp(28); height: Theme.dp(4); radius: Theme.dp(2); color: Theme.foreground }
                Rectangle { width: Theme.dp(28); height: Theme.dp(4); radius: Theme.dp(2); color: Theme.foreground }
            }

            onClicked: window.menuOpen = true
        }

        Row {
            anchors.top: parent.top
            anchors.topMargin: Theme.dp(16)
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.dp(16)

            TimerButton {
                id: timerButton
                enabled: !window.recordingUi
                delay: window.timerDelay
                toolTipText: qsTr("Self-timer")
                onDelaySelected: (value) => window.timerDelay = value
            }

            AppButton {
                id: flashButton
                fillColor: window.flashEnabled ? Theme.accentOn : Theme.glass
                iconSource: window.flashEnabled ? "resources/icons/flash.svg" : "resources/icons/flash-off.svg"
                toolTipText: window.flashEnabled ? qsTr("Disable screen flash (F)") : qsTr("Enable screen flash (F)")
                onClicked: window.flashEnabled = !window.flashEnabled
            }
        }

        ToastBanner {
            id: toastBanner
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.dp(24)
        }
    }

    SideMenu {
        id: sideMenu
        width: window.menuWidth
        height: parent.height
        progress: window.menuProgress
        recordingUi: window.recordingUi
        mirrorPreview: window.mirrorPreview
        gridEnabled: window.gridEnabled
        devices: mediaDevices
        audio: audioInput
        cam: camera
        onCloseRequested: window.menuOpen = false
        onMirrorToggled: (enabled) => window.mirrorPreview = enabled
        onGridToggled: (enabled) => window.gridEnabled = enabled
        onCameraSelected: (deviceId) => appSettings.preferredCameraId = deviceId
        onMicSelected: (deviceId) => appSettings.preferredMicId = deviceId
    }

    CountdownOverlay {
        id: countdownOverlay
        anchors.fill: parent
        value: window.countdownValue
        onCancelRequested: window.cancelCountdown()
    }
}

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

    property bool videoMode: false
    property bool recordingUi: recorder.recorderState !== MediaRecorder.StoppedState
    property int timerDelay: 0
    property bool flashEnabled: false
    property bool photoFlashActive: false
    property int countdownValue: 0

    property bool menuOpen: false
    property real menuWidth: Math.min(Theme.dp(320), width * 0.6)
    property real menuProgress: menuOpen ? 1 : 0
    Behavior on menuProgress {
        NumberAnimation { duration: Theme.animMenu; easing.type: Easing.InOutCubic }
    }

    Binding {
        target: Theme
        property: "ui"
        value: Math.max(0.8, Math.min(1.4, 1.0 + (Math.min(window.width, window.height) - 720) / 1440))
    }

    color: "#1e1e1e"

    VideoFixer {
        id: videoFixer
        onFinished: (path) => console.log("Video fixed successfully:", path)
        onFailed: (message) => console.log("Video fix failed:", message)
    }

    function localPath(u) {
        var s = u.toString()
        var prefix = (Qt.platform.os === "windows") ? "file:///" : "file://"
        if (s.indexOf(prefix) === 0) {
            s = s.substring(prefix.length)
        }
        return decodeURIComponent(s)
    }

    function fileUrl(path) {
        var s = localPath(path).replace(/\\/g, "/")
        if (s === "") {
            return ""
        }
        if (Qt.platform.os === "windows" && s.charAt(0) !== "/") {
            s = "/" + s
        }
        return "file://" + s
    }

    function capturePhoto() {
        var d = new Date()
        var pad = function(n) { return n < 10 ? "0" + n : String(n) }
        var timestamp = d.getFullYear() +
                        pad(d.getMonth() + 1) +
                        pad(d.getDate()) + "_" +
                        pad(d.getHours()) +
                        pad(d.getMinutes()) +
                        pad(d.getSeconds())
        var picturesDir = StandardPaths.writableLocation(StandardPaths.PicturesLocation)
        var filePath = localPath(picturesDir) + "/NopteCam_" + timestamp + ".jpg"
        imageCapture.captureToFile(filePath)
    }

    function startRecording() {
        var vd = new Date()
        var vpad = function(n) { return n < 10 ? "0" + n : String(n) }
        var vts = vd.getFullYear() + vpad(vd.getMonth() + 1) + vpad(vd.getDate()) + "_" +
                  vpad(vd.getHours()) + vpad(vd.getMinutes()) + vpad(vd.getSeconds())
        recorder.outputLocation = StandardPaths.writableLocation(StandardPaths.MoviesLocation) + "/NopteCam_" + vts + ".mp4"
        recorder.record()
    }

    function performCapture() {
        if (!camera.active)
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
        if (window.timerDelay > 0)
            window.countdownValue = window.timerDelay
        else
            window.performCapture()
    }

    function cancelCountdown() {
        window.countdownValue = 0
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
    }

    CaptureSession {
        id: captureSession
        camera: Camera {
            id: camera
            cameraDevice: mediaDevices.defaultVideoInput
            function pickBestFormat() {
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
                pickBestFormat()
                active = true
            }
        }
        imageCapture: ImageCapture {
            id: imageCapture
            onImageSaved: (requestId, fileName) => {
                console.log(fileName)
            }
        }
        recorder: MediaRecorder {
            id: recorder
            mediaFormat {
                fileFormat: MediaFormat.MPEG4
                videoCodec: MediaFormat.VideoCodec.H264
                audioCodec: MediaFormat.AudioCodec.AAC
            }
            quality: MediaRecorder.NormalQuality
            onErrorOccurred: (error, errorString) => console.log("Recorder error:", errorString)
            onRecorderStateChanged: {
                if (recorder.recorderState === MediaRecorder.StoppedState) {
                    console.log("Video saved:", recorder.actualLocation)
                    videoFixer.fix(recorder.actualLocation)
                }
            }
        }
        audioInput: AudioInput {
            id: audioInput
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

            Rectangle {
                anchors.centerIn: parent
                width: Theme.dp(400)
                height: Theme.dp(80)
                color: "#80000000"
                radius: Theme.dp(8)
                visible: camera.connectionState !== Camera.ConnectedState

                Text {
                    anchors.centerIn: parent
                    text: camera.errorString !== "" ? camera.errorString : qsTr("Initializing camera / No camera found")
                    color: Theme.foreground
                    font.pixelSize: Theme.fontSmall
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
            }
        }

        FlashOverlay {
            anchors.fill: parent
            fullActive: window.photoFlashActive
            ringActive: window.flashEnabled && window.videoMode && window.recordingUi
        }

        Row {
            anchors.left: videoOutput.left
            anchors.top: videoOutput.top
            anchors.margins: Theme.dp(16)
            anchors.leftMargin: Theme.dp(96)
            spacing: Theme.dp(8)
            visible: window.recordingUi

            Rectangle {
                width: Theme.dp(14)
                height: Theme.dp(14)
                radius: Theme.dp(7)
                color: recorder.recorderState === MediaRecorder.PausedState ? Theme.disabled : "red"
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
            anchors.left: videoOutput.left
            anchors.top: videoOutput.top
            anchors.margins: Theme.dp(16)
            anchors.leftMargin: Theme.dp(96)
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
                text: qsTr("Processing video...")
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
                    onClicked: window.videoMode = !window.videoMode
                }
            }

            Button {
                id: takePhoto_VideoButton
                enabled: camera.active && (window.videoMode ? !videoFixer.busy : imageCapture.readyForCapture) && !window.photoFlashActive
                visible: !window.recordingUi

                width: Theme.dp(72)
                height: Theme.dp(72)
                padding: 0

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
                        color: window.videoMode ? (takePhoto_VideoButton.enabled ? Theme.accentRecord : "#555555") : (takePhoto_VideoButton.enabled ? Theme.foreground : Theme.disabled)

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
                    iconSource: "resources/icons/image-icon.svg"
                    onClicked: {
                        var dir = window.videoMode ? StandardPaths.MoviesLocation : StandardPaths.PicturesLocation
                        var url = window.fileUrl(StandardPaths.writableLocation(dir))
                        if (url === "")
                            return

                        if (!Qt.openUrlExternally(url))
                            console.warn("Failed to open gallery folder:", url)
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
            onPauseClicked: {
                if (recorder.recorderState === MediaRecorder.RecordingState) {
                    recorder.pause()
                } else if (recorder.recorderState === MediaRecorder.PausedState) {
                    recorder.record()
                }
            }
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
            onClicked: {
                if (camera.active) {
                    camera.stop()
                } else {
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

            Column {
                anchors.centerIn: parent
                spacing: Theme.dp(6)
                Rectangle { width: Theme.dp(28); height: Theme.dp(4); radius: Theme.dp(2); color: Theme.foreground }
                Rectangle { width: Theme.dp(28); height: Theme.dp(4); radius: Theme.dp(2); color: Theme.foreground }
                Rectangle { width: Theme.dp(28); height: Theme.dp(4); radius: Theme.dp(2); color: Theme.foreground }
            }

            onClicked: window.menuOpen = true
        }

        TimerButton {
            id: timerButton
            anchors.top: parent.top
            anchors.topMargin: Theme.dp(16)
            anchors.horizontalCenter: parent.horizontalCenter
            enabled: !window.recordingUi
            delay: window.timerDelay
            onDelaySelected: (value) => window.timerDelay = value
        }

        AppButton {
            id: flashButton
            anchors.left: timerButton.right
            anchors.leftMargin: Theme.dp(16)
            anchors.verticalCenter: timerButton.verticalCenter
            fillColor: window.flashEnabled ? Theme.accentOn : Theme.glass
            iconSource: window.flashEnabled ? "resources/icons/flash.svg" : "resources/icons/flash-off.svg"
            onClicked: window.flashEnabled = !window.flashEnabled
        }
    }

    SideMenu {
        id: sideMenu
        width: window.menuWidth
        height: parent.height
        progress: window.menuProgress
        recordingUi: window.recordingUi
        devices: mediaDevices
        audio: audioInput
        cam: camera
        onCloseRequested: window.menuOpen = false
    }

    CountdownOverlay {
        id: countdownOverlay
        anchors.fill: parent
        value: window.countdownValue
        onCancelRequested: window.cancelCountdown()
    }
}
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
    visible: true
    title: qsTr("NopteCam")

    property bool videoMode: false
    property bool recordingUi: recorder.recorderState !== MediaRecorder.StoppedState
    property int timerDelay: 0
    property int countdownValue: 0

    property bool menuOpen: false
    property real menuWidth: Math.min(320, width * 0.6)
    property real menuProgress: menuOpen ? 1 : 0
    Behavior on menuProgress {
        NumberAnimation { duration: 250; easing.type: Easing.InOutCubic }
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
            window.capturePhoto()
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
                width: 400
                height: 80
                color: "#80000000"
                radius: 8
                visible: camera.connectionState !== Camera.ConnectedState

                Text {
                    anchors.centerIn: parent
                    text: camera.errorString !== "" ? camera.errorString : qsTr("Initializing camera / No camera found")
                    color: "white"
                    font.pixelSize: 14
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
            }
        }

        Row {
            anchors.left: videoOutput.left
            anchors.top: videoOutput.top
            anchors.margins: 16
            anchors.leftMargin: 96
            spacing: 8
            visible: window.recordingUi

            Rectangle {
                width: 14
                height: 14
                radius: 7
                color: recorder.recorderState === MediaRecorder.PausedState ? "gray" : "red"
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                color: "white"
                font.pixelSize: 18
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
            anchors.margins: 16
            anchors.leftMargin: 96
            width: processingText.implicitWidth + 24
            height: processingText.implicitHeight + 12
            radius: 6
            color: "#99000000"
            visible: videoFixer.busy

            Text {
                id: processingText
                anchors.centerIn: parent
                color: "white"
                font.pixelSize: 16
                text: qsTr("Processing video...")
            }
        }

        Column {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 16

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
                enabled: camera.active && (window.videoMode ? !videoFixer.busy : imageCapture.readyForCapture)
                visible: !window.recordingUi

                width: 72
                height: 72
                padding: 0

                background: Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: window.videoMode ? (takePhoto_VideoButton.enabled ? "white" : "gray") : "transparent"
                    border.width: 4
                    border.color: takePhoto_VideoButton.enabled ? "white" : "gray"
                }

                contentItem: Item {
                    Rectangle {
                        anchors.centerIn: parent
                        width: window.videoMode ? 32 : 66
                        height: window.videoMode ? 32 : 66
                        radius: width / 2
                        color: window.videoMode ? (takePhoto_VideoButton.enabled ? "#E53935" : "#555555") : (takePhoto_VideoButton.enabled ? "white" : "gray")

                        scale: takePhoto_VideoButton.pressed ? 0.8 : 1.0

                        Behavior on scale {
                            NumberAnimation { duration: 120 }
                        }

                        Behavior on width {
                            NumberAnimation { duration: 120 }
                        }

                        Behavior on height {
                            NumberAnimation { duration: 120 }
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

        Column {
            visible: window.recordingUi
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 16

            Button {
                id: snapDuringRecordButton
                width: 64
                height: 64
                padding: 0
                enabled: camera.active && imageCapture.readyForCapture
                anchors.horizontalCenter: parent.horizontalCenter

                background: Rectangle {
                    radius: width / 2
                    color: "#802f2f2f"
                }
                contentItem: Item {
                    Rectangle {
                        anchors.centerIn: parent
                        width: 38
                        height: 38
                        radius: width / 2
                        color: snapDuringRecordButton.enabled ? "white" : "gray"
                    }
                }

                scale: snapDuringRecordButton.pressed ? 0.9 : 1.0
                Behavior on scale { NumberAnimation { duration: 120 } }

                onClicked: window.capturePhoto()
            }

            Item {
                width: 64
                height: 136
                anchors.horizontalCenter: parent.horizontalCenter

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "#802f2f2f"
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
                            visible: recorder.recorderState !== MediaRecorder.PausedState
                            Rectangle { width: 10; height: 28; radius: 4; color: "white" }
                            Rectangle { width: 10; height: 28; radius: 4; color: "white" }
                        }

                        Canvas {
                            anchors.centerIn: parent
                            width: 28
                            height: 28
                            visible: recorder.recorderState === MediaRecorder.PausedState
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
                    Behavior on scale { NumberAnimation { duration: 120 } }

                    onClicked: {
                        if (recorder.recorderState === MediaRecorder.RecordingState) {
                            recorder.pause()
                        } else if (recorder.recorderState === MediaRecorder.PausedState) {
                            recorder.record()
                        }
                    }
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
                            color: "white"
                        }
                    }

                    scale: stopButton.pressed ? 0.9 : 1.0
                    Behavior on scale { NumberAnimation { duration: 120 } }

                    onClicked: recorder.stop()
                }
            }
        }

        AppButton {
            id: cameraToggleButton
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 16
            anchors.bottomMargin: 16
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
            x: 16
            y: 16
            enabled: !window.menuOpen
            opacity: 1.0 - window.menuProgress
            visible: opacity > 0

            Column {
                anchors.centerIn: parent
                spacing: 6
                Rectangle { width: 28; height: 4; radius: 2; color: "white" }
                Rectangle { width: 28; height: 4; radius: 2; color: "white" }
                Rectangle { width: 28; height: 4; radius: 2; color: "white" }
            }

            onClicked: window.menuOpen = true
        }

        AppButton {
            id: timerButton
            width: window.timerDelay > 0 ? timerContent.implicitWidth + 28 : 64
            anchors.top: parent.top
            anchors.topMargin: 16
            anchors.horizontalCenter: parent.horizontalCenter
            enabled: !window.recordingUi
            fillColor: window.timerDelay > 0 ? "#2f6b3f" : "#802f2f2f"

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
                    visible: window.timerDelay > 0
                    text: window.timerDelay + "s"
                    color: "white"
                    font.pixelSize: 18
                    font.bold: true
                }
            }

            onClicked: timerPopup.open()

            Popup {
                id: timerPopup
                x: (timerButton.width - width) / 2
                y: timerButton.height + 8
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
                                font.bold: window.timerDelay === modelData
                                verticalAlignment: Text.AlignVCenter
                                leftPadding: 8
                            }

                            background: Rectangle {
                                radius: 12
                                color: window.timerDelay === modelData ? "#4a4a4a"
                                       : (optionDelegate.hovered ? "#3a3a3a" : "transparent")
                            }

                            onClicked: {
                                window.timerDelay = modelData
                                timerPopup.close()
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: sideMenu
        width: window.menuWidth
        height: parent.height
        x: -width * (1 - window.menuProgress)
        visible: window.menuProgress > 0
        color: "#252525"

        Rectangle {
            anchors.right: parent.right
            width: 3
            height: parent.height
            color: "#33ffffff"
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
                color: "white"
                font.pixelSize: 32
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }

            AppButton {
                id: closeMenuButton
                fillColor: "#2f2f2f"

                Rectangle { anchors.centerIn: parent; width: 28; height: 4; radius: 2; color: "white"; rotation: 45 }
                Rectangle { anchors.centerIn: parent; width: 28; height: 4; radius: 2; color: "white"; rotation: -45 }

                onClicked: window.menuOpen = false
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
            border.color: "#33ffffff"

            Column {
                id: sourcesColumn
                anchors.fill: parent
                anchors.margins: 12
                spacing: 12

                Text {
                    text: qsTr("Sources")
                    color: "#aaaaaa"
                    font.pixelSize: 14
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
                        model: mediaDevices.audioInputs
                        textRole: "description"
                        enabled: !window.recordingUi

                        onActivated: (index) => {
                            audioInput.device = mediaDevices.audioInputs[index]
                        }

                        Component.onCompleted: {
                            for (var i = 0; i < mediaDevices.audioInputs.length; i++) {
                                if (mediaDevices.audioInputs[i].id === mediaDevices.defaultAudioInput.id) {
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
                        enabled: !window.recordingUi
                        fillColor: audioInput.muted ? "#6b2a2a" : "#3a3a3a"
                        iconSource: audioInput.muted ? "resources/icons/mic-off.svg" : "resources/icons/mic-on.svg"
                        onClicked: audioInput.muted = !audioInput.muted
                    }
                }

                SelectorBox {
                    id: cameraSelector
                    width: parent.width
                    model: mediaDevices.videoInputs
                    textRole: "description"
                    enabled: !window.recordingUi

                    onActivated: (index) => {
                        camera.cameraDevice = mediaDevices.videoInputs[index]
                        camera.pickBestFormat()
                    }

                    Component.onCompleted: {
                        for (var i = 0; i < mediaDevices.videoInputs.length; i++) {
                            if (mediaDevices.videoInputs[i].id === camera.cameraDevice.id) {
                                currentIndex = i
                                break
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: countdownOverlay
        anchors.fill: parent
        z: 100
        color: "#99000000"
        visible: window.countdownValue > 0

        MouseArea {
            anchors.fill: parent
            onClicked: window.cancelCountdown()
        }

        Text {
            id: countdownText
            anchors.centerIn: parent
            text: window.countdownValue
            color: "white"
            font.pixelSize: Math.round(Math.min(parent.width, parent.height) * 0.35)
            font.bold: true
            antialiasing: true
            renderType: Text.QtRendering
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 48
            text: qsTr("Tap anywhere to cancel")
            color: "#cccccc"
            font.pixelSize: 24
        }

        NumberAnimation {
            id: countdownPop
            target: countdownText
            property: "scale"
            from: 1.3
            to: 1.0
            duration: 300
            easing.type: Easing.OutCubic
        }

        Connections {
            target: window
            function onCountdownValueChanged() {
                if (window.countdownValue > 0)
                    countdownPop.restart()
            }
        }
    }
}
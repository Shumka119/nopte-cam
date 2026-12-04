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

            Component.onCompleted: pickBestFormat()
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
        spacing: 8
        visible: recorder.recorderState === MediaRecorder.RecordingState

        Rectangle {
            width: 14
            height: 14
            radius: 7
            color: "red"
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

    Rectangle {
        id: controlBar
        height: 60
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        color: "transparent"

        Row {
            anchors.centerIn: parent
            spacing: 20

            Button {
                text: camera.active ? qsTr("Stop Camera") : qsTr("Start Camera")
                onClicked: {
                    if (camera.active) {
                        camera.stop()
                    } else {
                        camera.start()
                    }
                }
            }

            Button {
                text: recorder.recorderState === MediaRecorder.RecordingState ? qsTr("Stop Recording") : qsTr("Record")
                enabled: camera.active && !videoFixer.busy
                onClicked: {
                    if (recorder.recorderState === MediaRecorder.RecordingState) {
                        recorder.stop()
                    } else {
                        var d = new Date()
                        var pad = function(n) { return n < 10 ? "0" + n : String(n) }
                        var ts = d.getFullYear() + pad(d.getMonth() + 1) + pad(d.getDate()) + "_" +
                                 pad(d.getHours()) + pad(d.getMinutes()) + pad(d.getSeconds())
                        recorder.outputLocation = StandardPaths.writableLocation(StandardPaths.MoviesLocation) + "/NopteCam_" + ts + ".mp4"
                        recorder.record()
                    }
                }
            }

            ComboBox {
                id: cameraSelector
                width: 220
                model: mediaDevices.videoInputs
                textRole: "description"
                onActivated: (index) => {
                    camera.cameraDevice = mediaDevices.videoInputs[index]
                    camera.pickBestFormat()
                }
            }

            ComboBox {
                id: micSelector
                width: 220
                model: mediaDevices.audioInputs
                textRole: "description"
                enabled: recorder.recorderState !== MediaRecorder.RecordingState

                contentItem: Text {
                    leftPadding: 6
                    rightPadding: micSelector.indicator.width + micSelector.spacing
                    text: micSelector.displayText
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }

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
        }
    }

    Column {
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 16

        Item {
            width: takePhotoButton.width
            height: galleryButton.height

            Button {
                id: video_photoButton
                anchors.horizontalCenter: parent.horizontalCenter

                width: 64
                height: 64
                padding: 0

                background: Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "#802f2f2f"
                    border.width: video_photoButton.pressed ? 2 : 0
                    border.color: video_photoButton.pressed ? "white" : "transparent"
                }

                contentItem: Item {
                    anchors.fill: parent

                    Image {
                        anchors.centerIn: parent
                        width: 36
                        height: 36
                        source: window.videoMode ? "resources/icons/camera-icon.svg" : "resources/icons/video-icon.svg"
                        sourceSize.width: 64
                        sourceSize.height: 64
                        fillMode: Image.PreserveAspectFit
                    }
                }

                scale: video_photoButton.pressed ? 0.9 : 1.0

                Behavior on scale {
                    NumberAnimation { duration: 120 }
                }

                onClicked: window.videoMode = !window.videoMode
            }
        }

        Button {
            id: takePhotoButton
            enabled: camera.active && (window.videoMode || imageCapture.readyForCapture)

            width: 72
            height: 72
            padding: 0

            background: Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: window.videoMode ? (takePhotoButton.enabled ? "white" : "gray") : "transparent"
                border.width: 4
                border.color: takePhotoButton.enabled ? "white" : "gray"
            }

            contentItem: Item {
                Rectangle {
                    anchors.centerIn: parent
                    width: window.videoMode ? 32 : 66
                    height: window.videoMode ? 32 : 66
                    radius: width / 2
                    color: window.videoMode ? (takePhotoButton.enabled ? "#E53935" : "#555555") : (takePhotoButton.enabled ? "white" : "gray")

                    scale: takePhotoButton.pressed ? 0.8 : 1.0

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

            onClicked: {
                if (window.videoMode)
                    return

                var d = new Date()
                var pad = function(n) { return n < 10 ? "0" + n : String(n); }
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
        }

        Item {
            width: takePhotoButton.width
            height: galleryButton.height

            Button {
                id: galleryButton
                anchors.horizontalCenter: parent.horizontalCenter

                width: 64
                height: 64
                padding: 0

                background: Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "#802f2f2f"
                    border.width: galleryButton.pressed ? 2 : 0
                    border.color: galleryButton.pressed ? "white" : "transparent"
                }

                contentItem: Item {
                    anchors.fill: parent

                    Image {
                        anchors.centerIn: parent
                        width: 36
                        height: 36
                        source: "resources/icons/image-icon.svg"
                        sourceSize.width: 64
                        sourceSize.height: 64
                        fillMode: Image.PreserveAspectFit
                    }
                }

                scale: galleryButton.pressed ? 0.9 : 1.0

                Behavior on scale {
                    NumberAnimation { duration: 120 }
                }

                onClicked: {
                    var url = window.fileUrl(StandardPaths.writableLocation(StandardPaths.PicturesLocation))
                    if (url === "")
                        return

                    if (!Qt.openUrlExternally(url))
                        console.warn("Failed to open gallery folder:", url)
                }
            }
        }
    }
}


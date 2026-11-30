import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtMultimedia

Window {
    id: window
    width: 1280
    height: 720
    visible: true
    title: qsTr("NopteCam")

    color: "#1e1e1e"

    MediaDevices {
        id: mediaDevices
    }

    CaptureSession {
        id: captureSession
        camera: Camera {
            id: camera
            cameraDevice: mediaDevices.defaultCamera
        }
        videoOutput: videoOutput
    }

    VideoOutput {
        id: videoOutput
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectFit

        // Overlay status / info if camera is not available or loading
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

    // Control bar at the bottom
    Rectangle {
        id: controlBar
        height: 60
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        color: "#cc111111"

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

            ComboBox {
                id: cameraSelector
                model: mediaDevices.videoInputs
                textRole: "description"
                onActivated: (index) => {
                    camera.cameraDevice = mediaDevices.videoInputs[index]
                }
            }
        }
    }
}

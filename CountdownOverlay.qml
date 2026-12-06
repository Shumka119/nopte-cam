import QtQuick

Rectangle {
    id: root

    property int value: 0
    signal cancelRequested()

    z: 100
    color: "#99000000"
    visible: root.value > 0

    MouseArea {
        anchors.fill: parent
        onClicked: root.cancelRequested()
    }

    Text {
        id: countdownText
        anchors.centerIn: parent
        text: root.value
        color: "white"
        font.pixelSize: Math.round(Math.min(root.width, root.height) * 0.35)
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

    onValueChanged: {
        if (root.value > 0)
            countdownPop.restart()
    }
}

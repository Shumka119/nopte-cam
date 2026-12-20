import QtQuick

Rectangle {
    id: root

    property int value: 0
    signal cancelRequested()

    z: 100
    color: "transparent"
    visible: root.value > 0

    MouseArea {
        anchors.fill: parent
        onClicked: root.cancelRequested()
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.round(Math.min(root.width, root.height) * 0.45)
        height: width
        radius: width / 2
        color: Theme.scrimSoft
    }

    Text {
        id: countdownText
        anchors.centerIn: parent
        text: root.value
        color: Theme.foreground
        font.pixelSize: Math.round(Math.min(root.width, root.height) * 0.35)
        font.bold: true
        antialiasing: true
        renderType: Text.QtRendering
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.dp(48)
        width: hintText.implicitWidth + Theme.dp(32)
        height: hintText.implicitHeight + Theme.dp(16)
        radius: height / 2
        color: Theme.scrimSoft

        Text {
            id: hintText
            anchors.centerIn: parent
            text: qsTr("Click anywhere or press Esc to cancel")
            color: Theme.hintText
            font.pixelSize: Theme.fontLarge
        }
    }

    NumberAnimation {
        id: countdownPop
        target: countdownText
        property: "scale"
        from: 1.3
        to: 1.0
        duration: Theme.animPop
        easing.type: Easing.OutCubic
    }

    onValueChanged: {
        if (root.value > 0)
            countdownPop.restart()
    }
}

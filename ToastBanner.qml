import QtQuick

Item {
    id: root

    property string message: ""
    property bool isError: false
    property bool showing: false

    function show(text, error) {
        if (!text || text === "")
            return
        root.message = text
        root.isError = !!error
        root.showing = true
        hideTimer.interval = root.isError ? 4000 : 2200
        hideTimer.restart()
    }

    implicitWidth: pill.width
    implicitHeight: pill.height
    visible: pill.opacity > 0

    Timer {
        id: hideTimer
        repeat: false
        onTriggered: root.showing = false
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.showing ? 0 : Theme.dp(12)
        width: Math.min(label.implicitWidth + Theme.dp(32), root.parent ? root.parent.width - Theme.dp(32) : Theme.dp(480))
        height: label.implicitHeight + Theme.dp(16)
        radius: height / 2
        color: root.isError ? Theme.toastError : Theme.scrim
        border.width: 1
        border.color: Theme.divider
        opacity: root.showing ? 1.0 : 0.0

        Behavior on opacity { NumberAnimation { duration: Theme.animShort } }
        Behavior on y { NumberAnimation { duration: Theme.animShort; easing.type: Easing.OutCubic } }

        Text {
            id: label
            anchors.centerIn: parent
            width: Math.min(implicitWidth, pill.width - Theme.dp(32))
            text: root.message
            color: Theme.foreground
            font.pixelSize: Theme.fontSmall
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }
    }
}

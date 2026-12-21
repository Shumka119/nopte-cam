import QtQuick

Rectangle {
    id: root

    property real level: 0
    property bool muted: false

    implicitHeight: Theme.dp(8)
    radius: height / 2
    color: Theme.control
    clip: true
    opacity: enabled && !muted ? 1.0 : 0.35

    Rectangle {
        height: parent.height
        width: root.muted ? 0 : Math.round(parent.width * Math.max(0, Math.min(1, root.level)))
        radius: height / 2
        color: root.level > 0.85 ? Theme.accentRecord : (root.level > 0.6 ? Theme.meterWarn : Theme.accentOnSolid)

        Behavior on width { NumberAnimation { duration: 55; easing.type: Easing.OutQuad } }
        Behavior on color { ColorAnimation { duration: Theme.animShort } }
    }
}

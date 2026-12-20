import QtQuick
import QtQuick.Controls

ToolTip {
    id: control

    delay: 500
    timeout: 3000
    padding: Theme.dp(8)
    leftPadding: Theme.dp(12)
    rightPadding: Theme.dp(12)

    contentItem: Text {
        text: control.text
        color: Theme.foreground
        font.pixelSize: Theme.fontSmall
    }

    background: Rectangle {
        radius: Theme.dp(8)
        color: Theme.surface
        border.width: 1
        border.color: Theme.divider
    }
}

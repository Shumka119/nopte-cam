import QtQuick

Item {
    id: root

    property rect frameRect: Qt.rect(0, 0, width, height)

    readonly property real areaX: frameRect.width > 0 ? frameRect.x : 0
    readonly property real areaY: frameRect.height > 0 ? frameRect.y : 0
    readonly property real areaWidth: frameRect.width > 0 ? frameRect.width : width
    readonly property real areaHeight: frameRect.height > 0 ? frameRect.height : height

    Item {
        x: root.areaX
        y: root.areaY
        width: root.areaWidth
        height: root.areaHeight

        Rectangle {
            x: Math.round(parent.width / 3)
            width: 1
            height: parent.height
            color: Theme.gridLine
        }
        Rectangle {
            x: Math.round(parent.width * 2 / 3)
            width: 1
            height: parent.height
            color: Theme.gridLine
        }
        Rectangle {
            y: Math.round(parent.height / 3)
            width: parent.width
            height: 1
            color: Theme.gridLine
        }
        Rectangle {
            y: Math.round(parent.height * 2 / 3)
            width: parent.width
            height: 1
            color: Theme.gridLine
        }
    }
}

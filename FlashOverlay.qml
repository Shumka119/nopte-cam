import QtQuick

Item {
    id: root

    property bool fullActive: false
    property bool ringActive: false
    property real fullOpacity: 1.0
    readonly property real edgeSize: Math.round(Math.min(width, height) * 0.2)

    component Edge: Rectangle {
        id: edge
        property bool vertical: true
        property bool flipped: false

        gradient: Gradient {
            orientation: edge.vertical ? Gradient.Vertical : Gradient.Horizontal
            GradientStop { position: 0.0; color: edge.flipped ? "#00ffffff" : "#ffffffff" }
            GradientStop { position: 0.5; color: "#66ffffff" }
            GradientStop { position: 1.0; color: edge.flipped ? "#ffffffff" : "#00ffffff" }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "white"
        opacity: root.fullActive ? root.fullOpacity : 0.0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: root.fullActive ? Theme.animShort : Theme.animPop }
        }
    }

    Item {
        anchors.fill: parent
        opacity: root.ringActive ? 1.0 : 0.0
        visible: opacity > 0

        Behavior on opacity { NumberAnimation { duration: Theme.animPop } }

        Edge {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: root.edgeSize
        }
        Edge {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: root.edgeSize
            flipped: true
        }
        Edge {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: root.edgeSize
            vertical: false
        }
        Edge {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: root.edgeSize
            vertical: false
            flipped: true
        }
    }
}

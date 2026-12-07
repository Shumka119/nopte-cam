import QtQuick
import QtQuick.Controls

ComboBox {
    id: control

    height: 48
    opacity: enabled ? 1.0 : 0.5

    background: Rectangle {
        radius: height / 2
        color: Theme.control
        border.width: control.pressed || control.popup.visible ? 2 : 0
        border.color: Theme.foreground
    }

    contentItem: Text {
        leftPadding: 16
        rightPadding: control.indicator.width + 24
        text: control.displayText
        color: Theme.foreground
        font.pixelSize: Theme.fontControl
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }

    indicator: Canvas {
        x: control.width - width - 16
        y: (control.height - height) / 2
        width: 14
        height: 8
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.strokeStyle = "white"
            ctx.lineWidth = 2.5
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.beginPath()
            ctx.moveTo(1, 1)
            ctx.lineTo(7, 7)
            ctx.lineTo(13, 1)
            ctx.stroke()
        }
    }

    delegate: ItemDelegate {
        width: control.width - 16
        height: 44
        highlighted: control.highlightedIndex === index

        contentItem: Text {
            text: control.textAt(index)
            color: Theme.foreground
            font.pixelSize: Theme.fontSmall
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }

        background: Rectangle {
            radius: 12
            color: parent.highlighted ? Theme.controlHighlight : "transparent"
        }
    }

    popup: Popup {
        y: control.height + 6
        width: control.width
        implicitHeight: Math.min(contentItem.implicitHeight + 16, 240)
        padding: 8

        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
            currentIndex: control.highlightedIndex
            ScrollIndicator.vertical: ScrollIndicator {}
        }

        background: Rectangle {
            radius: 16
            color: Theme.surface
            border.width: 1
            border.color: Theme.divider
        }
    }
}

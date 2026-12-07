pragma Singleton
import QtQuick

QtObject {
    readonly property color glass: "#802f2f2f"
    readonly property color scrim: "#99000000"
    readonly property color surface: "#2f2f2f"
    readonly property color control: "#3a3a3a"
    readonly property color controlHighlight: "#4a4a4a"
    readonly property color divider: "#33ffffff"
    readonly property color foreground: "white"
    readonly property color disabled: "gray"
    readonly property color accentRecord: "#E53935"
    readonly property color accentTimer: "#2f6b3f"
    readonly property color accentMuted: "#6b2a2a"

    readonly property int fontTitle: 32
    readonly property int fontLarge: 24
    readonly property int fontBody: 18
    readonly property int fontMedium: 16
    readonly property int fontControl: 15
    readonly property int fontSmall: 14

    readonly property int animPress: 120
    readonly property int animShort: 150
    readonly property int animMenu: 250
    readonly property int animPop: 300
}

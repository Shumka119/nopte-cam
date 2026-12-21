pragma Singleton
import QtQuick

QtObject {
    property real ui: 1.0
    function dp(v) { return Math.round(v * ui) }

    readonly property color windowBackground: "#1e1e1e"
    readonly property color panel: "#252525"
    readonly property color section: "#2b2b2b"
    readonly property color glass: "#802f2f2f"
    readonly property color scrim: "#99000000"
    readonly property color scrimMedium: "#80000000"
    readonly property color scrimSoft: "#66000000"
    readonly property color surface: "#2f2f2f"
    readonly property color control: "#3a3a3a"
    readonly property color controlHighlight: "#4a4a4a"
    readonly property color divider: "#33ffffff"
    readonly property color gridLine: "#55ffffff"
    readonly property color foreground: "white"
    readonly property color mutedText: "#aaaaaa"
    readonly property color hintText: "#cccccc"
    readonly property color disabled: "gray"
    readonly property color recordDisabled: "#555555"
    readonly property color accentRecord: "#E53935"
    readonly property color accentOn: "#802fa04f"
    readonly property color accentOnSolid: "#2fa04f"
    readonly property color accentMuted: "#6b2a2a"
    readonly property color meterWarn: "#e6b800"
    readonly property color toastError: "#cc9b2c2c"

    readonly property int fontTitle: dp(32)
    readonly property int fontLarge: dp(24)
    readonly property int fontBody: dp(18)
    readonly property int fontMedium: dp(16)
    readonly property int fontControl: dp(15)
    readonly property int fontSmall: dp(14)

    readonly property int animPress: 120
    readonly property int animShort: 150
    readonly property int animMenu: 250
    readonly property int animPop: 300
}

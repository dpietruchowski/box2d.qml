pragma Singleton
import QtQuick

QtObject {
    readonly property color night: "#0E1626"
    readonly property color paint: "#E9DCC0"
    readonly property color ochre: "#C8A060"
    readonly property color amber: "#FFB547"
    readonly property color brass: "#B08D57"
    readonly property color iron: "#5A6270"
    readonly property color wood: "#6B4A2E"
    readonly property color sea: "#2F6F73"
    readonly property color olive: "#A9A23E"
    readonly property color stairs: "#6FBF73"
    readonly property color spark: "#9FD7FF"
    readonly property color clear: "transparent"
    readonly property color backdrop: "#07070F"
    readonly property color text: "#C9D3E0"
    readonly property color warn: "#FF7043"
    readonly property color imprint: "#8F7B5A"

    readonly property int zArt: -10
    readonly property int zElements: 0

    property real tableScale: 1
    readonly property real fieldWidth: 500
    readonly property real fieldLeft: -fieldWidth / 2
    readonly property real fieldRight: fieldWidth / 2
    readonly property real fieldBottom: -510
    readonly property real designHeight: 880
    readonly property real tallestHeight: 1020
    readonly property real widestRail: 80
    property real fieldHeight: designHeight
    property real viewWidth: fieldWidth
    readonly property real railWidth: (viewWidth - fieldWidth) / 2
    readonly property real fieldTop: fieldBottom + fieldHeight
    property real symbolScale: 1.5
    property bool showColliders: false

    readonly property var floors: [
        ({ floorTone: "#3B2C1E", accent: "#FFB547" }),
        ({ floorTone: "#3B2C1E", accent: "#FFB547" }),
        ({ floorTone: "#2C3238", accent: "#9FD7FF" }),
        ({ floorTone: "#4A3326", accent: "#E58A4E" }),
        ({ floorTone: "#3A3040", accent: "#C9A0DC" }),
        ({ floorTone: "#26343A", accent: "#7FD1B9" }),
        ({ floorTone: "#382E2C", accent: "#D0A84A" }),
        ({ floorTone: "#3B3A1E", accent: "#D8C27A" }),
        ({ floorTone: "#2A2F3A", accent: "#B08D57" }),
        ({ floorTone: "#21382B", accent: "#9FB4C7" }),
        ({ floorTone: "#45301C", accent: "#FFD27A" })
    ]

    function tone(index) {
        return floors[Math.max(1, Math.min(10, index))].floorTone
    }

    function accent(index) {
        return floors[Math.max(1, Math.min(10, index))].accent
    }
}

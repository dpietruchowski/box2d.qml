import QtQuick
import Box2D 1.0
import "../game"

Item {
    id: root

    property int flipperSide: 1
    property vector2d to: Qt.vector2d(0, 0)
    property real along: 0.5
    property color tint: Theme.amber
    property bool wanted: false
    property var origin: null
    readonly property int chevronCount: 3
    readonly property real spacing: 9
    readonly property vector2d from: origin ? origin : Qt.vector2d(-flipperSide * 26.5, -442.4)
    readonly property real directionRad: Math.atan2(to.y - from.y, to.x - from.x)
    readonly property real directionDeg: directionRad * 180 / Math.PI
    readonly property vector2d centre: Qt.vector2d(from.x + (to.x - from.x) * along, from.y + (to.y - from.y) * along)
    property int litChevron: 0

    SimTimer {
        interval: 180
        repeat: true
        running: root.wanted
        onTriggered: root.litChevron = (root.litChevron + 1) % root.chevronCount
    }

    Repeater {
        model: root.chevronCount

        Insert {
            required property int index
            readonly property real offset: (index - (root.chevronCount - 1) / 2) * root.spacing

            visible: root.wanted
            symbol: "chevron"
            size: 26
            cx: root.centre.x + Math.cos(root.directionRad) * offset
            cy: root.centre.y + Math.sin(root.directionRad) * offset
            rotation: root.directionDeg - 90
            paintColor: root.tint
            lightColor: root.tint
            insertState: !root.wanted ? "off" : (index === root.litChevron ? "lit" : "ready")
        }
    }
}

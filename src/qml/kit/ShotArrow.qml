import QtQuick
import "../game"

Insert {
    id: root

    property int flipperSide: 1
    property vector2d to: Qt.vector2d(0, 0)
    property real along: 0.5
    property color tint: Theme.amber
    property bool wanted: false
    readonly property vector2d from: Qt.vector2d(-flipperSide * 26.5, -442.4)
    readonly property real directionDeg: Math.atan2(to.y - from.y, to.x - from.x) * 180 / Math.PI

    symbol: "chevron"
    size: 26
    cx: from.x + (to.x - from.x) * along
    cy: from.y + (to.y - from.y) * along
    rotation: directionDeg - 90
    paintColor: tint
    lightColor: tint
    insertState: wanted ? "ready" : "off"
}

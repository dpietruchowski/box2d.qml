import QtQuick
import Box2D 1.0
import "../game"

Item {
    id: root

    property vector2d start: Qt.vector2d(-60, 0)
    property vector2d end: Qt.vector2d(60, 0)
    property int count: 5
    property int periodMs: 1200
    property bool running: true
    property bool bounce: true
    property int index: 0
    property int direction: 1
    property real lampSize: 12
    property color color: Theme.amber
    readonly property int center: Math.floor(count / 2)
    readonly property bool centerLit: index === center

    function advance() {
        if (count < 2) {
            index = 0
            return
        }
        let next = index + direction
        if (bounce && (next < 0 || next >= count)) {
            direction = -direction
            next = index + direction
        }
        index = (next + count) % count
    }

    function pointAt(i) {
        const t = count > 1 ? i / (count - 1) : 0.5
        return Qt.vector2d(start.x + (end.x - start.x) * t, start.y + (end.y - start.y) * t)
    }

    Repeater {
        model: root.count

        Item {
            id: lamp

            required property int index
            readonly property vector2d at: root.pointAt(index)
            readonly property bool on: index === root.index
            readonly property bool middle: index === root.center

            x: at.x
            y: at.y

            LightPool {
                x: -radius
                y: -radius
                radius: root.lampSize * 1.6
                color: root.color
                strength: lamp.middle ? 0.9 : 0.7
                opacity: lamp.on ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 90 } }
            }

            Rectangle {
                x: -width / 2
                y: -height / 2
                width: lamp.middle ? root.lampSize * 1.3 : root.lampSize
                height: width
                radius: width / 2
                color: lamp.on ? root.color : Theme.iron
                border.color: lamp.middle ? Theme.paint : Theme.brass
                border.width: lamp.middle ? 2 : 1
            }
        }
    }

    SimTimer {
        interval: Math.max(16, root.periodMs / Math.max(1, root.bounce ? 2 * (root.count - 1) : root.count))
        repeat: true
        running: root.running && root.count > 1
        onTriggered: root.advance()
    }
}

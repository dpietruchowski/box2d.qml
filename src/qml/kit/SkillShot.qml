import QtQuick
import Box2D 1.0
import ".."
import "kit.js" as Kit

Item {
    id: root

    property vector2d position: Qt.vector2d(0, 0)
    property real angle: 0
    property real laneSpacing: 40
    property int timeoutMs: 4000
    property int blinkMs: 250
    property int litIndex: -1
    property bool armed: false
    property bool blinkOn: false
    readonly property var lanes: [laneLeft, laneMiddle, laneRight]

    signal made()
    signal missed()

    function worldPoint(x, y) {
        const p = Kit.rotate(x, y, root.angle)
        return Qt.vector2d(root.position.x + p.x, root.position.y + p.y)
    }

    function arm() {
        root.litIndex = Math.floor(Math.random() * root.lanes.length)
        root.armed = true
        root.blinkOn = true
        blinkTimer.restart()
        timeoutTimer.restart()
        root.refresh()
    }

    function refresh() {
        for (let i = 0; i < root.lanes.length; ++i)
            root.lanes[i].lit = root.armed && root.blinkOn && i === root.litIndex
    }

    function laneRolled(index) {
        if (!root.armed) {
            root.lanes[index].reset()
            return
        }
        if (index === root.litIndex)
            root.finish(true)
        else
            root.lanes[index].reset()
    }

    function finish(hit) {
        root.armed = false
        root.blinkOn = false
        blinkTimer.stop()
        timeoutTimer.stop()
        for (let i = 0; i < root.lanes.length; ++i)
            root.lanes[i].reset()
        if (hit)
            root.made()
        else
            root.missed()
    }

    function simulateHit() {
        root.arm()
        root.finish(true)
    }

    Rollover {
        id: laneLeft
        position: root.worldPoint(-root.laneSpacing, 0)
        angle: root.angle
        latch: true
        onRolled: root.laneRolled(0)
    }

    Rollover {
        id: laneMiddle
        position: root.worldPoint(0, 0)
        angle: root.angle
        latch: true
        onRolled: root.laneRolled(1)
    }

    Rollover {
        id: laneRight
        position: root.worldPoint(root.laneSpacing, 0)
        angle: root.angle
        latch: true
        onRolled: root.laneRolled(2)
    }

    SimTimer {
        id: blinkTimer
        interval: root.blinkMs
        repeat: true
        onTriggered: {
            root.blinkOn = !root.blinkOn
            root.refresh()
        }
    }

    SimTimer {
        id: timeoutTimer
        interval: root.timeoutMs
        onTriggered: {
            if (root.armed)
                root.finish(false)
        }
    }
}

import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: root

    property int minMs: 9000
    property int maxMs: 16000
    property int warnMs: 1500
    property int gustMs: 600
    property real strength: 900
    property int side: 0
    property var balls: null
    property vector2d indicator: Qt.vector2d(0, 300)
    property real indicatorSize: 64
    property int direction: 1
    property bool blowing: false
    property bool warned: false

    signal warning(int direction)
    signal gust(int direction)
    signal calmed()

    function schedule() {
        idle.interval = minMs + Math.round(Math.random() * Math.max(0, maxMs - minMs))
        idle.restart()
    }

    function warn() {
        direction = side !== 0 ? side : (Math.random() < 0.5 ? -1 : 1)
        warned = true
        warning(direction)
        lead.restart()
    }

    function collect(item, out) {
        for (let i = 0; i < item.children.length; ++i) {
            const child = item.children[i]
            if (Kit.isBall(child))
                out.push(child)
            else
                collect(child, out)
        }
        return out
    }

    function targets() {
        if (balls)
            return balls
        const world = Kit.worldOf(root)
        return world ? collect(world, []) : []
    }

    function blow() {
        warned = false
        blowing = true
        GameSound.play("wind_gust")
        gust(direction)
        push.victims = targets()
        push.restart()
        stop.restart()
    }

    function trigger() {
        idle.stop()
        warn()
    }

    onEnabledChanged: {
        if (enabled) {
            schedule()
        } else {
            idle.stop()
            lead.stop()
            push.stop()
            blowing = false
            warned = false
        }
    }

    Component.onCompleted: if (enabled) schedule()

    Item {
        id: streaks

        property real flow: 0
        readonly property real drift: root.indicatorSize * 0.25

        x: root.indicator.x
        y: root.indicator.y
        z: Theme.zArt + 1
        opacity: root.blowing ? 1 : (root.warned ? 0.6 : 0)
        visible: opacity > 0
        transform: Scale { xScale: root.direction }

        Behavior on opacity { NumberAnimation { duration: 200 } }

        NumberAnimation on flow {
            from: 0
            to: 1
            duration: root.blowing ? 450 : 1100
            loops: Animation.Infinite
            running: streaks.visible
        }

        Repeater {
            model: 2

            PropArt {
                required property int index
                readonly property real phase: (streaks.flow + index * 0.5) % 1

                position: Qt.vector2d((phase - 0.5) * 2 * streaks.drift, 0)
                artWidth: root.indicatorSize * 1.3
                artHeight: root.indicatorSize * 0.7
                image: "wind"
                shadow: false
                opacity: Math.sin(phase * Math.PI)
            }
        }
    }

    SimTimer {
        id: idle
        onTriggered: root.warn()
    }

    SimTimer {
        id: lead
        interval: root.warnMs
        onTriggered: root.blow()
    }

    SimTimer {
        id: push
        property var victims: []
        interval: 16
        repeat: true
        onTriggered: {
            const dv = root.direction * root.strength * interval / 1000
            for (const ball of victims) {
                if (!ball || !ball.isBall)
                    continue
                const v = ball.velocity
                ball.velocity = Qt.vector2d(v.x + dv, v.y)
            }
        }
    }

    SimTimer {
        id: stop
        interval: root.gustMs
        onTriggered: {
            push.stop()
            push.victims = []
            root.blowing = false
            root.calmed()
            if (root.enabled)
                root.schedule()
        }
    }
}

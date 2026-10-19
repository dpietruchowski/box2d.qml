import QtQuick
import Box2D 1.0
import "../game"

Item {
    id: root

    property vector2d origin: Qt.vector2d(0, 0)
    property real angle: Math.PI / 2
    property real length: 520
    property color color: Theme.amber
    property real strength: 0.55
    property bool rotating: true
    property real angularSpeed: 0.6
    property real sweepFrom: 0
    property real sweepTo: 0
    property int sweepDirection: 1
    readonly property bool sweeping: sweepTo > sweepFrom

    width: 0.45

    function normalize(a) {
        let r = a % (2 * Math.PI)
        if (r > Math.PI)
            r -= 2 * Math.PI
        if (r < -Math.PI)
            r += 2 * Math.PI
        return r
    }

    function covers(point) {
        const dx = point.x - origin.x
        const dy = point.y - origin.y
        if (dx * dx + dy * dy > length * length)
            return false
        return Math.abs(normalize(Math.atan2(dy, dx) - angle)) <= width / 2
    }

    function advance(dt) {
        let next = angle + sweepDirection * angularSpeed * dt
        if (sweeping) {
            if (next >= sweepTo) {
                next = sweepTo
                sweepDirection = -1
            } else if (next <= sweepFrom) {
                next = sweepFrom
                sweepDirection = 1
            }
        } else {
            next = normalize(next)
        }
        angle = next
    }

    Canvas {
        id: wedge

        readonly property real side: 384

        x: root.origin.x - side / 2
        y: root.origin.y - side / 2
        width: side
        height: side
        scale: root.length * 2 / side
        rotation: root.angle * 180 / Math.PI
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d")
            const c = side / 2
            const r = root.color
            ctx.reset()
            const layers = [[1.0, 0.35], [0.7, 0.6], [0.4, 1.0]]
            for (const layer of layers) {
                const half = root.width / 2 * layer[0]
                const gradient = ctx.createRadialGradient(c, c, 0, c, c, c)
                gradient.addColorStop(0, Qt.rgba(r.r, r.g, r.b, root.strength * layer[1]))
                gradient.addColorStop(0.55, Qt.rgba(r.r, r.g, r.b, root.strength * layer[1] * 0.45))
                gradient.addColorStop(1, Qt.rgba(r.r, r.g, r.b, 0))
                ctx.fillStyle = gradient
                ctx.beginPath()
                ctx.moveTo(c, c)
                ctx.arc(c, c, c, -half, half, false)
                ctx.closePath()
                ctx.fill()
            }
        }

        Connections {
            target: root
            function onWidthChanged() { wedge.requestPaint() }
            function onColorChanged() { wedge.requestPaint() }
            function onStrengthChanged() { wedge.requestPaint() }
        }
    }

    SimTimer {
        interval: 16
        repeat: true
        running: root.rotating && root.visible
        onTriggered: root.advance(interval / 1000)
    }
}

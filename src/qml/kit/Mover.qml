import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Body {
    id: mover

    property vector2d from: Qt.vector2d(-100, 0)
    property vector2d to: Qt.vector2d(100, 0)
    property bool arc: false
    property vector2d center: Qt.vector2d(0, 0)
    property real arcRadius: 100
    property real arcFrom: 0
    property real arcTo: Math.PI
    property real speed: 80
    property bool paused: false
    property real bodyWidth: 60
    property real bodyHeight: 20
    property string symbol
    property real symbolSize: 56
    property bool drawBody: true
    property bool solid: true
    property color symbolColor: Theme.paint
    property real tilt: 0
    property color color: Theme.wood
    property string questId
    property string soundName: "wood_knock"
    property real minHitSpeed: 60
    property int cooldownMs: 300
    property var floor: null
    readonly property bool carriesSymbol: true
    readonly property real symbolClearance: bodyHeight / 2 + 4
    property real travelled: 0
    property int heading: 1
    readonly property real length: arc ? Math.abs(arcTo - arcFrom) * arcRadius
                                       : Math.sqrt((to.x - from.x) * (to.x - from.x) + (to.y - from.y) * (to.y - from.y))
    readonly property real progress: length > 0 ? travelled / length : 0

    signal struck()

    function pointAt(t) {
        if (arc) {
            const a = arcFrom + (arcTo - arcFrom) * t
            return Qt.vector2d(center.x + Math.cos(a) * arcRadius, center.y + Math.sin(a) * arcRadius)
        }
        return Qt.vector2d(from.x + (to.x - from.x) * t, from.y + (to.y - from.y) * t)
    }

    function strike() {
        if (cooldown.running)
            return
        cooldown.restart()
        GameSound.play(soundName)
        GameHaptics.play("hit")
        Kit.report(mover)
        struck()
    }

    function simulateHit() {
        cooldown.stop()
        strike()
    }

    function advance(dt) {
        const world = Kit.worldOf(mover)
        if (paused || length <= 0 || (world && !world.running)) {
            velocity = Qt.vector2d(0, 0)
            return
        }
        let next = travelled + heading * speed * dt
        if (next >= length) {
            next = 2 * length - next
            heading = -1
        } else if (next <= 0) {
            next = -next
            heading = 1
        }
        travelled = next
        const target = pointAt(travelled / length)
        const here = position
        let vx = (target.x - here.x) / dt
        let vy = (target.y - here.y) / dt
        const limit = speed * 3 + 1
        const v = Math.sqrt(vx * vx + vy * vy)
        if (v > limit) {
            vx *= limit / v
            vy *= limit / v
        }
        velocity = Qt.vector2d(vx, vy)
    }

    type: Body.Kinematic
    position: pointAt(0)

    Component.onCompleted: Kit.enroll(mover)

    fixtures: [
        Fixture {
            friction: 0.3
            restitution: 0.4
            collidesWith: mover.solid ? -1 : 0
            shape: PolygonShape {
                vertices: [
                    Qt.point(-mover.bodyWidth / 2 + mover.bodyHeight / 3, -mover.bodyHeight / 2),
                    Qt.point(mover.bodyWidth / 2 - mover.bodyHeight / 3, -mover.bodyHeight / 2),
                    Qt.point(mover.bodyWidth / 2, 0),
                    Qt.point(0, mover.bodyHeight / 2),
                    Qt.point(-mover.bodyWidth / 2, 0)
                ]
                fillColor: Qt.rgba(mover.color.r, mover.color.g, mover.color.b, 0.5)
                strokeColor: Theme.paint
                strokeWidth: 2
                renderingEnabled: mover.drawBody
            }
        }
    ]

    Item {
        visible: mover.symbol !== ""
        x: -mover.symbolSize / 2
        y: mover.symbolClearance
        width: mover.symbolSize
        height: mover.symbolSize
        rotation: mover.tilt
        transform: Scale {
            xScale: mover.arc ? 1 : (mover.to.x >= mover.from.x ? mover.heading : -mover.heading)
            origin.x: mover.symbolSize / 2
        }

        Decal {
            symbol: mover.symbol
            size: mover.symbolSize
            cx: mover.symbolSize / 2
            cy: mover.symbolSize / 2
            color: mover.symbolColor
        }
    }

    onBeginContact: (own, other) => {
        const ball = other.body
        if (Kit.isBall(ball) && Kit.speed(ball) >= mover.minHitSpeed)
            mover.strike()
    }

    SimTimer {
        interval: 16
        repeat: true
        running: true
        onTriggered: mover.advance(interval / 1000)
    }

    SimTimer {
        id: cooldown
        interval: mover.cooldownMs
    }
}

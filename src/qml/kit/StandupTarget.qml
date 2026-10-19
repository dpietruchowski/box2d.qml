import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: root

    property vector2d position: Qt.vector2d(0, 0)
    property real angle: 0
    property real targetWidth: 44
    property real targetHeight: 10
    property int hits: 0
    property int hitsNeeded: 1
    property bool active: true
    property string questId
    property string symbol
    property string insertState: "off"
    property real insertSize: 44
    property color lightColor: Theme.amber
    property color bodyColor: Theme.brass
    property color edgeColor: Theme.backdrop
    property bool latchLight: false
    property bool lit: false
    property string soundName: "wood_knock"
    property real minHitSpeed: 60
    property int cooldownMs: 200
    property int score: 100
    property var floor: null
    readonly property bool complete: hits >= hitsNeeded
    property bool ridged: true
    readonly property real ridgeSlope: 0.7
    readonly property var outline: {
        const hw = targetWidth / 2
        const hh = targetHeight / 2
        const corners = [Qt.point(-hw, -hh), Qt.point(hw, -hh), Qt.point(hw, hh), Qt.point(-hw, hh)]
        if (!ridged)
            return corners
        const normals = [Qt.point(0, -1), Qt.point(1, 0), Qt.point(0, 1), Qt.point(-1, 0)]
        const c = Math.cos(angle)
        const s = Math.sin(angle)
        let up = -1
        let best = 0.8
        for (let i = 0; i < 4; ++i) {
            const lift = normals[i].x * s + normals[i].y * c
            if (lift > best) {
                best = lift
                up = i
            }
        }
        if (up < 0)
            return corners
        const a = corners[up]
        const b = corners[(up + 1) % 4]
        const n = normals[up]
        const half = Math.hypot(b.x - a.x, b.y - a.y) / 2
        const across = up % 2 === 0 ? hh : hw
        const d = Math.min(half * ridgeSlope, across)
        const points = []
        for (let i = 0; i < 4; ++i) {
            const p = corners[i]
            const onTop = i === up || i === (up + 1) % 4
            points.push(onTop ? Qt.point(p.x - n.x * d, p.y - n.y * d) : p)
            if (i === up)
                points.push(Qt.point((a.x + b.x) / 2, (a.y + b.y) / 2))
        }
        return points
    }

    signal struck()

    function strike() {
        if (!active || cooldown.running)
            return
        cooldown.restart()
        hits += 1
        if (root.latchLight)
            root.lit = true
        flash.restart()
        GameSound.play(soundName)
        GameHaptics.play("hit")
        const f = Kit.floorOf(root)
        if (f)
            f.points(score, position)
        Kit.report(root)
        struck()
    }

    function simulateHit() {
        cooldown.stop()
        strike()
    }

    function reset() {
        hits = 0
        lit = false
    }

    Component.onCompleted: Kit.enroll(root)

    Item {
        x: root.position.x
        y: root.position.y
        rotation: root.angle * 180 / Math.PI

        Rectangle {
            id: shadow
            visible: root.bodyColor.a > 0
            x: -root.targetWidth / 2
            y: -root.targetHeight / 2 + 4
            width: root.targetWidth
            height: root.targetHeight
            radius: 2
            color: Theme.backdrop
            opacity: 0.5
        }

        Item {
            id: bar
            x: -root.targetWidth / 2
            y: -root.targetHeight / 2
            width: root.targetWidth
            height: root.targetHeight
        }

        Insert {
            visible: root.symbol !== ""
            symbol: root.symbol
            size: root.insertSize
            target: bar
            insertState: root.insertState
        }

        Rectangle {
            id: glint
            x: -root.targetWidth / 2 - 3
            y: -root.targetHeight / 2 - 3
            width: root.targetWidth + 6
            height: root.targetHeight + 6
            radius: 3
            color: root.lightColor
            opacity: 0
        }

        Rectangle {
            id: latch
            x: -root.targetWidth / 2 - 3
            y: -root.targetHeight / 2 - 3
            width: root.targetWidth + 6
            height: root.targetHeight + 6
            radius: 3
            color: "transparent"
            border.color: root.lightColor
            border.width: 2
            opacity: root.lit ? 0.8 : 0
        }

        Row {
            visible: root.hitsNeeded > 1
            spacing: 4
            x: -width / 2
            y: -root.targetHeight / 2 - 12

            Repeater {
                model: root.hitsNeeded

                Rectangle {
                    required property int index
                    width: 6
                    height: 6
                    radius: 3
                    color: index < root.hits ? root.lightColor : Theme.iron
                }
            }
        }
    }

    Body {
        type: Body.Static
        position: root.position
        angle: root.angle
        opacity: root.active ? 1 : 0.55

        fixtures: [
            Fixture {
                friction: 0.2
                restitution: 0.45
                shape: PolygonShape {
                    vertices: root.outline
                    fillColor: root.bodyColor
                    strokeColor: root.edgeColor
                    strokeWidth: 3
                }
            }
        ]

        onBeginContact: (own, other) => {
            const ball = other.body
            if (Kit.isBall(ball) && Kit.speed(ball) >= root.minHitSpeed)
                root.strike()
        }
    }

    SimTimer {
        id: cooldown
        interval: root.cooldownMs
    }

    SequentialAnimation {
        id: flash
        NumberAnimation { target: glint; property: "opacity"; to: 0.8; duration: 40 }
        NumberAnimation { target: glint; property: "opacity"; to: 0; duration: 220; easing.type: Easing.OutQuad }
    }
}

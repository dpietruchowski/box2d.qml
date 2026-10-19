import QtQuick
import Box2D 1.0
import "game"
import "kit/kit.js" as Kit

Body {
    id: sling

    property real side: 1
    property real baseWidth: 36
    property real legHeight: 70
    property real kickSpeed: Physics.slingKickSpeed
    property real faceMargin: Physics.slingFaceMargin
    property int score: 10
    property var shape: [[-baseWidth / 2, -legHeight / 2], [baseWidth / 2, -legHeight / 2], [-baseWidth / 2, legHeight / 2]]
    property var outline: shape.map(v => Qt.point(side * v[0], v[1]))

    signal fired(int score)

    function edgeNormal(i) {
        const a = outline[i]
        const b = outline[(i + 1) % 3]
        const opposite = outline[(i + 2) % 3]
        const len = Math.hypot(b.x - a.x, b.y - a.y)
        let nx = (b.y - a.y) / len
        let ny = -(b.x - a.x) / len
        if ((opposite.x - a.x) * nx + (opposite.y - a.y) * ny > 0) {
            nx = -nx
            ny = -ny
        }
        return { a: a, nx: nx, ny: ny }
    }

    function kickFaceNormal(ball) {
        const d = ball.worldPosition.minus(sling.worldPosition)
        const local = Kit.rotate(d.x, d.y, -sling.angle)
        let best = -1
        let bestDistance = -Infinity
        for (let i = 0; i < 3; ++i) {
            const e = edgeNormal(i)
            const distance = (local.x - e.a.x) * e.nx + (local.y - e.a.y) * e.ny
            if (distance > bestDistance) {
                bestDistance = distance
                best = i
            }
        }
        if (best !== 1)
            return null
        const e = edgeNormal(1)
        const b = outline[2]
        const span = Math.hypot(b.x - e.a.x, b.y - e.a.y)
        const t = ((local.x - e.a.x) * (b.x - e.a.x) + (local.y - e.a.y) * (b.y - e.a.y)) / (span * span)
        if (t < faceMargin || t > 1 - faceMargin)
            return null
        return Kit.rotate(e.nx, e.ny, sling.angle)
    }

    type: Body.Static

    fixtures: [
        Fixture {
            friction: Physics.rubberFriction
            restitution: Physics.rubberRestitution
            shape: PolygonShape {
                vertices: sling.outline
                fillColor: Theme.wood
                strokeColor: Theme.amber
                strokeWidth: 2
            }
        }
    ]

    onBeginContact: (own, other) => {
        if (cooldown.running || !Kit.isBall(other.body))
            return
        const n = sling.kickFaceNormal(other.body)
        if (!n)
            return
        Kit.kickOut(other.body, n.x, n.y, sling.kickSpeed)
        sling.fired(sling.score)
        flash.restart()
        cooldown.restart()
    }

    SimTimer { id: cooldown; interval: 150 }

    SequentialAnimation {
        id: flash
        NumberAnimation { target: sling; property: "opacity"; to: 0.4; duration: 40 }
        NumberAnimation { target: sling; property: "opacity"; to: 1.0; duration: 120 }
    }
}

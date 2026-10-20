import QtQuick
import QtQuick.Window
import Box2D 1.0
import "../game"
import ".."
import "kit.js" as Kit

Item {
    id: wire

    property Item frame: null
    readonly property real m: frame.mirror
    readonly property int railCategory: 4
    readonly property int riderCategory: 8
    readonly property real railThickness: 3
    readonly property real railTop: frame.lift(0, 0).y
    readonly property var outerRail: [[-250.0, railTop], [-250.0, -188.3], [-248.2, -197.0], [-244.7, -205.4], [-239.9, -212.8], [-233.9, -219.1], [-227.1, -223.9], [-176.7, -261.7], [-175.4, -262.9], [-174.4, -264.2], [-173.6, -265.7], [-173.2, -267.3], [-173.0, -269.4], [-173.0, -282.0]]
    readonly property var innerRail: [[-210.0, frame.lift(0, -10).y], [-210.0, -187.7], [-210.8, -190.0], [-211.2, -192.3], [-211.0, -194.9], [-210.3, -197.5], [-208.9, -200.1], [-158.5, -237.9], [-153.2, -242.7], [-148.9, -248.4], [-145.7, -254.9], [-143.7, -261.8], [-143.0, -268.6], [-143.0, -282.0]]
    readonly property vector2d boardPoint: frame.lift(-228 * m, -70)
    readonly property vector2d guardPoint: frame.lift(-228 * m, -15)
    readonly property vector2d armPoint: Qt.vector2d(-225 * m, frame.lift(0, 40).y + 27)
    readonly property vector2d exitPoint: Qt.vector2d(-158 * m, -277)
    readonly property var track: [[-254, railTop + 8], [-136, railTop + 8], [-136, -292], [-254, -292]]
    readonly property real artLeft: m > 0 ? -258 : 128
    readonly property real artWidth: 130
    readonly property real artBottom: -492
    readonly property real artHeight: railTop + 14 - artBottom
    property var shoulder: []
    property var riders: []
    property var armed: []

    function arm(ball, down) {
        armed = armed.filter(entry => entry !== ball)
        if (down)
            armed = armed.concat([ball])
    }

    function board(ball) {
        if (riders.indexOf(ball) >= 0 || armed.indexOf(ball) < 0)
            return
        armed = armed.filter(entry => entry !== ball)
        const fixture = ball.fixtures[0]
        fixture.categories = riderCategory
        fixture.collidesWith = railCategory
        riders = riders.concat([ball])
    }

    function leave(ball) {
        if (!ball || riders.indexOf(ball) < 0)
            return
        riders = riders.filter(entry => entry !== ball)
        if (!ball.fixtures)
            return
        const fixture = ball.fixtures[0]
        fixture.categories = 1
        fixture.collidesWith = -1
    }

    Component.onDestruction: {
        for (const ball of riders)
            leave(ball)
    }

    Repeater {
        model: [wire.outerRail, wire.innerRail]

        Repeater {
            id: rail

            required property var modelData

            model: modelData.length - 1

            Body {
                required property int index
                readonly property real ax: wire.m * rail.modelData[index][0]
                readonly property real ay: rail.modelData[index][1]
                readonly property real bx: wire.m * rail.modelData[index + 1][0]
                readonly property real by: rail.modelData[index + 1][1]
                readonly property real span: Math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay))

                type: Body.Static
                position: Qt.vector2d((ax + bx) / 2, (ay + by) / 2)
                angle: Math.atan2(by - ay, bx - ax)
                fixtures: [
                    Fixture {
                        friction: Physics.wallFriction
                        restitution: Physics.wallRestitution
                        categories: wire.railCategory
                        collidesWith: wire.riderCategory
                        shape: PolygonShape {
                            vertices: [
                                Qt.point(-span / 2 - 1, -wire.railThickness / 2),
                                Qt.point(span / 2 + 1, -wire.railThickness / 2),
                                Qt.point(span / 2 + 1, wire.railThickness / 2),
                                Qt.point(-span / 2 - 1, wire.railThickness / 2)
                            ]
                            fillColor: Theme.clear
                            strokeColor: Theme.clear
                        }
                    }
                ]
            }
        }
    }

    Canvas {
        id: art

        readonly property real sharp: Math.max(2, Theme.tableScale * Screen.devicePixelRatio) / Screen.devicePixelRatio

        x: wire.artLeft
        y: wire.artBottom
        width: wire.artWidth * sharp
        height: wire.artHeight * sharp
        antialiasing: true
        transform: Scale {
            xScale: 1 / art.sharp
            yScale: 1 / art.sharp
        }

        function at(point) {
            return [wire.m * point[0] - wire.artLeft, point[1] - wire.artBottom]
        }

        function trace(ctx, points, radius) {
            const p = points.map(at)
            ctx.moveTo(p[0][0], p[0][1])
            for (let i = 1; i < p.length - 1; ++i)
                ctx.arcTo(p[i][0], p[i][1], p[i + 1][0], p[i + 1][1], radius)
            ctx.lineTo(p[p.length - 1][0], p[p.length - 1][1])
        }

        function stroke(ctx, points, color, width, radius) {
            ctx.beginPath()
            trace(ctx, points, radius)
            ctx.strokeStyle = color
            ctx.lineWidth = width
            ctx.stroke()
        }

        function wall(ctx, points) {
            stroke(ctx, points, Theme.brass, 5.5, 3)
            stroke(ctx, points, Theme.iron, 3.5, 3)
        }

        function shifted(points, dx, dy) {
            return points.map(point => [point[0] + dx * wire.m, point[1] + dy])
        }

        function railLength(rail) {
            let total = 0
            for (let i = 1; i < rail.length; ++i)
                total += Math.hypot(rail[i][0] - rail[i - 1][0], rail[i][1] - rail[i - 1][1])
            return total
        }

        function pointAt(rail, distance) {
            let left = distance
            for (let i = 1; i < rail.length; ++i) {
                const len = Math.hypot(rail[i][0] - rail[i - 1][0], rail[i][1] - rail[i - 1][1])
                if (left <= len || i === rail.length - 1) {
                    const u = len > 0 ? Math.min(1, left / len) : 0
                    return [rail[i - 1][0] + (rail[i][0] - rail[i - 1][0]) * u, rail[i - 1][1] + (rail[i][1] - rail[i - 1][1]) * u]
                }
                left -= len
            }
            return rail[rail.length - 1]
        }

        function sleepers(outer, inner, spacing) {
            const outerLength = railLength(outer)
            const innerLength = railLength(inner)
            const count = Math.floor((outerLength + innerLength) / 2 / spacing)
            const result = []
            for (let k = 1; k <= count; ++k) {
                const f = (k - 0.5) / count
                result.push([pointAt(outer, f * outerLength), pointAt(inner, f * innerLength)])
            }
            return result
        }

        function shade(alpha) {
            return Qt.rgba(0, 0, 0, alpha)
        }

        function screw(ctx, point) {
            const p = at(point)
            ctx.beginPath()
            ctx.arc(p[0], p[1], 2.6, 0, 2 * Math.PI)
            ctx.fillStyle = Theme.brass
            ctx.fill()
            ctx.beginPath()
            ctx.arc(p[0], p[1], 1, 0, 2 * Math.PI)
            ctx.fillStyle = Qt.darker(Theme.brass, 2)
            ctx.fill()
        }

        function plate(ctx, points) {
            ctx.beginPath()
            trace(ctx, points.concat([points[0]]), 0)
            ctx.closePath()
            ctx.fillStyle = Qt.rgba(Theme.brass.r, Theme.brass.g, Theme.brass.b, 0.75)
            ctx.fill()
            ctx.strokeStyle = Qt.darker(Theme.brass, 1.6)
            ctx.lineWidth = 1
            ctx.stroke()
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            if (wire.shoulder.length < 2)
                return
            ctx.scale(sharp, sharp)
            ctx.lineJoin = "round"
            ctx.lineCap = "round"

            const top = wire.shoulder[0][1]
            const apron = wire.shoulder.concat([[-250, -484]])
            ctx.beginPath()
            trace(ctx, apron.concat([apron[0]]), 3)
            ctx.closePath()
            const grain = ctx.createLinearGradient(at([-250, 0])[0], 0, at([-188, 0])[0], 0)
            grain.addColorStop(0, Qt.darker(Theme.wood, 2.4))
            grain.addColorStop(1, Qt.darker(Theme.wood, 1.25))
            ctx.fillStyle = grain
            ctx.fill()

            for (const y of [-445, -360, -275]) {
                const p = at([-230, y])
                ctx.beginPath()
                ctx.arc(p[0], p[1], 3, 0, 2 * Math.PI)
                ctx.fillStyle = Qt.rgba(Theme.brass.r, Theme.brass.g, Theme.brass.b, 0.7)
                ctx.fill()
            }

            wall(ctx, [[-210, -484], [-250, -484], [-250, top]])
            stroke(ctx, shifted(wire.shoulder, 1.5, -1.5), shade(0.35), 5, 3)
            wall(ctx, wire.shoulder)

            const outer = wire.outerRail
            const inner = wire.innerRail
            const ties = sleepers(outer, inner, 28)
            for (const tie of ties)
                stroke(ctx, shifted(tie, 5, -5), shade(0.35), 3, 0)
            for (const rail of [outer, inner])
                stroke(ctx, shifted(rail, 5, -5), shade(0.35), 3.5, 4)
            for (const tie of ties)
                stroke(ctx, tie, Qt.darker(Theme.text, 2.2), 2, 0)
            for (const rail of [outer, inner]) {
                stroke(ctx, rail, Qt.darker(Theme.text, 1.5), 3.4, 4)
                stroke(ctx, shifted(rail, -0.6, 0.6), Theme.text, 1.3, 4)
            }

            for (const rail of [outer, inner]) {
                const end = rail[0]
                plate(ctx, [[end[0] - 4, end[1] - 3], [end[0] + 4, end[1] - 3], [end[0] + 4, end[1] + 3], [end[0] - 4, end[1] + 3]])
                screw(ctx, end)
            }
            const lastOuter = outer[outer.length - 1]
            const lastInner = inner[inner.length - 1]
            plate(ctx, [[lastOuter[0] - 3, lastOuter[1] + 2], [lastInner[0] + 3, lastInner[1] + 2], [lastInner[0] + 3, lastInner[1] - 6], [lastOuter[0] - 3, lastOuter[1] - 6]])
            screw(ctx, [lastOuter[0], lastOuter[1] - 2])
            screw(ctx, [lastInner[0], lastInner[1] - 2])
        }

        Connections {
            target: wire
            function onShoulderChanged() { art.requestPaint() }
            function onRailTopChanged() { art.requestPaint() }
        }
    }

    Body {
        type: Body.Static
        position: wire.boardPoint
        fixtures: [
            Fixture {
                sensor: true
                categories: 1 | wire.railCategory
                shape: BoxShape {
                    width: 36
                    height: 16
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => {
            if (Kit.isBall(other.body) && other.body.velocity.y < 0)
                wire.board(other.body)
        }
    }

    Body {
        type: Body.Static
        position: wire.armPoint
        fixtures: [
            Fixture {
                sensor: true
                shape: BoxShape {
                    width: 46
                    height: 8
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => {
            if (Kit.isBall(other.body))
                wire.arm(other.body, other.body.velocity.y < 0)
        }
    }

    Body {
        type: Body.Static
        position: wire.guardPoint
        fixtures: [
            Fixture {
                sensor: true
                categories: wire.railCategory
                collidesWith: wire.riderCategory
                shape: BoxShape {
                    width: 40
                    height: 8
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => wire.leave(other.body)
    }

    Body {
        type: Body.Static
        position: wire.exitPoint
        fixtures: [
            Fixture {
                sensor: true
                categories: wire.railCategory
                collidesWith: wire.riderCategory
                shape: BoxShape {
                    width: 26
                    height: 8
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => wire.leave(other.body)
    }

    Body {
        type: Body.Static
        position: Qt.vector2d(wire.m * -230, -200)
        fixtures: [
            Fixture {
                sensor: true
                categories: wire.railCategory
                collidesWith: wire.riderCategory
                shape: PolygonShape {
                    vertices: wire.track.map(point => Qt.point(wire.m * (point[0] + 230), point[1] + 200))
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onEndContact: (own, other) => wire.leave(other.body)
    }
}

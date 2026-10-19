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
    readonly property int railCategory: 16
    readonly property int riderCategory: 32
    readonly property real railThickness: 3
    readonly property var outerRail: frame.liftPoints([[250.0, 300.0], [250.0, 410.0], [249.5, 415.4], [248.1, 420.6], [245.8, 425.5], [242.7, 429.9], [238.9, 433.7], [234.5, 436.8], [229.6, 439.1], [224.4, 440.5], [219.0, 441.0], [213.6, 440.5], [208.4, 439.1], [203.5, 436.8], [199.1, 433.7], [195.3, 429.9], [192.2, 425.5], [189.9, 420.6], [188.5, 415.4], [188.0, 410.0], [188.0, 292.5], [188.0, 291.5], [188.1, 290.5], [188.1, 289.5], [188.3, 288.5], [188.4, 287.6], [197.6, 232.4], [197.7, 231.5], [197.9, 230.5], [197.9, 229.5], [198.0, 228.5], [198.0, 227.5], [198.0, -156.6], [197.8, -159.8], [197.3, -163.0], [196.5, -166.1], [195.3, -169.1], [193.8, -171.9], [147.2, -249.9], [145.7, -252.8], [144.5, -255.8], [143.7, -258.9], [143.2, -262.0], [143.0, -265.3], [143.0, -282.0]])
    readonly property var divider: frame.liftPoints([[218.0, 410.0], [218.0, 293.7], [218.0, 292.2], [218.1, 290.8], [218.2, 289.3], [218.4, 287.8], [218.6, 286.3], [227.4, 233.7], [227.6, 232.2], [227.8, 230.7], [227.9, 229.2], [228.0, 227.8], [228.0, 226.3], [228.0, -166.4], [227.7, -171.3], [227.0, -176.0], [225.7, -180.7], [223.9, -185.2], [221.6, -189.5], [175.5, -266.7], [174.6, -268.5], [173.9, -270.3], [173.4, -272.1], [173.1, -274.0], [173.0, -275.9], [173.0, -282.0]])
    readonly property var ties: [[[188, 410], [250, 410]], [[188, 340], [218, 340]], [[198, 60], [228, 60]], [[198, -120], [228, -120]]].map(tie => frame.liftPoints(tie))
    readonly property vector2d boardPoint: frame.lift(230 * m, 404)
    readonly property vector2d guardPoint: frame.lift(234 * m, 340)
    readonly property vector2d exitPoint: Qt.vector2d(158 * m, -277)
    readonly property real trackTop: frame.lift(0, 462).y
    readonly property var track: [[132, -292], [256, -292], [256, trackTop], [132, trackTop]]
    readonly property real artLeft: m > 0 ? 132 : -256
    readonly property real artWidth: 124
    readonly property real artBottom: -296
    readonly property real artHeight: trackTop - artBottom
    readonly property int confirmSteps: 4
    readonly property real trackMargin: 20
    property var riders: []
    property var ages: []
    property var inside: []

    function board(ball) {
        if (riders.indexOf(ball) >= 0)
            return
        const fixture = ball.fixtures[0]
        fixture.categories = riderCategory
        fixture.collidesWith = railCategory
        riders = riders.concat([ball])
        ages = ages.concat([0])
    }

    function onTrack(ball) {
        const x = m * ball.position.x
        const y = ball.position.y - (frame.floorIndex - 1) * Theme.fieldHeight
        return x > track[0][0] - trackMargin && x < track[1][0] + trackMargin
            && y > track[0][1] - trackMargin && y < trackTop + trackMargin
    }

    function check() {
        ages = ages.map(age => age + 1)
        const stray = riders.filter((ball, i) => !Kit.isBall(ball) || !onTrack(ball)
            || (inside.indexOf(ball) < 0 && ages[i] > confirmSteps))
        for (const ball of stray)
            leave(ball)
    }

    function leave(ball) {
        inside = inside.filter(entry => entry !== ball)
        const at = riders.indexOf(ball)
        if (!ball || at < 0)
            return
        riders = riders.filter(entry => entry !== ball)
        ages = ages.filter((entry, i) => i !== at)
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
        model: [wire.outerRail, wire.divider]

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

        function shifted(points, dx, dy) {
            return points.map(point => [point[0] + dx * wire.m, point[1] + dy])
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
            ctx.scale(sharp, sharp)
            ctx.lineJoin = "round"
            ctx.lineCap = "round"

            const rails = [wire.outerRail, wire.divider]
            for (const tie of wire.ties)
                stroke(ctx, shifted(tie, 2.5, -2.5), shade(0.4), 3, 0)
            for (const rail of rails)
                stroke(ctx, shifted(rail, 2.5, -2.5), shade(0.45), 3.5, 4)
            for (const tie of wire.ties)
                stroke(ctx, tie, Theme.iron, 2, 0)
            for (const rail of rails) {
                stroke(ctx, rail, Qt.darker(Theme.text, 1.5), 3.4, 4)
                stroke(ctx, shifted(rail, -0.6, 0.6), Theme.text, 1.3, 4)
            }

            const start = wire.outerRail[0]
            plate(ctx, [[start[0] - 4, start[1] - 3], [start[0] + 4, start[1] - 3], [start[0] + 4, start[1] + 3], [start[0] - 4, start[1] + 3]])
            screw(ctx, start)
            for (const end of wire.ties[0])
                screw(ctx, end)
            const lastOuter = wire.outerRail[wire.outerRail.length - 1]
            const lastInner = wire.divider[wire.divider.length - 1]
            plate(ctx, [[lastOuter[0] - 3, lastOuter[1] + 2], [lastInner[0] + 3, lastInner[1] + 2], [lastInner[0] + 3, lastInner[1] - 6], [lastOuter[0] - 3, lastOuter[1] - 6]])
            screw(ctx, [lastOuter[0], lastOuter[1] - 2])
            screw(ctx, [lastInner[0], lastInner[1] - 2])
        }

        Connections {
            target: wire
            function onOuterRailChanged() { art.requestPaint() }
            function onMChanged() { art.requestPaint() }
        }
    }

    Body {
        type: Body.Static
        position: wire.boardPoint
        fixtures: [
            Fixture {
                sensor: true
                shape: BoxShape {
                    width: 36
                    height: 8
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => {
            if (Kit.isBall(other.body) && other.body.velocity.y > 0)
                wire.board(other.body)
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
        fixtures: [
            Fixture {
                sensor: true
                categories: wire.railCategory
                collidesWith: wire.riderCategory
                shape: PolygonShape {
                    vertices: wire.track.map(point => Qt.point(wire.m * point[0], point[1]))
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => {
            if (wire.riders.indexOf(other.body) >= 0 && wire.inside.indexOf(other.body) < 0)
                wire.inside = wire.inside.concat([other.body])
        }
        onEndContact: (own, other) => wire.leave(other.body)
    }

    Connections {
        target: wire.riders.length > 0 ? Kit.worldOf(wire) : null
        function onStepped() { wire.check() }
    }
}

import QtQuick
import QtQuick.Window
import Box2D 1.0
import Pinball 1.0
import "../game"
import ".."
import "kit.js" as Kit

Item {
    id: ramp

    property var path: [[0, 0], [0, 200]]
    property int crest: path.length - 1
    property real exitHeight: 0.4
    property real minSpeed: 450
    property real laneWidth: 34
    property real lip: 14
    property real throat: 26
    property real spacing: 8
    property real mirror: 1
    property Item frame: null
    property bool lifted: frame !== null
    property bool active: true
    property string questId
    property string symbol
    property vector2d symbolPosition: Qt.vector2d(geo.entry.x - geo.heading.x * 46, geo.entry.y - geo.heading.y * 46)
    property real symbolSize: 40
    property string insertState: "off"
    property string soundName: "chime_up"
    property string rejectSound: ""
    property int score: 500
    property var floor: null
    property color plastic: Theme.spark
    readonly property int railCategory: 64
    readonly property int riderCategory: 128
    readonly property real railThickness: 3
    readonly property real shadowDistance: 5
    readonly property real tieSpacing: 28
    readonly property real shadowLift: 7
    readonly property real exitSlack: 3
    readonly property real centring: 6
    readonly property var geo: build(lifted && frame ? frame.liftPoints(path) : path, mirror)
    readonly property vector2d entry: geo.entry
    readonly property vector2d exit: geo.exit
    readonly property real sensorRadius: laneWidth / 2
    readonly property real climbLength: geo.crestS
    readonly property real climbWork: solveWork(geo, minSpeed)
    readonly property real threshold: Math.sqrt(2 * hardest(geo, climbWork))
    property var riders: []
    property var hints: []
    property var spots: []
    property int madeCount: 0
    property int rejectedCount: 0
    property real entrySpeed: 0

    signal made()
    signal rejected()

    z: Theme.zElements + 2

    function smooth(points) {
        if (points.length < 3)
            return { line: points.map(p => [p[0], p[1]]), knots: points.map((p, i) => i) }
        const line = [[points[0][0], points[0][1]]]
        const knots = [0]
        for (let i = 0; i < points.length - 1; ++i) {
            const p0 = points[Math.max(0, i - 1)]
            const p1 = points[i]
            const p2 = points[i + 1]
            const p3 = points[Math.min(points.length - 1, i + 2)]
            const count = Math.max(1, Math.ceil(Math.hypot(p2[0] - p1[0], p2[1] - p1[1]) / spacing))
            for (let k = 1; k <= count; ++k) {
                const t = k / count
                const t2 = t * t
                const t3 = t2 * t
                line.push([0, 1].map(j => 0.5 * (2 * p1[j] + (p2[j] - p0[j]) * t
                    + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t2
                    + (3 * p1[j] - p0[j] - 3 * p2[j] + p3[j]) * t3)))
            }
            knots.push(line.length - 1)
        }
        return { line: line, knots: knots }
    }

    function build(points, m) {
        const mirrored = points.map(p => [m * p[0], p[1]])
        const smoothed = smooth(mirrored)
        const first = smoothed.line[0]
        const second = smoothed.line[1]
        const lead = Math.hypot(second[0] - first[0], second[1] - first[1])
        const heading = Qt.vector2d((second[0] - first[0]) / lead, (second[1] - first[1]) / lead)
        const centre = [[first[0] - heading.x * lip, first[1] - heading.y * lip]].concat(smoothed.line)
        const along = [-lip]
        for (let i = 1; i < centre.length; ++i)
            along.push(along[i - 1] + Math.hypot(centre[i][0] - centre[i - 1][0], centre[i][1] - centre[i - 1][1]))
        const half = laneWidth / 2 + railThickness / 2
        const left = []
        const right = []
        for (let i = 0; i < centre.length; ++i) {
            const a = centre[Math.max(0, i - 1)]
            const b = centre[i]
            const c = centre[Math.min(centre.length - 1, i + 1)]
            const inLen = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1
            const outLen = Math.hypot(c[0] - b[0], c[1] - b[1]) || 1
            const dIn = i > 0 ? [(b[0] - a[0]) / inLen, (b[1] - a[1]) / inLen] : [(c[0] - b[0]) / outLen, (c[1] - b[1]) / outLen]
            const dOut = i < centre.length - 1 ? [(c[0] - b[0]) / outLen, (c[1] - b[1]) / outLen] : dIn
            let nx = -(dIn[1] + dOut[1])
            let ny = dIn[0] + dOut[0]
            const n = Math.hypot(nx, ny) || 1
            nx /= n
            ny /= n
            const miter = Math.min(2, 1 / Math.max(0.5, nx * -dOut[1] + ny * dOut[0]))
            left.push([b[0] + nx * half * miter, b[1] + ny * half * miter])
            right.push([b[0] - nx * half * miter, b[1] - ny * half * miter])
        }
        const crestIndex = smoothed.knots[Math.max(1, Math.min(points.length - 1, crest))] + 1
        const crestS = along[crestIndex]
        const length = along[along.length - 1]
        const heights = along.map(s => s <= 0 ? 0 : s <= crestS ? s / crestS
            : 1 - (1 - exitHeight) * (s - crestS) / Math.max(1, length - crestS))
        let throatIndex = 1
        while (throatIndex < centre.length - 2 && along[throatIndex] < throat)
            throatIndex += 1
        const xs = left.concat(right).map(p => p[0])
        const ys = left.concat(right).map(p => p[1])
        const segments = []
        for (const rail of [left, right])
            for (let i = 0; i < rail.length - 1; ++i)
                segments.push({ a: rail[i], b: rail[i + 1], flank: i < throatIndex })
        return {
            centre: centre, along: along, left: left, right: right, heights: heights, segments: segments,
            heading: heading, throatIndex: throatIndex, crestS: crestS, length: length,
            entry: Qt.vector2d(first[0], first[1]),
            exit: Qt.vector2d(centre[centre.length - 1][0], centre[centre.length - 1][1]),
            crestPoint: Qt.vector2d(centre[crestIndex][0], centre[crestIndex][1]),
            minX: Math.min.apply(null, xs) - 16, maxX: Math.max.apply(null, xs) + 16,
            minY: Math.min.apply(null, ys) - 16, maxY: Math.max.apply(null, ys) + 16
        }
    }

    function hardest(g, work) {
        let most = 0
        for (let i = 1; i < g.centre.length; ++i)
            most = Math.max(most, Physics.gravityPx * (g.centre[i][1] - g.entry.y) + work * g.heights[i])
        return most
    }

    function solveWork(g, speed) {
        const need = speed * speed / 2
        if (hardest(g, 0) >= need)
            return 0
        let low = 0
        let high = 2 * need + Physics.gravityPx * 2000
        for (let k = 0; k < 50; ++k) {
            const mid = (low + high) / 2
            if (hardest(g, mid) < need)
                low = mid
            else
                high = mid
        }
        return high
    }

    function heightAt(s) {
        if (s <= 0)
            return 0
        if (s <= geo.crestS)
            return s / geo.crestS
        return 1 - (1 - exitHeight) * (s - geo.crestS) / Math.max(1, geo.length - geo.crestS)
    }

    function slopeAt(s) {
        if (s <= 0 || geo.crestS <= 0)
            return 0
        if (s <= geo.crestS)
            return -climbWork / geo.crestS
        return climbWork * (1 - exitHeight) / Math.max(1, geo.length - geo.crestS)
    }

    function localOf(ball) {
        const shift = Kit.physicsOffset(ball.parent).minus(Kit.physicsOffset(ramp))
        return ball.position.plus(shift)
    }

    function project(p, hint) {
        const c = geo.centre
        const last = c.length - 2
        let best = null
        for (let i = Math.max(0, hint - 3); i <= Math.min(last, hint + 3); ++i) {
            const a = c[i]
            const b = c[i + 1]
            const len = geo.along[i + 1] - geo.along[i]
            const dx = (b[0] - a[0]) / len
            const dy = (b[1] - a[1]) / len
            const u = (p.x - a[0]) * dx + (p.y - a[1]) * dy
            const clamped = i === 0 ? Math.min(u, len) : i === last ? Math.max(u, 0) : Math.max(0, Math.min(len, u))
            const lateral = (p.y - a[1]) * dx - (p.x - a[0]) * dy
            const gap = Math.hypot(u - clamped, lateral)
            if (!best || gap < best.gap)
                best = { gap: gap, seg: i, s: geo.along[i] + clamped, lateral: lateral, tx: dx, ty: dy }
        }
        return best
    }

    function board(ball) {
        if (riders.indexOf(ball) >= 0)
            return
        const speed = Kit.speed(ball)
        const rise = geo.entry.y - localOf(ball).y
        entrySpeed = Math.sqrt(Math.max(0, speed * speed - 2 * Physics.gravityPx * rise))
        const fixture = ball.fixtures[0]
        fixture.categories = riderCategory
        fixture.collidesWith = railCategory
        riders = riders.concat([ball])
        hints = hints.concat([0])
        flap.restart()
    }

    function leave(ball) {
        const at = riders.indexOf(ball)
        if (at < 0)
            return
        riders = riders.filter(entry => entry !== ball)
        hints = hints.filter((entry, i) => i !== at)
        if (!ball || !ball.fixtures)
            return
        const fixture = ball.fixtures[0]
        fixture.categories = 1
        fixture.collidesWith = -1
    }

    function pass() {
        madeCount += 1
        if (!active)
            return
        GameSound.play(soundName)
        GameHaptics.play("hit")
        const f = Kit.floorOf(ramp)
        if (f)
            f.points(score, exit)
        Kit.report(ramp)
        made()
    }

    function refuse() {
        rejectedCount += 1
        if (rejectSound !== "")
            GameSound.play(rejectSound)
        rejected()
    }

    function simulateHit() { pass() }

    function check() {
        const world = Kit.worldOf(ramp)
        const dt = world ? world.timeStep : 1 / 60
        const done = []
        const back = []
        const lost = []
        const nextHints = hints.slice()
        const nextSpots = []
        for (let i = 0; i < riders.length; ++i) {
            const ball = riders[i]
            if (!Kit.isBall(ball)) {
                lost.push(ball)
                continue
            }
            const q = project(localOf(ball), hints[i])
            nextHints[i] = q.seg
            if (q.s >= geo.length - exitSlack) {
                done.push(ball)
                continue
            }
            if (q.s < -lip - 20) {
                back.push(ball)
                continue
            }
            if (Math.abs(q.lateral) > laneWidth / 2 + 14) {
                lost.push(ball)
                continue
            }
            const v = ball.velocity
            const along = v.x * q.tx + v.y * q.ty + slopeAt(q.s) * dt
            if (q.s > 0) {
                const across = -q.lateral * centring
                ball.velocity = Qt.vector2d(q.tx * along - q.ty * across, q.ty * along + q.tx * across)
            } else {
                const a = slopeAt(q.s) * dt
                ball.velocity = Qt.vector2d(v.x + q.tx * a, v.y + q.ty * a)
            }
            const p = localOf(ball)
            nextSpots.push({ x: p.x, y: p.y, h: heightAt(q.s) })
        }
        hints = nextHints
        spots = nextSpots
        for (const ball of lost)
            leave(ball)
        for (const ball of back) {
            leave(ball)
            refuse()
        }
        for (const ball of done) {
            leave(ball)
            pass()
        }
    }

    Component.onCompleted: Kit.enroll(ramp)

    Component.onDestruction: {
        for (const ball of riders)
            leave(ball)
    }

    Insert {
        visible: ramp.symbol !== ""
        symbol: ramp.symbol
        size: ramp.symbolSize
        cx: ramp.symbolPosition.x
        cy: ramp.symbolPosition.y
        insertState: ramp.insertState
    }

    Repeater {
        model: ramp.geo.segments

        Body {
            required property var modelData
            readonly property real ax: modelData.a[0]
            readonly property real ay: modelData.a[1]
            readonly property real bx: modelData.b[0]
            readonly property real by: modelData.b[1]
            readonly property real span: Math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay))

            type: Body.Static
            position: Qt.vector2d((ax + bx) / 2, (ay + by) / 2)
            angle: Math.atan2(by - ay, bx - ax)
            fixtures: [
                Fixture {
                    friction: Physics.wallFriction
                    restitution: Physics.wallRestitution
                    categories: modelData.flank ? 1 | ramp.railCategory : ramp.railCategory
                    collidesWith: modelData.flank ? -1 : ramp.riderCategory
                    shape: PolygonShape {
                        vertices: [
                            Qt.point(-span / 2 - 1, -ramp.railThickness / 2),
                            Qt.point(span / 2 + 1, -ramp.railThickness / 2),
                            Qt.point(span / 2 + 1, ramp.railThickness / 2),
                            Qt.point(-span / 2 - 1, ramp.railThickness / 2)
                        ]
                        fillColor: Theme.clear
                        strokeColor: Theme.clear
                    }
                }
            ]
        }
    }

    Canvas {
        id: art

        readonly property real sharp: Math.max(2, Theme.tableScale * Screen.devicePixelRatio) / Screen.devicePixelRatio

        x: ramp.geo.minX
        y: ramp.geo.minY
        width: (ramp.geo.maxX - ramp.geo.minX) * sharp
        height: (ramp.geo.maxY - ramp.geo.minY) * sharp
        antialiasing: true
        transform: Scale {
            xScale: 1 / art.sharp
            yScale: 1 / art.sharp
        }

        function at(point) {
            return [point[0] - ramp.geo.minX, point[1] - ramp.geo.minY]
        }

        function trace(ctx, points) {
            const p = points.map(at)
            ctx.moveTo(p[0][0], p[0][1])
            for (let i = 1; i < p.length; ++i)
                ctx.lineTo(p[i][0], p[i][1])
        }

        function stroke(ctx, points, color, width) {
            ctx.beginPath()
            trace(ctx, points)
            ctx.strokeStyle = color
            ctx.lineWidth = width
            ctx.stroke()
        }

        function fill(ctx, points, color) {
            ctx.beginPath()
            trace(ctx, points)
            ctx.closePath()
            ctx.fillStyle = color
            ctx.fill()
        }

        function dropped(points) {
            return points.map(p => [p[0] + ramp.shadowDistance, p[1] - ramp.shadowDistance])
        }

        function shade(alpha) {
            return Qt.rgba(0, 0, 0, alpha)
        }

        function tint(color, alpha) {
            return Qt.rgba(color.r, color.g, color.b, alpha)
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
            fill(ctx, points, tint(Theme.brass, 0.85))
            ctx.beginPath()
            trace(ctx, points.concat([points[0]]))
            ctx.strokeStyle = Qt.darker(Theme.brass, 1.6)
            ctx.lineWidth = 1
            ctx.stroke()
        }

        function chevron(ctx, s, color) {
            const g = ramp.geo
            let i = 1
            while (i < g.centre.length - 1 && g.along[i] < s)
                i += 1
            const c = g.centre[i]
            const d = [g.centre[i][0] - g.centre[i - 1][0], g.centre[i][1] - g.centre[i - 1][1]]
            const n = Math.hypot(d[0], d[1]) || 1
            const tx = d[0] / n
            const ty = d[1] / n
            const w = ramp.laneWidth * 0.32
            ctx.beginPath()
            trace(ctx, [[c[0] - ty * w - tx * 5, c[1] + tx * w - ty * 5], [c[0] + tx * 4, c[1] + ty * 4], [c[0] + ty * w - tx * 5, c[1] - tx * w - ty * 5]])
            ctx.strokeStyle = color
            ctx.lineWidth = 3
            ctx.stroke()
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.scale(sharp, sharp)
            ctx.lineJoin = "round"
            ctx.lineCap = "round"

            const g = ramp.geo
            const t = g.throatIndex
            const left = g.left
            const right = g.right
            const deckLeft = left.slice(t)
            const deckRight = right.slice(t)
            const ties = []
            let nextTie = g.along[t] + ramp.tieSpacing
            for (let i = t + 1; i < left.length - 2; ++i) {
                if (g.along[i] >= nextTie) {
                    ties.push(i)
                    nextTie += ramp.tieSpacing
                }
            }

            fill(ctx, dropped(deckLeft).concat(dropped(deckRight).reverse()), shade(0.28))
            for (const i of ties)
                stroke(ctx, dropped([left[i], right[i]]), shade(0.35), 3)
            stroke(ctx, dropped(left), shade(0.35), 3.5)
            stroke(ctx, dropped(right), shade(0.35), 3.5)

            const throatLeft = left.slice(0, t + 1)
            const throatRight = right.slice(0, t + 1)
            fill(ctx, throatLeft.concat(throatRight.slice().reverse()), shade(0.55))
            fill(ctx, deckLeft.concat(deckRight.slice().reverse()), tint(ramp.plastic, 0.34))
            ctx.lineCap = "butt"
            stroke(ctx, g.centre.slice(t, g.centre.length - 2), tint(ramp.plastic, 0.12), ramp.laneWidth * 0.5)
            ctx.lineCap = "round"

            for (const i of ties)
                stroke(ctx, [left[i], right[i]], Qt.darker(Theme.text, 2.2), 2)

            const lit = ramp.insertState !== "off"
            for (const s of [g.along[t] + 10, g.along[t] + 26, g.along[t] + 42])
                if (s < g.length - 10)
                    chevron(ctx, s, lit ? tint(Theme.amber, 0.85) : tint(Theme.paint, 0.35))

            for (const rail of [left, right]) {
                stroke(ctx, rail, Qt.darker(Theme.text, 1.5), 3.4)
                stroke(ctx, rail.map(p => [p[0] - 0.6 * ramp.mirror, p[1] + 0.6]), Theme.text, 1.3)
            }

            const mouthLeft = left[1]
            const mouthRight = right[1]
            plate(ctx, [left[0], right[0], [mouthRight[0] * 0.8 + right[0][0] * 0.2, mouthRight[1] * 0.8 + right[0][1] * 0.2],
                        [mouthLeft[0] * 0.8 + left[0][0] * 0.2, mouthLeft[1] * 0.8 + left[0][1] * 0.2]])
            stroke(ctx, [mouthLeft, mouthRight], Qt.darker(Theme.brass, 1.4), 2)
            screw(ctx, left[0])
            screw(ctx, right[0])

            const endLeft = left[left.length - 1]
            const endRight = right[right.length - 1]
            const backLeft = left[left.length - 3]
            const backRight = right[right.length - 3]
            plate(ctx, [endLeft, endRight, backRight, backLeft])
            screw(ctx, [(endLeft[0] + backLeft[0]) / 2, (endLeft[1] + backLeft[1]) / 2])
            screw(ctx, [(endRight[0] + backRight[0]) / 2, (endRight[1] + backRight[1]) / 2])
        }

        Connections {
            target: ramp
            function onGeoChanged() { art.requestPaint() }
            function onInsertStateChanged() { art.requestPaint() }
        }
    }

    Rectangle {
        id: flapGlow

        readonly property vector2d mouth: Qt.vector2d(ramp.geo.entry.x - ramp.geo.heading.x * ramp.lip / 2, ramp.geo.entry.y - ramp.geo.heading.y * ramp.lip / 2)

        x: mouth.x - width / 2
        y: mouth.y - height / 2
        width: ramp.lip
        height: ramp.laneWidth + 4
        radius: 3
        rotation: Math.atan2(ramp.geo.heading.y, ramp.geo.heading.x) * 180 / Math.PI
        color: Theme.amber
        opacity: 0

        SequentialAnimation {
            id: flap
            NumberAnimation { target: flapGlow; property: "opacity"; to: 0.8; duration: 40 }
            NumberAnimation { target: flapGlow; property: "opacity"; to: 0; duration: 260 }
        }
    }

    Repeater {
        model: 3

        Rectangle {
            required property int index
            readonly property var spot: index < ramp.spots.length ? ramp.spots[index] : null
            readonly property real lift: spot ? 2 + ramp.shadowLift * spot.h : 0

            visible: spot !== null
            x: spot ? spot.x + lift - 12 : 0
            y: spot ? spot.y - lift - 12 : 0
            width: 24
            height: 24
            radius: 12
            color: Qt.rgba(0, 0, 0, 0.35)
        }
    }

    Body {
        type: Body.Static
        position: Qt.vector2d(ramp.geo.entry.x - ramp.geo.heading.x * ramp.lip / 2, ramp.geo.entry.y - ramp.geo.heading.y * ramp.lip / 2)
        angle: Math.atan2(ramp.geo.heading.y, ramp.geo.heading.x)
        fixtures: [
            Fixture {
                sensor: true
                shape: BoxShape {
                    width: ramp.lip
                    height: ramp.laneWidth - 2
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => {
            const b = other.body
            if (Kit.isBall(b) && b.velocity.x * ramp.geo.heading.x + b.velocity.y * ramp.geo.heading.y > 0)
                ramp.board(b)
        }
    }

    Connections {
        target: Kit.worldOf(ramp)
        enabled: ramp.riders.length > 0
        function onStepped() { ramp.check() }
    }
}

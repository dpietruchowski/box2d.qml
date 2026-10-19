import QtQuick
import QtQuick.Window
import Box2D 1.0
import Pinball 1.0
import "../game"
import "floortools.js" as Tools

Window {
    id: root

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    visible: true

    readonly property var args: Tools.parseArgs(harnessArgs)
    readonly property int fromFloor: Math.max(1, Math.min(9, parseInt(args.from || "1")))
    readonly property int toFloor: fromFloor + 1
    readonly property real speed: parseFloat(args.speed || "2000")
    readonly property int settleMs: parseInt(args.settle || "4000")
    readonly property string outPath: String(args.out || "tmp/entrycheck/entry-" + fromFloor + "-" + speed + ".md")

    property var ball: null
    property real startedAt: 0
    property real crossedAt: -1
    property real releasedAt: -1
    property int highest: 0
    property real lastRecord: -1000
    property var gate: null
    property var contact: null
    property var lastVelocity: null
    property var trace: []
    property string header: ""
    property var restTips: null
    property var zone: null
    property var line: null
    property real prevLocal: 0
    property bool underGuide: false
    property bool freeLast: false
    property var zoneTouch: null
    property var fellAt: null
    property var contacts: []

    FlipperInput {
        id: input
    }

    FloorStage {
        id: stage
        flow: flow
        leftActive: input.leftActive
        rightActive: input.rightActive
        viewHeight: root.height
    }

    GameFlow {
        id: flow
        stage: stage
        input: input
    }

    Timer {
        id: startDelay
        interval: 400
        running: true
        onTriggered: root.begin()
    }

    Timer {
        id: sampler
        interval: 10
        repeat: true
        onTriggered: root.sample()
    }

    function begin() {
        const info = Quest.floorInfo(fromFloor)
        if (args.height !== undefined)
            Theme.fieldHeight = parseFloat(args.height)
        Quest.resetNight()
        Quest.devGrant("stairs." + fromFloor)
        stage.reload()
        flow.phase = "play"
        flow.floor = fromFloor
        stage.jumpTo(fromFloor)
        const frame = stage.frame
        const custom = args.x !== undefined
        const spot = custom ? frame.p(parseFloat(args.x), parseFloat(args.y)) : Qt.vector2d(frame.stairsIcon.x, frame.stairsIcon.y - 120)
        const dx = custom ? parseFloat(args.vx || "0") / speed : 0
        const dy = custom ? parseFloat(args.vy || "0") / speed : 1
        header = "Floor " + fromFloor + " to " + toFloor + ", entrySide " + info.entrySide
            + ", stairsSide " + info.stairsSide + ", stairsOpen " + Quest.stairsOpen(fromFloor)
            + ", frame.stairsOpen " + frame.stairsOpen + ", frame.stairsPassage " + frame.stairsPassage
            + ", ball at local (" + spot.x.toFixed(1) + ", " + spot.y.toFixed(1)
            + ") in the stairs lane, launch speed " + speed + " px/s, direction (" + dx.toFixed(3) + ", " + dy.toFixed(3) + ")."
            + " Report path: " + outPath + "."
        flow.balls.clear()
        ball = flow.balls.spawn(stage.worldPoint(spot.x, spot.y, fromFloor),
                                Qt.vector2d(dx * speed, dy * speed))
        lastVelocity = Qt.vector2d(dx * speed, dy * speed)
        restTips = restTipsOf(frame)
        startedAt = Date.now()
        sampler.start()
    }

    function sample() {
        if (!ball || flow.balls.balls.indexOf(ball) < 0) {
            header += " Ball removed at " + (Date.now() - startedAt) + " ms."
            finish()
            return
        }
        const now = Date.now() - startedAt
        const p = ball.position
        const v = ball.velocity
        const floorNow = flow.floor
        const local = stage.localY(ball, toFloor)
        if (crossedAt < 0 && floorNow === toFloor)
            crossedAt = now
        highest = Math.max(highest, floorNow)
        if (releasedAt < 0 && floorNow === toFloor && !flow.balls.carried && local > -60)
            releasedAt = now
        if (!gate && floorNow === toFloor && Math.abs(p.x) <= Theme.fieldWidth / 2 && local >= -97 && local <= -40)
            gate = { t: now, x: p.x, y: local, vx: v.x, vy: v.y }
        if (!contact && now > 0 && lastVelocity
                && Math.abs(v.x - lastVelocity.x) + Math.abs(v.y - lastVelocity.y) > 150)
            contact = { t: now, floor: floorNow, x: p.x, y: stage.localY(ball, floorNow),
                        before: lastVelocity, after: Qt.vector2d(v.x, v.y) }
        const free = !flow.balls.carried
        const wasFree = freeLast
        freeLast = free
        const jolt = free && wasFree && crossedAt >= 0 && lastVelocity
            && Math.abs(v.x - lastVelocity.x) + Math.abs(v.y - lastVelocity.y) > 150
        if (crossedAt >= 0 && floorNow === toFloor && free) {
            if (!underGuide && local <= 0 && local >= Theme.fieldBottom && underInlane(stage.frame, p.x, local))
                underGuide = true
            if (!zone && prevLocal > -270 && local <= -270)
                zone = { t: now - crossedAt, x: p.x, vx: v.x, vy: v.y }
            if (!line && prevLocal > -420 && local <= -420 && v.y < 0)
                line = { t: now - crossedAt, x: p.x, vx: v.x, vy: v.y, side: classify(p.x) }
            if (!zoneTouch && jolt && local <= -270 && local >= -420)
                zoneTouch = { t: now - crossedAt, x: p.x }
            prevLocal = local
        }
        if (crossedAt >= 0 && floorNow === fromFloor && fellAt === null)
            fellAt = now - crossedAt
        if (jolt && now - crossedAt >= 20 && contacts.length < 40)
            contacts.push({ t: now - crossedAt, floor: floorNow, x: p.x, y: local, speed: Math.hypot(v.x, v.y) })
        lastVelocity = Qt.vector2d(v.x, v.y)
        if (now - lastRecord >= (now < 300 ? 10 : 100)) {
            lastRecord = now
            trace.push({ t: now, floor: floorNow, x: p.x, y: stage.localY(ball, floorNow), vx: v.x, vy: v.y })
        }
        if ((crossedAt >= 0 && now - crossedAt > settleMs) || now > 12000)
            finish()
    }

    function walk(item, visit) {
        if (visit(item))
            return true
        const kids = item.children
        if (!kids)
            return false
        for (let i = 0; i < kids.length; ++i)
            if (walk(kids[i], visit))
                return true
        return false
    }

    function flipperBody(frame, side) {
        let found = null
        walk(frame, function(item) {
            if (item.pivotPosition !== undefined && item.lowerAngle !== undefined && item.side === side) {
                found = item
                return true
            }
            return false
        })
        return found
    }

    function restTipsOf(frame) {
        const tips = []
        const sides = [1, -1]
        for (let s = 0; s < 2; ++s) {
            const fl = frame.flippers[s]
            const body = flipperBody(frame, sides[s])
            if (!body)
                return null
            tips.push(fl.pivot.x + fl.length * fl.side * Math.cos(body.rotation * Math.PI / 180))
        }
        return tips
    }

    function underInlane(frame, x, y) {
        const guide = frame.inlaneGuide
        const ax = Math.abs(x)
        if (ax < Math.abs(guide[0][0]) || ax > Math.abs(guide[guide.length - 1][0]) + 6)
            return false
        for (let i = 0; i + 1 < guide.length; ++i) {
            const x0 = Math.abs(guide[i][0])
            const x1 = Math.abs(guide[i + 1][0])
            if (x1 > x0 && ax >= x0 && ax <= x1)
                return y < guide[i][1] + (guide[i + 1][1] - guide[i][1]) * (ax - x0) / (x1 - x0)
        }
        return y < guide[guide.length - 1][1]
    }

    function classify(x) {
        if (!restTips)
            return "unknown"
        const guide = stage.frame.inlaneGuide
        if (underGuide || Math.abs(x) > Math.abs(guide[guide.length - 1][0]) + 6)
            return x < 0 ? "L-out" : "R-out"
        if (x < restTips[0])
            return "L-flip"
        if (x > restTips[1])
            return "R-flip"
        return "centre"
    }

    function finish() {
        sampler.stop()
        const lines = [header]
        if (contact)
            lines.push("First contact at t " + contact.t + " ms on floor " + contact.floor + ": x " + contact.x.toFixed(1)
                       + ", local y " + contact.y.toFixed(1) + ", v " + contact.before.x.toFixed(0) + "," + contact.before.y.toFixed(0)
                       + " -> " + contact.after.x.toFixed(0) + "," + contact.after.y.toFixed(0))
        else
            lines.push("First contact: none")
        if (gate)
            lines.push("Gate (side opening, |x| <= " + Theme.fieldWidth / 2 + ", local y -97..-40) at t " + gate.t + " ms: x " + gate.x.toFixed(1)
                       + ", y " + gate.y.toFixed(1) + ", vx " + gate.vx.toFixed(0) + ", vy " + gate.vy.toFixed(0))
        else
            lines.push("Gate: not reached")
        lines.push("Floor change to " + toFloor + ": " + (crossedAt >= 0 ? "t " + crossedAt + " ms" : "not reached"))
        const passed = releasedAt >= 0 && highest === toFloor
        lines.push("Released on floor " + toFloor + ": " + (releasedAt >= 0 ? "t " + releasedAt + " ms" : "no")
                   + ", highest floor " + highest)
        if (ball && flow.balls.balls.indexOf(ball) >= 0)
            lines.push("RESULT " + (passed ? "PASS" : "FAIL") + ": floor " + flow.floor + ", x "
                       + ball.position.x.toFixed(1) + ", local y " + stage.localY(ball, flow.floor).toFixed(1)
                       + ", carried " + (flow.balls.carried !== null))
        else
            lines.push("RESULT FAIL: ball removed")
        lines.push("Flipper zone (local y <= -270) after floor change: " + (zone ? "+" + zone.t + " ms, x " + zone.x.toFixed(1) + ", vx " + zone.vx.toFixed(0) + ", vy " + zone.vy.toFixed(0) : "not reached"))
        lines.push("Flipper zone contact (local y -420..-270) after floor change: " + (zoneTouch ? "+" + zoneTouch.t + " ms, x " + zoneTouch.x.toFixed(1) : "none"))
        lines.push("Flipper line (local y <= -420, falling) after floor change: " + (line ? "+" + line.t + " ms, x " + line.x.toFixed(1) + ", vx " + line.vx.toFixed(0) + ", vy " + line.vy.toFixed(0) + ", class " + line.side : "not reached"))
        lines.push("Under inlane guide at any time: " + (underGuide ? "yes" : "no"))
        lines.push("Fall back to floor " + fromFloor + " after floor change: " + (fellAt !== null ? "+" + fellAt + " ms" : "no"))
        lines.push("Contacts after floor change: " + (contacts.length ? contacts.map(c => "+" + c.t + " ms floor " + c.floor + " x " + c.x.toFixed(1) + " y " + c.y.toFixed(1) + " speed " + c.speed.toFixed(0)).join("; ") : "none"))
        if (ball && flow.balls.balls.indexOf(ball) >= 0)
            lines.push("Speed at end: " + Math.hypot(ball.velocity.x, ball.velocity.y).toFixed(0) + " px/s")
        lines.push("")
        lines.push("| t (ms) | floor | x | local y | vx | vy |")
        lines.push("|---|---|---|---|---|---|")
        for (const s of trace)
            lines.push("| " + s.t + " | " + s.floor + " | " + s.x.toFixed(1) + " | " + s.y.toFixed(1)
                       + " | " + s.vx.toFixed(0) + " | " + s.vy.toFixed(0) + " |")
        const text = lines.join("\n") + "\n"
        console.log(text)
        Tools.writeFile(Qt.resolvedUrl("../../../" + outPath), text, function(saved) {
            console.log(saved ? "report written to " + outPath : "report not written, run with QML_XHR_ALLOW_FILE_WRITE=1")
            Qt.exit(0)
        })
    }
}

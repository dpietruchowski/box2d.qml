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
        const spot = custom ? frame.p(parseFloat(args.x), parseFloat(args.y))
                            : frame.leftEntry ? frame.lift(184.6, 470.9) : frame.lift(frame.stairsSide * 218.95, 476.95)
        const outward = args.dir === "outward"
        const dx = custom ? parseFloat(args.vx || "0") / speed
                          : outward ? (frame.leftEntry ? 0.766 : frame.stairsSide * 0.7071)
                                    : (frame.leftEntry || frame.stairsSide < 0 ? 0.766 : -0.766)
        const dy = custom ? parseFloat(args.vy || "0") / speed : outward && !frame.leftEntry ? 0.7071 : 0.643
        header = "Floor " + fromFloor + " to " + toFloor + ", entrySide " + info.entrySide
            + ", stairsSide " + info.stairsSide + ", stairsOpen " + Quest.stairsOpen(fromFloor)
            + ", frame.stairsOpen " + frame.stairsOpen + ", frame.stairsPassage " + frame.stairsPassage
            + ", ball in passage sensor of floor " + fromFloor + " at local (" + spot.x.toFixed(1) + ", " + spot.y.toFixed(1)
            + "), launch speed " + speed + " px/s, direction " + (outward ? "outward (opus formula)" : "arc tangent")
            + " (" + dx.toFixed(3) + ", " + dy.toFixed(3) + ")."
        flow.balls.clear()
        ball = flow.balls.spawn(stage.worldPoint(spot.x, spot.y, fromFloor),
                                Qt.vector2d(dx * speed, dy * speed))
        lastVelocity = Qt.vector2d(dx * speed, dy * speed)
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
        lastVelocity = Qt.vector2d(v.x, v.y)
        if (now - lastRecord >= (now < 300 ? 10 : 100)) {
            lastRecord = now
            trace.push({ t: now, floor: floorNow, x: p.x, y: stage.localY(ball, floorNow), vx: v.x, vy: v.y })
        }
        if ((crossedAt >= 0 && now - crossedAt > settleMs) || now > 12000)
            finish()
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

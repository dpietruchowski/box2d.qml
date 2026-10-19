import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"
import "floortools.js" as Tools

Window {
    id: root

    readonly property var args: Tools.parseArgs(harnessArgs)
    readonly property real ballRadius: 12
    readonly property real columnHalfWidth: 20
    readonly property real dropStep: Number(args.step || "0.5")
    readonly property real dropOffset: Number(args.offset || "0.13")
    readonly property real dropSpeed: 150
    readonly property real trialSeconds: Number(args.seconds || "6")
    readonly property real restSpeed: 8
    readonly property real restSeconds: 2
    readonly property real playTop: -300
    readonly property real drainY: -470
    readonly property real contactReach: 2

    property var stuck: []
    property var strayed: []
    property int trials: 0
    property int cursor: 0
    property var xs: []
    property bool pass: true

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    visible: true
    color: Theme.backdrop
    title: "HatchCheck"

    function walk(item, visit) {
        visit(item)
        const kids = item.children
        if (!kids)
            return
        for (let i = 0; i < kids.length; ++i)
            walk(kids[i], visit)
    }

    function pointSegment(p, a, b) {
        const dx = b.x - a.x
        const dy = b.y - a.y
        const len2 = dx * dx + dy * dy
        let t = len2 > 0 ? ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2 : 0
        t = Math.max(0, Math.min(1, t))
        return Math.hypot(p.x - a.x - dx * t, p.y - a.y - dy * t)
    }

    function bodyGap(item, shape, p) {
        const c = item.position
        if (shape.radius !== undefined)
            return Math.hypot(p.x - c.x, p.y - c.y) - shape.radius
        if (shape.width !== undefined && shape.height !== undefined) {
            const cos = Math.cos(-item.angle)
            const sin = Math.sin(-item.angle)
            const dx = p.x - c.x
            const dy = p.y - c.y
            const qx = Math.abs(dx * cos - dy * sin) - shape.width / 2
            const qy = Math.abs(dx * sin + dy * cos) - shape.height / 2
            return Math.hypot(Math.max(qx, 0), Math.max(qy, 0)) + Math.min(Math.max(qx, qy), 0)
        }
        return Infinity
    }

    function itemName(item) {
        for (let p = item, i = 0; i < 3 && p; ++i, p = p.parent)
            if (typeof p.questId === "string" && p.questId !== "")
                return p.questId
        return String(item.parent ? item.parent : item).replace(/_QML.*|\(.*/, "")
    }

    function touching(p) {
        const names = []
        walk(host.floor, function(item) {
            if (item.fixtures !== undefined && item.position !== undefined) {
                for (let f = 0; f < item.fixtures.length; ++f) {
                    const shape = item.fixtures[f].shape
                    if (shape && bodyGap(item, shape, p) <= ballRadius + contactReach)
                        names.push(itemName(item) + "@" + Math.round(item.position.x) + "," + Math.round(item.position.y))
                }
            }
            if (item.positionA !== undefined && item.positionB !== undefined
                    && pointSegment(p, item.positionA, item.positionB) <= ballRadius + contactReach + (item.thickness || 0) / 2)
                names.push("wall@" + Math.round(item.positionA.x) + "," + Math.round(item.positionA.y)
                           + "-" + Math.round(item.positionB.x) + "," + Math.round(item.positionB.y))
        })
        return names.filter(function(n, i) { return names.indexOf(n) === i })
    }

    function runDrop(x) {
        host.frame.leftActive = false
        host.frame.rightActive = false
        const dt = host.world.timeStep
        const start = Qt.vector2d(x, host.frame.hatchDrop.y)
        const ball = host.spawnBall(start, Qt.vector2d(0, -dropSpeed))
        ball.velocity = Qt.vector2d(0, -dropSpeed)
        const total = Math.round(trialSeconds / dt)
        let slow = 0
        let longest = 0
        let spot = null
        for (let i = 0; i < total; ++i) {
            host.world.step()
            const p = ball.position
            if (p.y < drainY)
                break
            if (p.y > playTop && Math.hypot(ball.velocity.x, ball.velocity.y) < restSpeed) {
                slow += dt
                if (slow > longest) {
                    longest = slow
                    spot = Qt.vector2d(p.x, p.y)
                }
            } else {
                slow = 0
            }
        }
        const result = { x: x, longest: longest, spot: spot, touching: longest >= restSeconds ? touching(spot) : [] }
        ball.position = Qt.vector2d(0, 5000)
        ball.velocity = Qt.vector2d(0, 0)
        ball.destroy()
        return result
    }

    function reportText() {
        const lines = []
        lines.push("# HatchCheck: floor " + host.floorIndex + " " + host.floorName + ", table height " + Theme.fieldHeight)
        lines.push("")
        lines.push("Drops: " + trials + " balls from the hatch at y " + Math.round(host.frame.hatchDrop.y)
                   + ", x " + (-columnHalfWidth) + ".." + columnHalfWidth + ", speed " + dropSpeed
                   + " px/s down. Rest: below " + restSpeed + " px/s for " + restSeconds + " s above y " + playTop + ".")
        lines.push("")
        const spots = []
        for (const s of stuck) {
            const key = Math.round(s.spot.x / 4) + ":" + Math.round(s.spot.y / 4)
            if (spots.indexOf(key) < 0)
                spots.push(key)
        }
        if (stuck.length === 0)
            lines.push("- no ball rested in the landing column")
        else
            lines.push("- FAIL " + stuck.length + " of " + trials + " drops rested, in " + spots.length + " distinct spots")
        for (const s of stuck)
            lines.push("- FAIL drop x " + s.x.toFixed(2) + " rested " + s.longest.toFixed(1) + " s at "
                       + s.spot.x.toFixed(1) + "," + s.spot.y.toFixed(1) + " touching " + s.touching.join(" ; "))
        for (const s of strayed)
            lines.push("- WARN drop x " + s.x.toFixed(2) + " rested " + s.longest.toFixed(1) + " s outside the landing column at "
                       + s.spot.x.toFixed(1) + "," + s.spot.y.toFixed(1) + " touching " + s.touching.join(" ; "))
        lines.push("")
        lines.push("Verdict: " + (pass ? "PASS" : "FAIL"))
        return lines.join("\n") + "\n"
    }

    function finish() {
        const path = args.out ? String(args.out) : "tmp/hatch/f" + host.floorIndex + ".md"
        const text = reportText()
        console.log(text)
        Tools.writeFile(Qt.resolvedUrl("../../../" + path), text, function(saved) {
            console.log(saved ? "report written to " + path : "report not written, run with QML_XHR_ALLOW_FILE_WRITE=1")
            Qt.exit(pass ? 0 : 1)
        })
    }

    FloorHost {
        id: host
    }

    Timer {
        id: stepTimer
        interval: 2
        repeat: true
        onTriggered: {
            if (root.cursor >= root.xs.length) {
                stop()
                root.pass = root.stuck.length === 0
                root.finish()
                return
            }
            const result = root.runDrop(root.xs[root.cursor])
            root.cursor += 1
            root.trials += 1
            if (result.longest < root.restSeconds)
                return
            if (Math.abs(result.spot.x) <= root.columnHalfWidth + 2 * root.ballRadius)
                root.stuck.push(result)
            else
                root.strayed.push(result)
        }
    }

    Timer {
        interval: 50
        running: true
        onTriggered: {
            host.select(root.args)
            host.prepareQuest(host.floorIndex, String(root.args.state || "dark"), false)
            host.load()
            for (let i = 0; i < 60; ++i)
                host.world.step()
            const list = []
            for (let x = -root.columnHalfWidth + root.dropOffset; x <= root.columnHalfWidth; x += root.dropStep)
                list.push(x)
            root.xs = list
            stepTimer.start()
        }
    }
}

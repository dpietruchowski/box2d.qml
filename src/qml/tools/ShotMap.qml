import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"
import "floortools.js" as Tools

Window {
    id: root

    readonly property var args: Tools.parseArgs(harnessArgs)
    readonly property string outDir: String(args.out || "tmp/shotmap")
    readonly property var fractions: [0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5, 0.55, 0.6, 0.65, 0.7, 0.75, 0.8, 0.85, 0.9, 0.95]
    readonly property var modes: ["dead", "roll", "fall"]
    readonly property real ballRadius: 12
    readonly property real paddleHalf: 7
    readonly property real trialSeconds: 2.5
    readonly property real holdSeconds: 0.35
    readonly property real drainY: -470
    readonly property real outlaneX: host.frame ? Math.abs(host.frame.inlaneGuide[host.frame.inlaneGuide.length - 1][0]) + 6 : 182
    readonly property int sampleEvery: 2
    readonly property int drawSamples: parseInt(args.draw || "30")

    property var trials: []
    property int index: 0
    property var results: []
    property var currentHits: []
    property var currentContacts: []

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    visible: true
    color: Theme.backdrop
    title: "ShotMap"

    FloorHost {
        id: host
    }

    Connections {
        target: host.floor
        ignoreUnknownSignals: true

        function onQuestHit(questId) {
            if (root.currentHits.indexOf(questId) < 0)
                root.currentHits.push(questId)
        }
    }

    function typeName(item) {
        const match = /^(?:QB2)?([A-Za-z0-9]+?)(?:_QMLTYPE_\d+|_QML_\d+)?\(/.exec(String(item))
        return match ? match[1] : ""
    }

    function bodyName(body) {
        let item = body
        for (let depth = 0; item && depth < 4; ++depth) {
            if (item.questId)
                return String(item.questId)
            const name = typeName(item)
            if (name !== "" && ["Body", "QQuickItem", "Item", "Repeater", "Loader"].indexOf(name) < 0) {
                if (item.pivotPosition !== undefined && item.side !== undefined)
                    return name + (item.side > 0 ? " L" : " R")
                return name
            }
            item = item.parent
        }
        return "wall"
    }

    function noteContact(other) {
        const name = other && other.body ? bodyName(other.body) : "wall"
        if (name === "wall" || name.startsWith("Flipper") || name === "Floor01GroundFloor")
            return
        if (currentContacts[currentContacts.length - 1] !== name)
            currentContacts.push(name)
    }

    function flipperBody(side) {
        let found = null
        const visit = function(item) {
            if (found)
                return
            if (item.pivotPosition !== undefined && item.lowerAngle !== undefined && item.side === side)
                found = item
            const kids = item.children
            if (kids)
                for (let i = 0; i < kids.length; ++i)
                    visit(kids[i])
        }
        visit(host.frame)
        return found
    }

    function paddle(flipper) {
        const dx = flipper.position.x - flipper.pivotPosition.x
        const dy = flipper.position.y - flipper.pivotPosition.y
        const n = Math.hypot(dx, dy)
        const dir = Qt.vector2d(dx / n, dy / n)
        const up = Qt.vector2d(-dir.y * flipper.side, dir.x * flipper.side)
        return { pivot: flipper.pivotPosition, dir: dir, up: up, length: flipper.flipperLength }
    }

    function pointOn(p, f, lift) {
        return Qt.vector2d(p.pivot.x + p.dir.x * p.length * f + p.up.x * lift,
                           p.pivot.y + p.dir.y * p.length * f + p.up.y * lift)
    }

    function along(p, pos) {
        return ((pos.x - p.pivot.x) * p.dir.x + (pos.y - p.pivot.y) * p.dir.y) / p.length
    }

    function above(p, pos) {
        return (pos.x - p.pivot.x) * p.up.x + (pos.y - p.pivot.y) * p.up.y
    }

    function press(side, on) {
        if (side > 0)
            host.frame.leftActive = on
        else
            host.frame.rightActive = on
    }

    function settle() {
        host.frame.leftActive = false
        host.frame.rightActive = false
        for (let i = 0; i < 40; ++i)
            host.world.step()
    }

    function outcomeOf(path, peak) {
        const last = path[path.length - 1]
        if (last.y < drainY)
            return Math.abs(last.x) > outlaneX ? "drain-outlane" : "drain-centre"
        for (const q of path)
            if (q.y < -260 && Math.abs(q.x) > outlaneX && peak > -150)
                return "outlane-bound"
        if (peak < -300)
            return "weak"
        return "in-play"
    }

    function runTrial(t) {
        settle()
        const flipper = flipperBody(t.side)
        const p = paddle(flipper)
        let start
        let velocity
        if (t.mode === "dead") {
            start = pointOn(p, t.f, paddleHalf + ballRadius + 0.5)
            velocity = Qt.vector2d(0, 0)
        } else if (t.mode === "roll") {
            start = pointOn(p, 0.12, paddleHalf + ballRadius + 0.5)
            velocity = Qt.vector2d(p.dir.x * 260, p.dir.y * 260)
        } else {
            const landing = pointOn(p, t.f, paddleHalf + ballRadius + 0.5)
            start = Qt.vector2d(landing.x, landing.y + 70)
            velocity = Qt.vector2d(0, -420)
        }
        currentHits = []
        currentContacts = []
        const ball = host.spawnBall(start, velocity)
        ball.velocity = velocity
        const hook = Qt.createQmlObject("import QtQuick\nConnections {\n ignoreUnknownSignals: true\n function onBeginContact(own, other) { root.noteContact(other) }\n}", root, "ShotHook")
        hook.target = ball
        const dt = host.world.timeStep
        const total = Math.round(trialSeconds / dt)
        const path = []
        let firedAt = -1
        let peak = -1e9
        let firstHitAt = -1
        for (let i = 0; i < total; ++i) {
            const pos = ball.position
            if (firedAt < 0) {
                const ready = t.mode === "dead"
                    || (t.mode === "roll" && along(p, pos) >= t.f)
                    || (t.mode === "fall" && above(p, pos) <= paddleHalf + ballRadius + 3)
                if (ready) {
                    press(t.side, true)
                    firedAt = i
                }
                if (i * dt > 1.2)
                    break
            } else if ((i - firedAt) * dt >= holdSeconds) {
                press(t.side, false)
            }
            host.world.step()
            if (firedAt >= 0) {
                const mouth = host.frame.stairsMouth
                if (Math.abs(ball.position.x - mouth.x) < 30 && ball.position.y > mouth.y + 20 && currentHits.indexOf("stairs-lane") < 0)
                    currentHits.push("stairs-lane")
                peak = Math.max(peak, ball.position.y)
                if (firstHitAt < 0 && currentHits.length > 0)
                    firstHitAt = (i - firedAt) * dt
                if ((i - firedAt) % sampleEvery === 0)
                    path.push({ x: Math.round(ball.position.x * 10) / 10, y: Math.round(ball.position.y * 10) / 10 })
                if (ball.position.y < drainY - 20)
                    break
            }
        }
        press(t.side, false)
        hook.target = null
        hook.destroy()
        const launch = path.length > 3
            ? Math.atan2(path[3].y - path[0].y, path[3].x - path[0].x) * 180 / Math.PI
            : 0
        const result = {
            side: t.side > 0 ? "L" : "R", mode: t.mode, f: t.f, fired: firedAt >= 0,
            launchDeg: Math.round(launch), peak: Math.round(peak),
            hits: currentHits.slice(), firstHitAt: Math.round(firstHitAt * 100) / 100,
            contacts: currentContacts.slice(0, 6),
            outcome: firedAt >= 0 ? outcomeOf(path.length ? path : [{ x: 0, y: 0 }], peak) : "no-flip",
            path: path
        }
        ball.position = Qt.vector2d(0, 5000)
        ball.velocity = Qt.vector2d(0, 0)
        ball.destroy()
        return result
    }

    function summaryText() {
        const lines = []
        lines.push("# ShotMap: floor " + host.floorIndex + " " + host.floorName)
        lines.push("")
        lines.push("Modes: dead = ball at rest on the lowered flipper at f; roll = ball rolling down the paddle from f 0.12 at 260 px/s, flip when it reaches f; fall = ball dropping onto the paddle at f at 420 px/s.")
        lines.push("")
        lines.push("| side | mode | f | launch deg | peak y | goal hits | contacts | outcome |")
        lines.push("|---|---|---|---|---|---|---|---|")
        for (const r of results)
            lines.push("| " + r.side + " | " + r.mode + " | " + r.f + " | " + r.launchDeg + " | " + r.peak + " | "
                       + (r.hits.length ? r.hits.join(" ") + " @" + r.firstHitAt + "s" : "-") + " | "
                       + r.contacts.join(" > ") + " | " + r.outcome + " |")
        lines.push("")
        const goals = {}
        for (const r of results)
            for (const h of r.hits) {
                goals[h] = goals[h] || []
                goals[h].push(r.side + "/" + r.mode + "/" + r.f)
            }
        lines.push("## Goal reach")
        lines.push("")
        for (const id of Object.keys(host.floor.elements).sort())
            lines.push("- " + id + ": " + (goals[id] ? goals[id].length + " of " + results.length + " (" + goals[id].join(", ") + ")" : "never"))
        lines.push("")
        const tally = {}
        for (const r of results)
            tally[r.outcome] = (tally[r.outcome] || 0) + 1
        lines.push("## Outcomes")
        lines.push("")
        for (const k of Object.keys(tally).sort())
            lines.push("- " + k + ": " + tally[k])
        return lines.join("\n") + "\n"
    }

    function finish() {
        overlay.requestPaint()
        const base = "../../../" + outDir + "/f" + host.floorIndex
        Tools.writeFile(Qt.resolvedUrl(base + ".json"), JSON.stringify({ floor: host.floorIndex, results: results }), function(savedJson) {
            Tools.writeFile(Qt.resolvedUrl(base + ".md"), summaryText(), function(savedText) {
                console.log("ShotMap " + results.length + " trials, json " + savedJson + ", report " + savedText)
                grabTimer.start()
            })
        })
    }

    Canvas {
        id: overlay
        anchors.fill: parent
        z: 100

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.lineWidth = 1.5
            for (const r of root.results) {
                if (r.path.length < 2)
                    continue
                const hue = r.hits.length > 0 ? "rgba(60,220,90,0.8)"
                          : r.outcome.startsWith("drain") || r.outcome === "outlane-bound" ? "rgba(230,60,60,0.7)"
                          : r.side === "L" ? "rgba(90,160,255,0.45)" : "rgba(240,190,60,0.45)"
                ctx.strokeStyle = hue
                ctx.beginPath()
                const shown = Math.min(r.path.length, root.drawSamples)
                for (let k = 0; k < shown; ++k) {
                    const q = host.world.mapToItem(overlay, r.path[k].x, r.path[k].y)
                    if (k === 0)
                        ctx.moveTo(q.x, q.y)
                    else
                        ctx.lineTo(q.x, q.y)
                }
                ctx.stroke()
            }
        }
    }

    Timer {
        id: grabTimer
        interval: 300
        onTriggered: {
            root.contentItem.grabToImage(function(result) {
                result.saveToFile(Qt.resolvedUrl("../../../" + root.outDir + "/f" + host.floorIndex + ".png"))
                Qt.exit(0)
            })
        }
    }

    Timer {
        id: next
        interval: 20
        repeat: true
        onTriggered: {
            if (root.index >= root.trials.length) {
                stop()
                root.finish()
                return
            }
            const r = root.runTrial(root.trials[root.index])
            root.results.push(r)
            root.index += 1
        }
    }

    Timer {
        id: startTimer
        interval: 50
        onTriggered: {
            host.select(root.args)
            host.prepareQuest(host.floorIndex, String(root.args.state || "dark"), false)
            host.load()
            const sides = root.args.side === "L" ? [1] : root.args.side === "R" ? [-1] : [1, -1]
            const modes = root.args.mode ? [String(root.args.mode)] : root.modes
            for (const side of sides)
                for (const mode of modes)
                    for (const f of root.fractions)
                        root.trials.push({ side: side, mode: mode, f: f })
            next.start()
        }
    }

    Component.onCompleted: startTimer.start()
}

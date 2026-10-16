import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"
import "floortools.js" as Tools

Window {
    id: root

    readonly property var args: Tools.parseArgs(harnessArgs)
    readonly property string floorState: args.state || "lit"
    readonly property real stepDegrees: parseFloat(args.step || "3")
    readonly property real seconds: parseFloat(args.seconds || "4")
    readonly property var speeds: String(args.speeds || "900/1100/1300").split("/").map(Number)
    readonly property real elementShare: 10
    readonly property real stairsShare: 8
    readonly property real stillSpeed: 8
    readonly property real stillSeconds: 1.5
    readonly property var flippers: [
        { name: "left", side: 1, pivot: Qt.vector2d(-95, -335), length: 78, lower: -0.5, upper: 0.5 },
        { name: "right", side: -1, pivot: Qt.vector2d(95, -335), length: 78, lower: -0.5, upper: 0.5 }
    ]

    property var floors: []
    property var shots: []
    property int shotIndex: 0
    property var current: null
    property var results: []
    property var required: []
    property bool loadPhase: true
    property bool climbed: false
    property bool drained: false

    width: 440
    height: 880
    visible: true
    color: Theme.backdrop
    title: "ShotTest"

    function buildShots() {
        const list = []
        const stepRad = stepDegrees * Math.PI / 180
        for (const flipper of flippers)
            for (let angle = flipper.lower; angle <= flipper.upper + 1e-6; angle += stepRad)
                for (const speed of speeds)
                    list.push({ flipper: flipper, angle: angle, speed: speed })
        return list
    }

    function launchState(shot) {
        const f = shot.flipper
        const c = Math.cos(shot.angle)
        const s = Math.sin(shot.angle)
        const along = Qt.vector2d(f.side * c, f.side * s)
        const normal = Qt.vector2d(-s, c)
        const reach = f.length - 14
        const lift = 12 + 8
        const pos = Qt.vector2d(f.pivot.x + along.x * reach + normal.x * lift,
                                f.pivot.y + along.y * reach + normal.y * lift)
        return { position: pos, velocity: Qt.vector2d(normal.x * shot.speed, normal.y * shot.speed) }
    }

    function anyHolding(item) {
        if (!item)
            return false
        if (item.holding === true)
            return true
        const children = item.children
        if (!children)
            return false
        for (let i = 0; i < children.length; ++i)
            if (anyHolding(children[i]))
                return true
        return false
    }

    function start(data) {
        loadGuard.stop()
        if (!data) {
            console.log("FAIL floors.json did not load, run with QML_XHR_ALLOW_FILE_READ=1")
            Qt.exit(2)
            return
        }
        floors = data
        host.select(args)
        const probe = host.load()
        if (!probe) {
            console.log("FAIL " + host.floorName + " did not load")
            Qt.exit(2)
            return
        }
        required = probe.testSteps !== undefined
            ? Tools.requiredElements({ steps: probe.testSteps, stairs: probe.testStairs || [], done: probe.testDone || [] })
            : Tools.requiredElements(floors[probe.index - 1])
        host.unload()
        shots = buildShots()
        console.log("floor " + host.floorIndex + " " + host.floorName + ": " + shots.length + " shots, state " + floorState)
        pump.start()
    }

    function advance() {
        if (shotIndex >= shots.length) {
            report()
            return
        }
        if (loadPhase) {
            host.unload()
            host.prepareQuest(host.floorIndex, floorState, true)
            loadPhase = false
            pump.start()
            return
        }
        const floor = host.load()
        floor.recordHits = true
        loadPhase = true
        settle.start()
    }

    function fire() {
        const floor = host.floor
        const shot = shots[shotIndex]
        const launch = launchState(shot)
        climbed = false
        drained = false
        const ball = host.spawnBall(launch.position, launch.velocity)
        ball.position = launch.position
        ball.velocity = launch.velocity
        const dt = host.world.timeStep
        const total = Math.round(seconds / dt)
        let still = 0
        let outcome = "time"
        let seen = 0
        for (let i = 0; i < total; ++i) {
            host.world.step()
            if (climbed) { outcome = "stairs"; break }
            if (drained) { outcome = "drain"; break }
            const p = ball.position
            if (Math.abs(p.x) > 240 || p.y > 470 || p.y < -520) { outcome = "escaped"; break }
            if (floor.hitLog.length !== seen) {
                seen = floor.hitLog.length
                if (anyHolding(floor)) { outcome = "held"; break }
            }
            const v = ball.velocity
            still = v.x * v.x + v.y * v.y < stillSpeed * stillSpeed ? still + dt : 0
            if (still >= stillSeconds) {
                outcome = anyHolding(floor) ? "held" : "stuck"
                break
            }
        }
        const hit = {}
        for (const id of floor.hitLog)
            hit[id] = true
        results.push({
            flipper: shot.flipper.name,
            angle: Math.round(shot.angle * 1800 / Math.PI) / 10,
            speed: shot.speed,
            hits: Object.keys(hit),
            outcome: outcome,
            at: Qt.vector2d(Math.round(ball.position.x), Math.round(ball.position.y))
        })
        ball.destroy()
        shotIndex += 1
        pump.start()
    }

    function report() {
        const perFlipper = { left: 0, right: 0 }
        const counts = {}
        const outcomes = { stairs: 0, drain: 0, held: 0, stuck: 0, escaped: 0, time: 0 }
        const problems = []
        const stairsBy = { left: 0, right: 0 }
        for (const r of results) {
            perFlipper[r.flipper] += 1
            outcomes[r.outcome] += 1
            if (r.outcome === "stairs")
                stairsBy[r.flipper] += 1
            if (r.outcome === "stuck" || r.outcome === "escaped")
                problems.push(r)
            for (const id of r.hits) {
                counts[id] = counts[id] || { left: 0, right: 0 }
                counts[id][r.flipper] += 1
            }
        }
        const names = required.slice()
        for (const id of Object.keys(counts).sort())
            if (names.indexOf(id) < 0)
                names.push(id)
        let pass = true
        const lines = []
        lines.push("# ShotTest: floor " + host.floorIndex + " " + host.floorName)
        lines.push("")
        lines.push("State `" + floorState + "`, " + results.length + " shots (angle step " + stepDegrees + "°, speeds "
                   + speeds.join("/") + " px/s, " + seconds + " s each).")
        lines.push("")
        lines.push("| element | required | left % | right % | verdict |")
        lines.push("|---|---|---|---|---|")
        for (const id of names) {
            const c = counts[id] || { left: 0, right: 0 }
            const left = Tools.percent(c.left, perFlipper.left)
            const right = Tools.percent(c.right, perFlipper.right)
            const isRequired = required.indexOf(id) >= 0
            const good = Math.max(left, right) >= elementShare
            if (isRequired && !good)
                pass = false
            lines.push("| " + id + " | " + (isRequired ? "yes" : "no") + " | " + left + " | " + right + " | "
                       + (isRequired ? (good ? "ok" : "FAIL < " + elementShare + "%") : "") + " |")
        }
        const stairsShareNow = Tools.percent(outcomes.stairs, results.length)
        const stairsGood = floorState === "dark" || stairsShareNow >= stairsShare
        if (!stairsGood)
            pass = false
        lines.push("| stairs entry | yes | " + Tools.percent(stairsBy.left, perFlipper.left) + " | "
                   + Tools.percent(stairsBy.right, perFlipper.right) + " | "
                   + (stairsGood ? "ok, " + stairsShareNow + "% overall" : "FAIL " + stairsShareNow + "% < " + stairsShare + "%") + " |")
        lines.push("")
        lines.push("Outcomes: " + Object.keys(outcomes).map(k => k + " " + outcomes[k]).join(", ") + ".")
        if (problems.length > 0) {
            pass = false
            lines.push("")
            lines.push("Stuck or escaped (first 20):")
            lines.push("")
            for (const r of problems.slice(0, 20))
                lines.push("- " + r.outcome + ": " + r.flipper + " " + r.angle + "° " + r.speed + " px/s, ball at "
                           + r.at.x + "," + r.at.y)
        }
        lines.push("")
        lines.push("Verdict: " + (pass ? "PASS" : "FAIL"))
        const text = lines.join("\n") + "\n"
        const path = args.out ? String(args.out) : "tmp/shots-floor" + (host.floorIndex > 0 ? host.floorIndex : host.floorName) + ".md"
        console.log(text)
        Tools.writeFile(Qt.resolvedUrl("../../../" + path), text, function(saved) {
            console.log(saved ? "report written to " + path : "report not written, run with QML_XHR_ALLOW_FILE_WRITE=1")
            Qt.exit(pass ? 0 : 1)
        })
    }

    FloorHost {
        id: host
    }

    Connections {
        target: host.frame
        ignoreUnknownSignals: true

        function onClimbed(ball) { root.climbed = true }
        function onDrained(ball) { root.drained = true }
    }

    Timer {
        id: pump
        interval: 1
        onTriggered: root.advance()
    }

    Timer {
        id: settle
        interval: 30
        onTriggered: root.fire()
    }

    Timer {
        id: loadGuard
        interval: 2000
        running: true
        onTriggered: {
            console.log("FAIL floors.json did not load, run with QML_XHR_ALLOW_FILE_READ=1")
            Qt.exit(2)
        }
    }

    Component.onCompleted: Tools.loadFloors(start)
}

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
    readonly property var speeds: String(args.speeds || "1300/1600/1900").split("/").map(Number)
    readonly property var reachOffsets: args.reaches !== undefined ? String(args.reaches).split("/").map(Number) : [0]
    readonly property bool openStairs: String(args.stairs || "1") !== "0"
    readonly property var grants: args.grant ? String(args.grant).split("+") : []
    readonly property bool moveMovers: String(args.movers || "1") !== "0"
    readonly property int warmSteps: parseInt(args.warm || "0")
    readonly property int traceEvery: parseInt(args.every || "15")
    readonly property real elementShare: 10
    readonly property real stairsShare: 8
    readonly property real idealFraction: 0.5
    readonly property real ballRadius: 12
    readonly property real stairsReach: 13
    readonly property real gravity: -host.world.gravity.y * host.world.pixelsPerMeter
    property var targetGroups: ({})
    property var stairsPoints: null
    readonly property real stillSpeed: 8
    readonly property real stillSeconds: 1.5
    property var flippers: []
    property bool hasStairs: true
    property var floors: []
    property var shots: []
    property int shotIndex: 0
    property var current: null
    property var results: []
    property var required: []
    property bool loadPhase: true
    property bool climbed: false
    property bool drained: false

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    visible: true
    color: Theme.backdrop
    title: "ShotTest"

    function buildShots() {
        const list = []
        const stepRad = stepDegrees * Math.PI / 180
        for (const flipper of flippers)
            for (let angle = flipper.lower; angle <= flipper.upper + 1e-6; angle += stepRad)
                for (const offset of reachOffsets)
                    for (const speed of speeds)
                        list.push({ flipper: flipper, angle: angle, offset: offset, speed: speed })
        return list
    }

    function launchState(shot) {
        const f = shot.flipper
        const c = Math.cos(shot.angle)
        const s = Math.sin(shot.angle)
        const along = Qt.vector2d(f.side * c, f.side * s)
        const normal = Qt.vector2d(-s, c)
        const reach = f.length - 14 + shot.offset
        const lift = 12 + 8
        const pos = Qt.vector2d(f.pivot.x + along.x * reach + normal.x * lift,
                                f.pivot.y + along.y * reach + normal.y * lift)
        return { position: pos, velocity: Qt.vector2d(normal.x * shot.speed, normal.y * shot.speed) }
    }

    function collectTargets(root) {
        const groups = {}
        const visit = function(item) {
            const id = item.questId
            if (typeof id === "string" && id !== "") {
                let at = null
                let extent = 6
                if (item.entry !== undefined && item.entry.x !== undefined) {
                    at = { x: item.entry.x, y: item.entry.y }
                    extent = item.sensorRadius || 16
                } else if (item.position !== undefined && item.position.x !== undefined) {
                    at = { x: item.position.x, y: item.position.y }
                    extent = Math.max(item.targetWidth ? item.targetWidth / 2 : 0, item.radius || 0, 6)
                } else if (item.width > 0) {
                    const mapped = item.mapToItem(host.world, item.width / 2, item.height / 2)
                    at = { x: mapped.x, y: mapped.y }
                    extent = Math.max(item.width, item.height) / 2
                }
                if (at) {
                    for (const name of required)
                        if (id === name || id.startsWith(name + ".")) {
                            groups[name] = groups[name] || []
                            groups[name].push({ x: at.x, y: at.y, reach: ballRadius + extent })
                        }
                }
            }
            const kids = item.children
            if (kids)
                for (let i = 0; i < kids.length; ++i)
                    visit(kids[i])
        }
        visit(root)
        return groups
    }

    function stairsTarget(frame) {
        if (!frame || !hasStairs)
            return null
        const q = frame.leftEntry ? frame.lift(152.6, 470.9) : frame.lift(frame.stairsSide * 186.95, 476.95)
        return [{ x: q.x, y: q.y, reach: stairsReach }]
    }

    function passesNear(shot, targets) {
        const launch = launchState(shot)
        const dt = 0.004
        for (let t = 0; t < 3; t += dt) {
            const x = launch.position.x + launch.velocity.x * t
            const y = launch.position.y + launch.velocity.y * t - 0.5 * gravity * t * t
            for (const target of targets)
                if (Math.hypot(x - target.x, y - target.y) <= target.reach)
                    return true
        }
        return false
    }

    function idealShares(targets) {
        const total = zeroCounts()
        const hits = zeroCounts()
        for (const shot of shots) {
            total[shot.flipper.name] += 1
            if (passesNear(shot, targets))
                hits[shot.flipper.name] += 1
        }
        const row = {}
        let all = 0
        let sum = 0
        for (const name of Object.keys(total)) {
            row[name] = Tools.percent(hits[name], total[name])
            all += hits[name]
            sum += total[name]
        }
        return { perFlipper: row, overall: Tools.percent(all, sum) }
    }

    function zeroCounts() {
        const map = {}
        for (const f of flippers)
            map[f.name] = 0
        return map
    }

    function neededShare(ideal, base) {
        return ideal > 0 ? Math.min(base, ideal * idealFraction) : base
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

    function collectMovers(item, list) {
        if (typeof item.advance === "function" && item.heading !== undefined && item.travelled !== undefined)
            list.push(item)
        const kids = item.children
        if (kids)
            for (let i = 0; i < kids.length; ++i)
                collectMovers(kids[i], list)
        return list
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
        const custom = probe.testSteps !== undefined
        const floorData = custom ? { steps: probe.testSteps, stairs: probe.testStairs || [], done: probe.testDone || [] }
                                 : floors[probe.index - 1]
        required = Tools.requiredElements(floorData)
        hasStairs = floorData.stairs.length > 0 && openStairs
        flippers = host.frame.flippers.concat(probe.extraFlippers || [], probe.launchFlippers || [])
        targetGroups = collectTargets(probe)
        stairsPoints = stairsTarget(host.frame)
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
            host.prepareQuest(host.floorIndex, floorState, openStairs)
            for (const grant of grants)
                Quest.devGrant(grant)
            loadPhase = false
            pump.start()
            return
        }
        const floor = host.load()
        floor.recordHits = true
        if (floor.testArm !== undefined)
            floor.testArm()
        loadPhase = true
        settle.start()
    }

    function fire() {
        const floor = host.floor
        const shot = shots[shotIndex]
        const launch = launchState(shot)
        climbed = false
        drained = false
        for (let i = 0; i < warmSteps; ++i)
            host.world.step()
        const ball = host.spawnBall(launch.position, launch.velocity)
        ball.position = launch.position
        ball.velocity = launch.velocity
        const dt = host.world.timeStep
        const total = Math.round(seconds / dt)
        let still = 0
        let outcome = "time"
        let seen = 0
        const movers = moveMovers ? collectMovers(floor, []) : []
        if (movers.length > 0)
            host.world.running = true
        const trace = args.trace !== undefined && parseInt(args.trace) === shotIndex
        for (let i = 0; i < total; ++i) {
            for (const mover of movers)
                mover.advance(dt)
            host.world.step()
            if (trace && i % traceEvery === 0)
                console.log("trace " + i + " pos " + Math.round(ball.position.x) + "," + Math.round(ball.position.y)
                            + " vel " + Math.round(ball.velocity.x) + "," + Math.round(ball.velocity.y)
                            + movers.map(m => " mover " + Math.round(m.position.x) + "," + Math.round(m.position.y)).join(""))
            if (climbed) { outcome = "stairs"; break }
            if (drained) { outcome = "drain"; break }
            const p = ball.position
            if (Math.abs(p.x) > Theme.fieldRight + 22 || p.y > Theme.fieldTop + 12 || p.y < Theme.fieldBottom - 10) { outcome = "escaped"; break }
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
        host.world.running = false
        const hit = {}
        for (const id of floor.hitLog) {
            hit[id] = true
            for (const name of required)
                if (id.startsWith(name + "."))
                    hit[name] = true
        }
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
        const flipperNames = flippers.map(f => f.name)
        const zero = function() {
            const map = {}
            for (const name of flipperNames)
                map[name] = 0
            return map
        }
        const perFlipper = zero()
        const counts = {}
        const outcomes = { stairs: 0, drain: 0, held: 0, stuck: 0, escaped: 0, time: 0 }
        const problems = []
        const stairsBy = zero()
        for (const r of results) {
            perFlipper[r.flipper] += 1
            outcomes[r.outcome] += 1
            if (r.outcome === "stairs")
                stairsBy[r.flipper] += 1
            if (r.outcome === "stuck" || r.outcome === "escaped")
                problems.push(r)
            for (const id of r.hits) {
                counts[id] = counts[id] || zero()
                counts[id][r.flipper] += 1
            }
        }
        if (args.list)
            for (let i = 0; i < results.length; ++i) {
                const r = results[i]
                if (r.hits.indexOf(String(args.list)) >= 0 || (String(args.list) === "stairs" && r.outcome === "stairs"))
                    console.log("hit " + args.list + ": #" + i + " " + r.flipper + " " + r.angle + "° " + r.speed + " px/s " + r.outcome)
            }
        const shares = function(map) {
            return flipperNames.map(name => Tools.percent(map[name], perFlipper[name]))
        }
        const names = required.slice()
        for (const id of Object.keys(counts).sort())
            if (names.indexOf(id) < 0)
                names.push(id)
        let pass = true
        const lines = []
        lines.push("# ShotTest: floor " + host.floorIndex + " " + host.floorName)
        lines.push("")
        lines.push("State `" + floorState + "`" + (grants.length > 0 ? " + " + grants.join(", ") : "")
                   + (openStairs ? "" : ", stairs closed") + (warmSteps > 0 ? ", " + warmSteps + " warm steps" : "")
                   + ", " + results.length + " shots (angle step " + stepDegrees + "°, speeds "
                   + speeds.join("/") + " px/s, " + seconds + " s each"
                   + (args.reaches !== undefined ? ", reach offsets " + reachOffsets.join("/") + " px from flipper length - 14" : "") + ").")
        lines.push("")
        lines.push("| element | required | " + flipperNames.map(name => name + " %").join(" | ")
                   + " | ideal % | needed % | verdict |")
        lines.push("|---|---|" + flipperNames.map(() => "---|").join("") + "---|---|---|")
        for (const id of names) {
            const row = shares(counts[id] || zero())
            const isRequired = required.indexOf(id) >= 0
            let ideal = null
            let needed = elementShare
            if (isRequired && targetGroups[id]) {
                ideal = idealShares(targetGroups[id])
                needed = flipperNames.map(name => neededShare(ideal.perFlipper[name], elementShare))
            }
            const good = Array.isArray(needed)
                ? row.some((value, i) => value >= needed[i] && value > 0)
                : Math.max.apply(null, row) >= needed
            if (isRequired && !good)
                pass = false
            lines.push("| " + id + " | " + (isRequired ? "yes" : "no") + " | " + row.join(" | ") + " | "
                       + (ideal ? flipperNames.map(name => ideal.perFlipper[name]).join("/") : "") + " | "
                       + (isRequired ? (Array.isArray(needed) ? needed.join("/") : elementShare) : "") + " | "
                       + (isRequired ? (good ? "ok" : "FAIL") : "") + " |")
        }
        if (hasStairs) {
            const stairsShareNow = Tools.percent(outcomes.stairs, results.length)
            const stairsIdeal = stairsPoints ? idealShares(stairsPoints).overall : 0
            const stairsNeeded = stairsPoints ? neededShare(stairsIdeal, stairsShare) : stairsShare
            const stairsGood = floorState === "dark" || stairsShareNow >= stairsNeeded
            if (!stairsGood)
                pass = false
            lines.push("| stairs entry | yes | " + shares(stairsBy).join(" | ") + " | " + stairsIdeal + " | " + stairsNeeded + " | "
                       + (stairsGood ? "ok, " + stairsShareNow + "% overall" : "FAIL " + stairsShareNow + "% overall") + " |")
        }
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

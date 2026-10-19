import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"
import "floortools.js" as Tools

Window {
    id: root

    readonly property var args: Tools.parseArgs(harnessArgs)
    readonly property int settleMs: parseInt(args.settle || "600")
    property var floors: []
    property var queue: []
    property var job: null
    property int failures: 0
    property int totalHits: 0

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    visible: true
    color: Theme.backdrop
    title: "QuestWalk"

    function fail(text) {
        console.log("FAIL " + text)
        failures += 1
    }

    function ok(text) {
        console.log("ok   " + text)
    }

    function finish() {
        tick.stop()
        console.log(failures === 0 ? "ALL OK, " + totalHits + " hits" : failures + " FAILURES")
        Qt.exit(failures === 0 ? 0 : 1)
    }

    function allMet(conditions) {
        return conditions.every(condition => Quest.satisfied(condition))
    }

    function progress(step) {
        return job.targets[step.produces] > 0 ? Quest.count(step.produces) : (Quest.has(step.produces) ? 1 : 0)
    }

    function complete(step) {
        const target = job.targets[step.produces] || 0
        return target > 0 ? Quest.count(step.produces) >= target : Quest.has(step.produces)
    }

    function start(data) {
        loadGuard.stop()
        if (!data) {
            fail("floors.json is not readable")
            finish()
            return
        }
        floors = data
        if (args.file) {
            queue = [{ file: String(args.file) }]
        } else {
            const first = Math.max(1, parseInt(args.from || args.floor || "1"))
            const last = Math.min(floors.length, parseInt(args.to || args.floor || String(floors.length)))
            const list = []
            for (let index = first; index <= last; ++index)
                list.push({ floor: index })
            queue = list
        }
        const first = queue[0].floor || 1
        Quest.resetNight()
        for (let below = 1; below < first; ++below)
            Quest.devGrant("done." + below)
        if (first > 1)
            Quest.devGrant("items")
        nextFloor()
    }

    function nextFloor() {
        if (queue.length === 0) {
            finish()
            return
        }
        const entry = queue[0]
        queue = queue.slice(1)
        host.select(entry.file ? { file: entry.file } : { floor: String(entry.floor) })
        const floor = host.load()
        if (!floor) {
            fail(host.floorName + " did not load")
            nextFloor()
            return
        }
        const index = floor.index
        const data = floors[index - 1]
        const custom = floor.testSteps !== undefined
        const steps = custom ? floor.testSteps : data.steps
        const stairs = custom ? (floor.testStairs || []) : data.stairs
        const done = custom ? (floor.testDone || []) : data.done
        const lists = Tools.floorConditionLists(floors)
        lists.push(stairs, done)
        for (const step of steps)
            lists.push(step.requires)
        Quest.markVisited(index)
        job = {
            index: index,
            name: host.floorName,
            floor: floor,
            steps: steps,
            stairs: stairs,
            done: done,
            custom: custom,
            targets: Tools.counterTargets(lists),
            skipped: ({}),
            stalls: ({}),
            hits: 0,
            pending: null,
            guard: 0,
            finale: false,
            rescued: false
        }
        if (floor.finaleRequested !== undefined)
            floor.finaleRequested.connect(function() { if (root.job) root.job.finale = true })
        if (floor.rescued !== undefined)
            floor.rescued.connect(function() { if (root.job) root.job.rescued = true })
        tick.start()
    }

    function advance() {
        const j = job
        if (j.pending) {
            if (progress(j.pending.step) > j.pending.before) {
                j.stalls[j.pending.step.id] = 0
                j.pending = null
            } else if (Date.now() - j.pending.at < settleMs) {
                return
            } else {
                const id = j.pending.step.id
                j.stalls[id] = (j.stalls[id] || 0) + 1
                if (j.stalls[id] >= 3) {
                    fail(j.name + ": hitting " + j.pending.step.element + " does not advance " + j.pending.step.produces)
                    j.skipped[id] = true
                }
                j.pending = null
            }
        }
        j.guard += 1
        const step = j.guard > 600 ? null
            : j.steps.find(s => !j.skipped[s.id] && !complete(s) && allMet(s.requires || []))
        if (!step) {
            closeFloor()
            return
        }
        const before = progress(step)
        if (!j.floor.simulate(step.element)) {
            fail(j.name + ": element " + step.element + " for step " + step.id + " is missing")
            j.skipped[step.id] = true
            return
        }
        j.hits += 1
        totalHits += 1
        j.pending = { step: step, before: before, at: Date.now() }
    }

    function closeFloor() {
        tick.stop()
        const j = job
        for (const step of j.steps)
            if (!complete(step) && !j.skipped[step.id])
                fail(j.name + ": step " + step.id + " never became reachable (" + (step.requires || []).join(" ") + ")")
        if (j.stairs.length > 0) {
            if (allMet(j.stairs) && (j.custom || Quest.stairsOpen(j.index)))
                ok(j.name + ": stairs open")
            else
                fail(j.name + ": stairs stay closed")
        }
        if (allMet(j.done) && (j.custom || Quest.floorDone(j.index)))
            ok(j.name + ": floor done after " + j.hits + " hits")
        else
            fail(j.name + ": floor not done")
        if (!j.custom && j.index === floors.length) {
            if (j.finale)
                ok(j.name + ": finale requested")
            else
                fail(j.name + ": finale never requested (finaleRequested signal)")
            if (j.rescued)
                ok(j.name + ": ship rescued")
            else
                fail(j.name + ": ship never rescued (rescued signal)")
        }
        job = null
        nextFloor()
    }

    FloorHost {
        id: host
    }

    Timer {
        id: tick
        interval: 40
        repeat: true
        onTriggered: root.advance()
    }

    Timer {
        id: loadGuard
        interval: 2000
        running: true
        onTriggered: {
            root.fail("floors.json did not load, run with QML_XHR_ALLOW_FILE_READ=1")
            root.finish()
        }
    }

    Component.onCompleted: Tools.loadFloors(start)
}

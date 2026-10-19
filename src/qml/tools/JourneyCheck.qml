import QtQuick
import QtQuick.Window
import Pinball 1.0
import Box2D 1.0
import "../game"
import "floortools.js" as Tools

Window {
    id: root

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    visible: true
    color: Theme.backdrop
    title: "JourneyCheck"

    readonly property var flow: game.flowItem
    readonly property var stage: game.stageItem
    readonly property int tickMs: 50
    readonly property int hitSettleMs: 250
    readonly property int hitAttempts: 4
    readonly property int launchTimeoutMs: 20000
    readonly property int climbTimeoutMs: 8000
    readonly property int floorTimeoutMs: 90000
    readonly property int finaleTimeoutMs: 15000
    readonly property int finaleStartMs: 3000
    readonly property int climbTries: 3
    readonly property real keepBelow: -330
    readonly property real stairsLaneX: 225
    readonly property real stairsLaneY: 25
    readonly property real stairsLaneSpeed: 1300

    property var floors: []
    property var targets: ({})
    property string mode: "load"
    property int expectedFloor: 1
    property real modeSince: 0
    property real startedAt: 0
    property int launchTicks: 0
    property int climbTry: 0
    property var record: null
    property var pending: null
    property bool finished: false
    property int hitsTotal: 0
    property int grantsTotal: 0

    function now() {
        return Date.now()
    }

    function seconds(since) {
        return ((now() - since) / 1000).toFixed(1)
    }

    function items() {
        return flow.collectedItems.join(",")
    }

    function say(text) {
        console.log("JOURNEY " + text)
    }

    function finish(error) {
        if (finished)
            return
        finished = true
        tick.stop()
        if (error) {
            console.log("FAIL " + error)
            Qt.exit(1)
        } else {
            console.log("JOURNEY total " + seconds(startedAt) + " s, " + hitsTotal + " hits, " + grantsTotal + " grants")
            console.log("ALL OK")
            Qt.exit(0)
        }
    }

    function enter(next) {
        mode = next
        modeSince = now()
    }

    function skipNarrator() {
        let guard = 0
        while ((Narrator.active !== null || Narrator.queue.length > 0) && guard < 50) {
            Narrator.skip()
            guard += 1
        }
    }

    function progressOf(name) {
        return targets[name] > 0 ? Quest.count(name) : (Quest.has(name) ? 1 : 0)
    }

    function startRecord(index) {
        expectedFloor = index
        record = { floor: index, hits: 0, grants: 0, steps: [], since: now(), granted: [], retries: 0 }
        say("enter " + index)
    }

    function closeRecord() {
        const r = record
        say("floor " + r.floor + ": " + r.steps.length + " steps, " + r.hits + " hits, " + r.grants + " grants"
            + (r.granted.length > 0 ? " [" + r.granted.join(" ") + "]" : "")
            + ", " + seconds(r.since) + " s, items " + items() + ", retries " + r.retries)
    }

    function staticChecks() {
        const produced = {}
        for (const floor of floors)
            for (const step of floor.steps)
                produced[step.produces] = floor.index
        const problems = []
        const needs = (list, where, level) => {
            for (const condition of list || []) {
                const name = Tools.conditionName(condition)
                if (!name.startsWith("item."))
                    continue
                if (produced[name] === undefined)
                    problems.push(where + " needs " + name + " which no floor gives")
                else if (level !== undefined && produced[name] > level)
                    problems.push(where + " needs " + name + " from floor " + produced[name])
            }
        }
        for (const floor of floors) {
            needs(floor.stairs, "floor " + floor.index + " stairs", floor.index)
            needs(floor.done, "floor " + floor.index + " done", floor.index)
            for (const step of floor.steps) {
                if (!Quest.step(step.id).id)
                    problems.push("step " + step.id + " does not resolve")
                needs(step.requires, "step " + step.id, floor.index)
            }
        }
        return problems
    }

    function missingNeeds(step) {
        const data = floors[expectedFloor - 1].steps.find(s => s.id === step.id)
        return (data ? data.requires : []).filter(condition => !Quest.satisfied(condition))
    }

    function keepBall() {
        const ball = flow.mainBall
        if (!ball)
            return false
        if (stage.localY(ball) < keepBelow || ball.held)
            stage.balls.place(ball, stage.worldPoint(0, 100), Qt.vector2d(0, 0))
        return true
    }

    function grant(step) {
        const target = targets[step.produces] || 0
        Quest.devGrant(target > 0 ? step.produces + ">=" + target : step.produces)
        record.grants += 1
        grantsTotal += 1
        record.granted.push(step.id)
    }

    function begin(data) {
        if (!data) {
            finish("floors.json is not readable, run with QML_XHR_ALLOW_FILE_READ=1")
            return
        }
        floors = data
        targets = Tools.counterTargets(Tools.floorConditionLists(data))
        const problems = staticChecks()
        if (problems.length > 0) {
            finish("story data: " + problems[0])
            return
        }
        startedAt = now()
        enter("boot")
        tick.start()
    }

    function bootTick() {
        if (flow.phase !== "attract" || !stage.frame)
            return
        Quest.resetNight()
        flow.start()
        if (flow.phase === "attract")
            return
        launchTicks = 0
        enter("launch")
    }

    function launchTick() {
        launchTicks += 1
        if (launchTicks % 40 === 10 && flow.ballInLane)
            stage.plunger.pull()
        if (launchTicks % 40 === 30 && flow.ballInLane)
            stage.plunger.release()
        if (now() - modeSince > launchTimeoutMs) {
            finish("floor 1: the plunger launch never left the lane (phase " + flow.phase + ")")
            return
        }
        if (flow.phase !== "play" || flow.ballInLane)
            return
        startRecord(1)
        enter("steps")
    }

    function stepsTick() {
        if (flow.floor !== expectedFloor) {
            finish("floor " + expectedFloor + ": the ball ended up on floor " + flow.floor + " (phase " + flow.phase + ")")
            return
        }
        if (now() - record.since > floorTimeoutMs) {
            finish("floor " + expectedFloor + ": no progress, next step " + (Quest.nextStep(expectedFloor).id || "none"))
            return
        }
        if (flow.phase === "epilog" || (expectedFloor === 10 && Quest.finaleDone)) {
            closeRecord()
            enter("epilog")
            return
        }
        if (flow.phase !== "play" && flow.phase !== "finale") {
            finish("floor " + expectedFloor + ": unexpected phase " + flow.phase)
            return
        }
        if (!keepBall()) {
            finish("floor " + expectedFloor + ": no ball in play (phase " + flow.phase + ")")
            return
        }
        if (!stage.floorItem || stage.balls.carried)
            return
        if (expectedFloor === 10 && Quest.has("light.10")) {
            if (flow.phase === "play") {
                record.idle = (record.idle || 0) + 1
                if (record.idle * tickMs > finaleStartMs) {
                    finish("floor 10: the lamp is lit but the finale never started")
                    return
                }
            } else if (stage.balls.regular.length < 1 + flow.finaleBalls) {
                return
            }
        }
        advance()
    }

    function advance() {
        if (pending) {
            if (progressOf(pending.step.produces) > pending.before) {
                remember(pending.step)
                pending = null
            } else if (now() - pending.at < hitSettleMs) {
                return
            } else if (pending.attempts >= hitAttempts + (targets[pending.step.produces] || 0)) {
                say("floor " + expectedFloor + ": element " + pending.step.element + " did not advance " + pending.step.produces
                    + " after " + pending.attempts + " hits, granting it")
                grant(pending.step)
                remember(pending.step)
                pending = null
                return
            } else {
                pending.attempts += 1
                stage.floorItem.simulate(pending.step.element)
                record.hits += 1
                hitsTotal += 1
                pending.at = now()
                return
            }
        }
        const next = Quest.nextStep(expectedFloor)
        if (!next.id) {
            leave()
            return
        }
        const info = Quest.step(next.id)
        if (!info.ready) {
            finish("floor " + expectedFloor + ": step " + next.id + " is blocked, missing " + missingNeeds(next).join(" "))
            return
        }
        const before = progressOf(next.produces)
        if (!stage.floorItem.simulate(next.element)) {
            say("floor " + expectedFloor + ": element " + next.element + " is not registered, granting " + next.produces)
            grant(next)
            remember(next)
            return
        }
        record.hits += 1
        hitsTotal += 1
        pending = { step: next, before: before, at: now(), attempts: 1 }
    }

    function remember(step) {
        if (record.steps.indexOf(step.id) < 0)
            record.steps.push(step.id)
    }

    function leave() {
        if (expectedFloor === 10) {
            finish("floor 10: every step is done but the rescue never started the epilog (phase " + flow.phase + ")")
            return
        }
        if (!Quest.stairsOpen(expectedFloor)) {
            finish("floor " + expectedFloor + ": every step is done but the stairs are closed")
            return
        }
        if (flow.phase !== "play")
            return
        closeRecord()
        climbTry = 0
        placeInLane()
        enter("climb")
    }

    function placeInLane() {
        const mirror = stage.frame.mirror
        stage.balls.place(flow.mainBall, stage.worldPoint(-stairsLaneX * mirror, stairsLaneY),
                          Qt.vector2d(0, stairsLaneSpeed))
        modeSince = now()
    }

    function climbTick() {
        skipNarrator()
        const target = expectedFloor + 1
        const ball = flow.mainBall
        const arrived = flow.floor === target && ball && !stage.balls.carried && stage.cameraY === stage.offsetOf(target)
                        && stage.localY(ball) > Theme.fieldBottom
        if (arrived) {
            if (!stage.floorItem || stage.floorItem.frame.floorIndex !== target)
                return
            pending = null
            startRecord(target)
            enter("steps")
            return
        }
        if (now() - modeSince < climbTimeoutMs)
            return
        climbTry += 1
        record.retries += 1
        if (climbTry >= climbTries || flow.floor !== expectedFloor || !ball) {
            finish("floor " + expectedFloor + ": the ball does not climb through the stairs lane (floor " + flow.floor
                   + ", phase " + flow.phase + ", carried " + (stage.balls.carried !== null) + ")")
            return
        }
        placeInLane()
    }

    function epilogTick() {
        skipNarrator()
        if (now() - modeSince > finaleTimeoutMs) {
            finish("epilog never ended, phase " + flow.phase)
            return
        }
        if (flow.phase !== "play" || !flow.nightMode)
            return
        if (!Quest.finaleDone) {
            finish("epilog ended without finaleDone")
            return
        }
        say("epilog done, score " + flow.score)
        enter("shift")
    }

    function shiftTick() {
        skipNarrator()
        if (flow.phase === "attract") {
            if (flow.ballsLeft !== 0) {
                finish("shift ended with " + flow.ballsLeft + " balls left")
                return
            }
            if (Quest.highScore !== flow.score || !flow.newRecord) {
                finish("high score " + Quest.highScore + " was not stored for score " + flow.score + " (record " + flow.newRecord + ")")
                return
            }
            say("shift over, high score " + Quest.highScore)
            finish("")
            return
        }
        if (now() - modeSince > finaleTimeoutMs) {
            finish("shift never ended, phase " + flow.phase + " balls " + flow.ballsLeft)
            return
        }
        if (flow.phase === "launch" && flow.floor === 1 && flow.ballsLeft > 0 && flow.mainBall) {
            flow.phase = "play"
        }
        if (flow.floor !== 1) {
            flow.devJump(1)
            flow.phase = "play"
            return
        }
        if (flow.mainBall && flow.phase === "play") {
            flow.ballSaveUntil = 0
            flow.drain(flow.mainBall)
        }
    }

    function onTick() {
        if (finished)
            return
        if (mode === "boot")
            bootTick()
        else if (mode === "launch")
            launchTick()
        else if (mode === "steps") {
            skipNarrator()
            stepsTick()
        } else if (mode === "climb")
            climbTick()
        else if (mode === "epilog")
            epilogTick()
        else if (mode === "shift")
            shiftTick()
    }

    LighthouseGame {
        id: game
        anchors.fill: parent
    }

    Connections {
        target: root.flow

        function onPhaseChanged() {
            root.say("phase " + root.flow.phase + " on floor " + root.flow.floor)
        }
    }

    Timer {
        id: tick
        interval: root.tickMs
        repeat: true
        onTriggered: root.onTick()
    }

    Timer {
        interval: 2000
        running: true
        onTriggered: {
            if (root.floors.length === 0)
                root.finish("floors.json did not load, run with QML_XHR_ALLOW_FILE_READ=1")
        }
    }

    Component.onCompleted: Tools.loadFloors(begin)
}

import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"
import "../kit"

Window {
    id: root

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    visible: true
    color: Theme.backdrop

    property int failures: 0
    property int step: 0
    property real maxCameraStep: 0
    property real lastCameraY: 0
    property real lastCameraTime: 0
    readonly property int cameraWindowMs: 150
    property int maxFloor: 0
    property int fallFrom: 0
    property int scoreBeforeMultiball: 0
    property int scoreBeforeBonus: 0
    property int waited: 0
    readonly property int pollMs: 250
    readonly property real rockAngle: Math.atan2(164.8 - 88.2, -32 + 70)
    readonly property var flow: game.flowItem
    readonly property var stage: game.stageItem

    function expect(condition, label) {
        console.log((condition ? "ok   " : "FAIL ") + label)
        if (!condition)
            failures += 1
    }

    function skipNarrator() {
        while (Narrator.active !== null || Narrator.queue.length > 0)
            Narrator.skip()
    }

    function findBeam(item) {
        if (item.sweepTo !== undefined && item.covers !== undefined)
            return item
        const kids = item.children
        for (let i = 0; i < kids.length; ++i) {
            const found = findBeam(kids[i])
            if (found)
                return found
        }
        return null
    }

    function litKickbacks(item) {
        let count = item.charged === true && item.centreBall !== undefined ? 1 : 0
        const kids = item.children
        for (let i = 0; i < kids.length; ++i)
            count += litKickbacks(kids[i])
        return count
    }

    function shootRock(angle) {
        const beam = findBeam(stage.floorItem)
        beam.rotating = false
        beam.angle = angle
        const from = stage.worldPoint(-32, 138.8)
        const to = stage.worldPoint(-32, 164.8)
        stage.balls.place(flow.mainBall, from, Qt.vector2d((to.x - from.x) * 8, (to.y - from.y) * 8))
    }

    function shot(name) {
        game.grabToImage(function(result) { result.saveToFile("tmp/" + name + ".png") })
    }

    LighthouseGame {
        id: game
        anchors.fill: parent
    }

    QtObject {
        id: fakeFloor
        signal questHit(string questId)
    }

    Mission {
        id: allMission
        floor: fakeFloor
        memberIds: ["a", "b", "c"]
        mode: "all"
    }

    Mission {
        id: countMission
        floor: fakeFloor
        memberIds: ["x"]
        mode: "count"
        hitsNeeded: 2
    }

    readonly property var steps: [
        { wait: 50, run: function() {
            fakeFloor.questHit("a")
            fakeFloor.questHit("a")
            expect(allMission.progress === 1 && !allMission.done, "all mission counts each member once")
            fakeFloor.questHit("z")
            expect(allMission.progress === 1, "all mission ignores foreign ids")
            fakeFloor.questHit("b")
            fakeFloor.questHit("c")
            expect(allMission.done && allMission.flashing, "all mission completes and flashes")
            allMission.reset()
            expect(allMission.progress === 0 && !allMission.done, "all mission resets")
            fakeFloor.questHit("x")
            expect(countMission.progress === 1 && !countMission.done, "count mission counts hits")
            fakeFloor.questHit("x")
            expect(countMission.done, "count mission completes after hitsNeeded hits")
            countMission.reset()
            expect(countMission.progress === 0, "count mission resets")
        } },
        { wait: 400, run: function() {
            Quest.resetNight()
            stage.reload()
            expect(flow.phase === "attract", "starts in attract")
        } },
        { wait: 400, run: function() {
            flow.startShift()
            expect(flow.ballsLeft === 3, "three balls")
            expect(flow.phase === "launch" && Narrator.beatActive, "first floor intro runs while the game waits for the launch")
        } },
        { wait: 300, run: function() {
            expect(flow.phase === "launch" && Narrator.beatActive, "intro does not pause the game")
            expect(!stage.hold, "physics keeps running during the intro")
            expect(stage.balls.count === 1, "one ball")
            expect(stage.plunger !== null, "plunger on floor 1")
            expect(flow.ballInLane, "ball in lane")
            stage.plunger.pull()
        } },
        { wait: 700, run: function() {
            console.log("pull fraction " + stage.plunger.pullFraction)
            stage.plunger.release()
            flow.ballSaveUntil = Date.now() + 20000
        } },
        { wait: 1200, run: function() {
            expect(flow.phase === "play", "play after launch")
            console.log("ball at " + flow.mainBall.position.x + "," + flow.mainBall.position.y)
            expect(flow.mainBall.position.x < 170, "ball left the lane")
            expect(Narrator.beatActive, "story text is still on the display while the ball moves")
            expect(litKickbacks(stage.floorItem) === 0, "kickbacks start unlit")
        } },
        { wait: 100, run: function() {
            game.inputItem.tap(0)
            expect(game.inputItem.leftActive && !game.inputItem.rightActive, "tap raises the left flipper during the story text")
            expect(Narrator.beatActive, "the tap did not skip the story text")
        } },
        { wait: 400, run: function() {
            expect(!game.inputItem.leftActive, "tap impulse ends")
            expect(!stage.floorItem.lit && !stage.floorItem.stairsOpen, "dark floor with closed stairs")
            shot("t14_dark")
        } },
        { wait: 300, run: function() {
            flow.jackpot()
            expect(litKickbacks(stage.floorItem) === 2, "a jackpot lights both kickbacks: " + litKickbacks(stage.floorItem))
            Quest.lightFloor(1)
        } },
        { wait: 2200, run: function() {
            shot("t14_lit")
        } },
        { wait: 400, run: function() {
            flow.ballSaveUntil = 0
            Quest.devGrant("stairs.1")
            expect(Quest.stairsOpen(1), "stairs open on 1")
            flow.devJump(1)
            flow.phase = "play"
            root.maxCameraStep = 0
            stage.balls.place(flow.mainBall, Qt.vector2d(-225, 25), Qt.vector2d(0, 900))
        } },
        { wait: 1300, timeout: 2500, until: function() { return stage.cameraY === stage.offsetOf(2) }, run: function() {
            skipNarrator()
            expect(flow.floor === 2, "ball climbed through the stairs lane to floor 2: " + flow.floor)
            expect(stage.balls.count === 1 && !stage.balls.carried, "one free ball on floor 2")
            expect(stage.localY(flow.mainBall) > Theme.fieldBottom, "ball is inside floor 2")
            expect(stage.cameraY === stage.offsetOf(2), "camera settled on floor 2")
            expect(root.maxCameraStep < 5, "camera moved smoothly: " + root.maxCameraStep)
            expect(stage.floorItem.frame.floorIndex === 2, "floor 2 is the current item")
            flow.ballSaveUntil = 0
            stage.balls.place(flow.mainBall, stage.worldPoint(0, -420), Qt.vector2d(0, -250))
        } },
        { wait: 400, timeout: 1200, until: function() { return flow.floor === 1 }, run: function() {
            expect(flow.floor === 1, "ball fell through the hatch to floor 1: " + flow.floor + " y " + flow.mainBall.position.y + " local " + stage.localY(flow.mainBall) + " phase " + flow.phase)
            expect(flow.ballsLeft === 3, "falling does not lose a ball: " + flow.ballsLeft)
            expect(flow.mainBall.position.y < Theme.fieldTop + 15, "ball is on floor 1")
            Quest.devGrant("done.2")
            Quest.devGrant("done.3")
            Quest.devGrant("stairs.2")
            Quest.devGrant("stairs.3")
            flow.devJump(1)
            flow.phase = "play"
            root.maxCameraStep = 0
            root.maxFloor = 0
            stage.balls.place(flow.mainBall, Qt.vector2d(-225, 25), Qt.vector2d(0, 900))
        } },
        { wait: 1300, run: function() {
            skipNarrator()
            expect(root.maxFloor === 2, "stairs lead one floor up past done floors: " + root.maxFloor)
            expect(!stage.balls.carried, "carriage finished")
            flow.devJump(4)
            flow.ballSaveUntil = 0
            root.fallFrom = flow.floor
            stage.balls.place(flow.mainBall, stage.worldPoint(0, -420), Qt.vector2d(0, -250))
        } },
        { wait: 600, run: function() {
            skipNarrator()
            expect(flow.floor === root.fallFrom - 1, "fell one floor down: " + flow.floor)
            expect(flow.mainBall.position.y < stage.offsetOf(root.fallFrom) + Theme.fieldBottom + 15, "ball is on the lower floor")
            root.fallFrom = flow.floor
            stage.balls.place(flow.mainBall, stage.worldPoint(0, 60), Qt.vector2d(0, 1900))
        } },
        { wait: 600, run: function() {
            skipNarrator()
            expect(flow.floor === root.fallFrom, "hatch valve keeps a fast ball on its floor: " + flow.floor)
            expect(stage.localY(flow.mainBall) < Theme.fieldTop, "ball stayed below the ceiling")
            const side = stage.floorItem.frame.entrySide
            stage.balls.place(flow.mainBall, stage.worldPoint(side * 230, -150), Qt.vector2d(0, -600))
        } },
        { wait: 600, timeout: 1500, until: function() { return stage.localY(flow.mainBall) > -300 }, run: function() {
            skipNarrator()
            expect(flow.floor === root.fallFrom, "entry valve keeps a falling ball on its floor: " + flow.floor)
            expect(stage.localY(flow.mainBall) > -300, "entry valve threw the ball back: " + stage.localY(flow.mainBall))
            flow.devJump(3)
        } },
        { wait: 300, run: function() {
            skipNarrator()
            const stove = stage.floorItem.stoveCentre
            stage.balls.place(flow.mainBall, stage.worldPoint(stove.x, stove.y))
        } },
        { wait: 300, run: function() {
            skipNarrator()
            expect(flow.mainBall.held, "stove hole holds the ball")
            stage.balls.place(flow.mainBall, stage.worldPoint(100, 25))
        } },
        { wait: 300, run: function() {
            skipNarrator()
            const p = flow.mainBall.position
            const stove = stage.floorItem.stoveCentre
            expect(!flow.mainBall.held, "a placed ball leaves the hole")
            expect(Math.abs(p.x - stove.x) > 100, "hole does not pull the placed ball back: " + p.x)
            stage.balls.place(flow.mainBall, stage.worldPoint(stove.x, stove.y))
        } },
        { wait: 300, run: function() {
            skipNarrator()
            expect(flow.mainBall.held, "stove hole holds the ball again")
            flow.devJump(6)
        } },
        { wait: 300, run: function() {
            skipNarrator()
            expect(!flow.mainBall.held, "unloaded hole releases the ball")
        } },
        { wait: 100, run: function() {
            flow.startShift()
            skipNarrator()
            expect(flow.floor === 1 && flow.ballsLeft === 3, "new shift on floor 1")
            expect(!Quest.stairsOpen(2) && !Quest.floorDone(2) && flow.heldItems.length === 0, "new shift starts from an empty night")
            flow.phase = "play"
            flow.drain(flow.mainBall)
            expect(flow.ballsLeft === 2 && flow.phase === "launch", "ball lost, next ball")
            flow.phase = "play"
            flow.drain(flow.mainBall)
            expect(flow.ballsLeft === 1 && flow.phase === "launch", "second ball lost")
            flow.addScore(Quest.highScore + 1, Qt.vector2d(0, 0))
            flow.phase = "play"
            flow.drain(flow.mainBall)
            expect(flow.phase === "attract" && flow.ballsLeft === 0, "shift over")
            expect(Quest.highScore === flow.score && flow.newRecord, "high score saved")
            expect(stage.balls.count === 0, "no balls in attract")
        } },
        { wait: 1400, run: function() {
            flow.startShift()
            skipNarrator()
            expect(flow.phase === "launch" && flow.ballInLane, "second shift waits in the lane")
            game.inputItem.tap(1)
        } },
        { wait: 1100, run: function() {
            expect(flow.phase === "play", "tap launches the ball")
            expect(flow.mainBall.position.y > -300, "tap launch leaves the lane")
            expect(flow.saveActive() && flow.savePost && stage.floorItem.frame.savePost, "launch raises the save post")
            flow.drain(flow.mainBall)
            expect(flow.ballsLeft === 3 && flow.phase === "launch" && flow.ballInLane && !flow.saveActive(),
                   "drain during the launch save returns the ball to the lane")
        } },
        { wait: 600, timeout: 2500, until: function() { return flow.phase === "play" && !flow.ballInLane }, run: function() {
            expect(flow.phase === "play" && !flow.ballInLane, "a saved ball is launched again by itself")
            expect(!flow.saveActive(), "a returned ball gets no second save")
            stage.balls.place(flow.mainBall, Qt.vector2d(0, 100), Qt.vector2d(0, 0))
            const yarn = stage.balls.spawn(Qt.vector2d(0, 100), Qt.vector2d(0, 0), "yarn")
            expect(stage.balls.count === 2 && stage.balls.regular.length === 1, "yarn ball is not a regular ball")
            expect(flow.mainBall.kind === "main", "main ball is not the yarn")
            flow.drain(yarn)
            expect(stage.balls.count === 1 && flow.phase === "play", "yarn drain only removes the yarn")
            stage.balls.lastNudge = 0
            stage.balls.place(flow.mainBall, Qt.vector2d(0, 100), Qt.vector2d(0, 0))
            expect(stage.balls.nudge(0, 1) && flow.mainBall.velocity.y > 150, "nudge pushes the ball up")
            expect(!stage.balls.nudge(0, 1), "nudge is rate limited")
            flow.phase = "play"
            stage.balls.place(flow.mainBall, Qt.vector2d(300, 0), Qt.vector2d(0, 0))
        } },
        { wait: 400, run: function() {
            expect(flow.ballsLeft === 2 && flow.phase === "launch", "escape guard drained the stray ball")
            flow.phase = "play"
            flow.devJump(10)
            Quest.devGrant("items")
            Quest.devGrant("f10.kerosene")
            Quest.devGrant("f10.wick")
        } },
        { wait: 400, run: function() {
            const item = stage.floorItem
            expect(flow.floor === 10 && item.index === 10, "jumped to the lantern")
            expect(!item.finaleReady, "finale not ready before the lamp is lit")
            item.ignite()
            root.scoreBeforeMultiball = flow.score
            expect(flow.phase === "finale", "lighting the lamp starts the finale")
            expect(item.finaleReady, "finale ready after ignition")
        } },
        { wait: 200, run: function() {
            skipNarrator()
        } },
        { wait: 200, run: function() {
            expect(stage.balls.regular.length === 3, "multiball spawned two extra balls: " + stage.balls.regular.length)
            expect(flow.saveActive() && flow.saveSpan === stage.floorItem.multiballSaveMs, "multiball save is active")
            expect(flow.score - root.scoreBeforeMultiball === 500, "multiball start scores 500: " + (flow.score - root.scoreBeforeMultiball))
            expect(Quest.seen("f10.multiball.20"), "multiball start says its line")
            const extra = stage.balls.regular[1]
            expect(stage.localY(extra) > Theme.fieldBottom && stage.localY(extra) < Theme.fieldTop, "extra ball is on floor 10")
            flow.drain(extra, 10)
            expect(stage.balls.regular.length === 3 && flow.phase === "finale", "drain during the save returns the ball")
            flow.ballSaveUntil = 0
            flow.drain(stage.balls.regular[2], 10)
            expect(stage.balls.regular.length === 2 && flow.phase === "finale", "extra ball removed after the save")
            flow.drain(stage.balls.regular[1], 10)
            expect(stage.balls.regular.length === 1 && flow.phase === "finale", "second extra removed")
            stage.balls.place(flow.mainBall, stage.worldPoint(0, -430), Qt.vector2d(0, -250))
            flow.drain(flow.mainBall, 10)
            expect(flow.phase === "play" && flow.finaleSuspended, "last ball ends the finale and holds it off: " + flow.phase + " " + flow.finaleSuspended)
        } },
        { wait: 300, run: function() {
            expect(flow.phase === "play", "finale does not restart while the last ball is still on the lantern floor: " + flow.phase)
            stage.balls.place(flow.mainBall, stage.worldPoint(0, 0, 9), Qt.vector2d(0, 0))
        } },
        { wait: 300, run: function() {
            expect(flow.ballsLeft === 2, "finale fall does not lose a ball")
            expect(flow.floor === 9 && flow.phase === "play", "last ball falls to floor 9: " + flow.phase + " " + flow.floor)
            expect(Quest.seen("f10.multiball.fall"), "last ball says it falls a floor")
            expect(flow.finaleSuspended, "finale stays held off on the floor below")
            root.scoreBeforeMultiball = flow.score
            stage.balls.place(flow.mainBall, stage.worldPoint(0, 0, 10), Qt.vector2d(0, 0))
        } },
        { wait: 300, run: function() {
            expect(flow.phase === "finale", "finale restarts once the ball is back on the lantern floor: " + flow.phase + " " + flow.floor)
            skipNarrator()
        } },
        { wait: 200, run: function() {
            expect(flow.score - root.scoreBeforeMultiball === 500, "second multiball start scores 500: " + (flow.score - root.scoreBeforeMultiball))
            expect(stage.balls.regular.length === 3, "second multiball spawns two extra balls: " + stage.balls.regular.length)
        } },
        { wait: 1000, run: function() {
            root.scoreBeforeBonus = flow.score
            shootRock(rockAngle)
        } },
        { wait: 400, run: function() {
            expect(flow.score - root.scoreBeforeBonus === 100, "beam bonus for a ball hitting the lit rock: " + (flow.score - root.scoreBeforeBonus) + " ship " + Quest.count("f10.ship") + " seen bonus " + Quest.seen("f10.bonus"))
            expect(Quest.seen("f10.bonus"), "beam bonus says its line")
            root.scoreBeforeBonus = flow.score
            shootRock(rockAngle + Math.PI)
        } },
        { wait: 400, run: function() {
            expect(flow.score === root.scoreBeforeBonus, "no bonus when the beam points away from the rock")
        } },
        { wait: 19000, timeout: 8000, until: function() { return !flow.saveActive() && Quest.seen("f10.multiball.end") }, run: function() {
            expect(!flow.saveActive() && Quest.seen("f10.multiball.end"), "save end says its line when the timer fires, save " + flow.saveActive() + " seen " + Quest.seen("f10.multiball.end") + " phase " + flow.phase + " floor " + flow.floor + " balls " + stage.balls.regular.length)
        } },
        { wait: 300, run: function() {
            flow.devJump(10)
            flow.phase = "finale"
        } },
        { wait: 300, run: function() {
            skipNarrator()
            stage.floorItem.rescue()
            expect(flow.phase === "epilog" && Quest.finaleDone, "rescue starts the epilog")
            expect(flow.epilogIds.length === 3 && flow.epilogIds[2] === "epilog.credits", "epilog skips the missing telegraph and photos")
        } },
        { wait: 200, run: function() {
            for (let i = 0; i < 8 && flow.phase === "epilog"; ++i)
                skipNarrator()
        } },
        { wait: 300, run: function() {
            for (let i = 0; i < 8 && flow.phase === "epilog"; ++i)
                skipNarrator()
            expect(flow.phase === "play" && flow.nightMode, "epilog ends in night mode")
        } }
    ].concat(hatchSweep(9))

    function hatchSweep(top) {
        const list = []
        for (let n = 1; n <= top; ++n) {
            list.push({ wait: 300, run: function() {
                stage.syncLoad = true
                flow.devJump(n)
                flow.phase = "play"
            } })
            list.push({ wait: 300, run: function() {
                skipNarrator()
                flow.ballSaveUntil = Date.now() + 20000
                stage.balls.place(flow.mainBall, stage.worldPoint(0, 65), Qt.vector2d(0, 1900))
            } })
            list.push({ wait: 700, run: function() {
                skipNarrator()
                expect(flow.floor === n && stage.localY(flow.mainBall) < Theme.fieldTop, "hatch lid keeps a 1900 shot on floor " + n + ": " + flow.floor)
            } })
        }
        return list
    }

    Timer {
        interval: 16
        repeat: true
        running: true
        onTriggered: {
            const now = Date.now()
            root.maxFloor = Math.max(root.maxFloor, root.flow.floor)
            if (root.lastCameraTime > 0 && now - root.lastCameraTime < root.cameraWindowMs)
                return
            if (root.lastCameraTime > 0)
                root.maxCameraStep = Math.max(root.maxCameraStep, Math.abs(root.stage.cameraY - root.lastCameraY) / (now - root.lastCameraTime))
            root.lastCameraY = root.stage.cameraY
            root.lastCameraTime = now
        }
    }

    Connections {
        target: root.stage ? root.stage.balls : null
        ignoreUnknownSignals: true

        function onEscaped(ball) {
            console.log("note ball escaped on floor " + root.flow.floor + " phase " + root.flow.phase + " at " + ball.position.x.toFixed(1) + "," + ball.position.y.toFixed(1) + " v " + ball.velocity.x.toFixed(0) + "," + ball.velocity.y.toFixed(0) + " balls " + root.stage.balls.regular.length)
        }
    }

    Timer {
        id: runner
        running: true
        repeat: false
        interval: root.steps[0].wait
        onTriggered: {
            const current = root.steps[root.step]
            if (current.until && !current.until() && root.waited < current.timeout) {
                root.waited += root.pollMs
                interval = root.pollMs
                restart()
                return
            }
            root.waited = 0
            current.run()
            root.step += 1
            if (root.step < root.steps.length) {
                interval = root.steps[root.step].wait
                restart()
            } else {
                console.log(root.failures === 0 ? "ALL OK" : root.failures + " FAILURES")
                Qt.exit(root.failures === 0 ? 0 : 1)
            }
        }
    }
}

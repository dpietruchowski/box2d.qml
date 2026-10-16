import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"

Window {
    id: root

    width: 420
    height: 840
    visible: true
    color: Theme.backdrop

    property int failures: 0
    property int step: 0
    readonly property var flow: game.flowItem
    readonly property var stage: game.stageItem

    function expect(condition, label) {
        console.log((condition ? "ok   " : "FAIL ") + label)
        if (!condition)
            failures += 1
    }

    function skipNarrator() {
        while (Narrator.blocking || Narrator.queue.length > 0)
            Narrator.skip()
    }

    function shot(name) {
        game.grabToImage(function(result) { result.saveToFile("tmp/" + name + ".png") })
    }

    LighthouseGame {
        id: game
        anchors.fill: parent
    }

    readonly property var steps: [
        { wait: 400, run: function() {
            Quest.resetNight()
            stage.reload()
            expect(flow.phase === "attract", "starts in attract")
            flow.startShift()
            expect(flow.ballsLeft === 3, "three balls")
            expect(flow.phase === "intro", "first floor intro")
        } },
        { wait: 300, run: function() {
            skipNarrator()
            expect(flow.phase === "launch", "launch after intro")
            expect(stage.balls.count === 1, "one ball")
            expect(stage.plunger !== null, "plunger on floor 1")
            expect(flow.ballInLane, "ball in lane")
            stage.plunger.pull()
        } },
        { wait: 700, run: function() {
            console.log("pull fraction " + stage.plunger.pullFraction)
            stage.plunger.release()
        } },
        { wait: 700, run: function() {
            expect(flow.phase === "play", "play after launch")
            console.log("ball at " + flow.mainBall.position.x + "," + flow.mainBall.position.y)
            expect(flow.mainBall.position.y > -300, "ball left the lane")
        } },
        { wait: 100, run: function() {
            game.inputItem.tap(0)
            expect(game.inputItem.leftActive && !game.inputItem.rightActive, "tap raises the left flipper")
        } },
        { wait: 400, run: function() {
            expect(!game.inputItem.leftActive, "tap impulse ends")
            flow.ballSaveUntil = Date.now() + 20000
            expect(!stage.floorItem.lit && !stage.floorItem.stairsOpen, "dark floor with closed stairs")
            shot("t14_dark")
        } },
        { wait: 300, run: function() {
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
            flow.climb(flow.mainBall)
            expect(flow.phase === "transition", "transition started")
        } },
        { wait: 1630, run: function() {
            skipNarrator()
            expect(flow.floor === 2, "arrived on floor 2: " + flow.floor)
            expect(flow.phase === "play", "play on floor 2: " + flow.phase)
            console.log("ball at " + flow.mainBall.position.x + "," + flow.mainBall.position.y)
        } },
        { wait: 1500, run: function() {
            console.log("entry lane ball at " + flow.mainBall.position.x + "," + flow.mainBall.position.y)
            expect(flow.floor === 2 && stage.balls.count === 1, "still one ball on floor 2")
            Quest.devGrant("done.2")
            Quest.devGrant("done.3")
            Quest.devGrant("stairs.2")
            Quest.devGrant("stairs.3")
            flow.devJump(1)
            flow.phase = "play"
            flow.climb(flow.mainBall)
        } },
        { wait: 2800, run: function() {
            skipNarrator()
            expect(flow.floor === 4, "flew through done floors to " + flow.floor)
            flow.drain(flow.mainBall)
        } },
        { wait: 1200, run: function() {
            skipNarrator()
            expect(flow.floor === 3, "fell to floor 3: " + flow.floor)
            expect(Math.abs(flow.mainBall.position.x) <= 20 && flow.mainBall.position.y > 300, "ball at the hatch")
            flow.drain(flow.mainBall)
        } },
        { wait: 1200, run: function() {
            expect(flow.floor === 2, "fell to floor 2")
            flow.devJump(1)
            flow.phase = "play"
            stage.balls.place(flow.mainBall, Qt.vector2d(-205, 250), Qt.vector2d(0, 900))
        } },
        { wait: 1800, run: function() {
            skipNarrator()
            console.log("floor " + flow.floor + " phase " + flow.phase + " ball " + flow.mainBall.position.x + "," + flow.mainBall.position.y)
            expect(flow.floor >= 2, "ball climbed through the real stairs lane")
            flow.startShift()
            skipNarrator()
            expect(flow.floor === 1 && flow.ballsLeft === 3, "new shift on floor 1")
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
            flow.ballSaveUntil = 0
            const yarn = stage.balls.spawn(Qt.vector2d(0, 100), Qt.vector2d(0, 0), "yarn")
            expect(stage.balls.count === 2 && stage.balls.regular.length === 1, "yarn ball is not a regular ball")
            expect(flow.mainBall.kind === "main", "main ball is not the yarn")
            flow.drain(yarn)
            expect(stage.balls.count === 1 && flow.phase === "play", "yarn drain only removes the yarn")
            stage.balls.lastNudge = 0
            stage.balls.place(flow.mainBall, Qt.vector2d(0, 100), Qt.vector2d(0, 0))
            expect(stage.balls.nudge(0, 1) && flow.mainBall.velocity.y > 150, "nudge pushes the ball up")
            expect(!stage.balls.nudge(0, 1), "nudge is rate limited")
            flow.phase = "finale"
            flow.drain(flow.mainBall)
            expect(stage.balls.count === 1 && flow.mainBall.position.y < -400, "finale drain returns the ball")
            flow.phase = "play"
            stage.balls.place(flow.mainBall, Qt.vector2d(300, 0), Qt.vector2d(0, 0))
        } },
        { wait: 400, run: function() {
            expect(flow.ballsLeft === 2 && flow.phase === "launch", "escape guard drained the stray ball")
        } }
    ]

    Timer {
        id: runner
        running: true
        repeat: false
        interval: root.steps[0].wait
        onTriggered: {
            root.steps[root.step].run()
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

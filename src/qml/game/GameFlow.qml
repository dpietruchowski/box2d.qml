import QtQuick
import Pinball 1.0
import "."

Item {
    id: flow

    property var stage: null
    property var input: null

    property string phase: "attract"
    property string resumePhase: "play"
    property int floor: 1
    property int ballsLeft: 0
    property int score: 0
    property real ballSaveUntil: 0
    property bool kettleCharge: false
    property bool nightMode: Quest.finaleDone
    property bool newRecord: false
    property var route: null

    readonly property int ballsPerShift: 3
    readonly property int saveMs: 10000
    readonly property int hopMs: 300
    readonly property int arriveMs: 450
    readonly property int startGuardMs: 800
    readonly property int shiftEndTextMs: 3000
    readonly property var balls: stage ? stage.balls : null
    readonly property var mainBall: balls && balls.regular.length > 0 ? balls.regular[0] : null
    readonly property bool ballInLane: floor === 1 && mainBall !== null
                                       && (phase === "play" || phase === "launch")
                                       && balls.inLane(mainBall)
    readonly property bool flippersEnabled: phase === "play" || phase === "launch"
    readonly property bool startLocked: startGuard.running
    readonly property var epilogIds: ["epilog.1", "epilog.2", "epilog.telegraph", "epilog.photos", "epilog.credits"]
    property int epilogStep: 0

    signal shiftStarted()
    signal shiftEnded(int score)
    signal ballLost()

    function saveActive() {
        return Date.now() < ballSaveUntil
    }

    function floorName(index) {
        return Quest.floorInfo(index).name
    }

    function refreshStatus() {
        Narrator.setStatus(floorName(floor), score)
    }

    function addScore(points, pos) {
        score += points
        if (stage && pos)
            stage.popup(points, pos)
        refreshStatus()
    }

    function startShift() {
        Narrator.reset()
        shiftEndText.stop()
        score = 0
        ballsLeft = ballsPerShift
        kettleCharge = false
        ballSaveUntil = 0
        newRecord = false
        shiftStarted()
        newBall()
    }

    function newBall() {
        balls.clear()
        balls.visible = true
        floor = 1
        stage.show(1)
        refreshStatus()
        const frame = stage.frame
        balls.spawn(frame.launchPoint, Qt.vector2d(0, 0))
        phase = "launch"
        if (Narrator.intro(1)) {
            resumePhase = "launch"
            phase = "intro"
        }
    }

    function launched() {
        if (phase === "launch")
            phase = "play"
        GameSound.play("launch")
        GameHaptics.play("launch")
    }

    function endShift() {
        phase = "attract"
        if (score > Quest.highScore) {
            Quest.highScore = score
            newRecord = true
        }
        GameSound.play(newRecord ? "new_record" : "game_over")
        shiftEnded(score)
        startGuard.restart()
        shiftEndText.restart()
    }

    function lose() {
        GameSound.play("ball_lost")
        GameHaptics.play("ball_lost")
        ballLost()
        ballsLeft -= 1
        balls.clear()
        Narrator.say("ball.lost")
        if (ballsLeft > 0)
            newBall()
        else
            endShift()
    }

    function saveBall(ball) {
        returnBall(ball)
        Narrator.say("ball.save")
        GameSound.play("ball_save")
        GameHaptics.play("hit")
    }

    function returnBall(ball) {
        balls.place(ball, Qt.vector2d((Math.random() - 0.5) * 40, -420),
                    Qt.vector2d((Math.random() - 0.5) * 120, 1100))
    }

    function dropYarn() {
        Narrator.say("reward.yarn.gone")
    }

    function drain(ball) {
        if (balls.balls.indexOf(ball) < 0)
            return
        if (ball.kind === "yarn") {
            balls.remove(ball)
            dropYarn()
            return
        }
        if (phase === "launch") {
            balls.place(ball, stage.frame.launchPoint)
            return
        }
        if (phase === "finale" || phase === "epilog") {
            if (balls.regular.length > 1)
                balls.remove(ball)
            else
                returnBall(ball)
            return
        }
        if (phase !== "play")
            return
        if (saveActive()) {
            saveBall(ball)
            return
        }
        if (balls.regular.length > 1) {
            balls.remove(ball)
            return
        }
        if (floor > 1)
            fall(ball)
        else
            lose()
    }

    function climb(ball) {
        if (phase !== "play" || balls.balls.indexOf(ball) < 0 || ball.kind === "yarn")
            return
        const target = Quest.nextStopUp(floor)
        if (target <= floor)
            return
        GameSound.play("stairs_open")
        GameHaptics.play("stairs")
        travel(target, 1, ball)
    }

    function fall(ball) {
        if (floor <= 1)
            return
        travel(floor - 1, -1, ball)
    }

    function travel(target, direction, ball) {
        if (balls.yarnCount > 0)
            dropYarn()
        balls.removeAllExcept(ball)
        const stops = []
        for (let f = floor + direction; ; f += direction) {
            stops.push(f)
            if (f === target)
                break
        }
        route = { stops: stops, direction: direction, ball: ball, step: 0, started: false }
        phase = "transition"
        routeTimer.start()
    }

    function advanceRoute() {
        if (!route)
            return
        if (Narrator.blocking && !route.started)
            return
        const last = route.step === route.stops.length - 1
        const index = route.stops[route.step]
        if (!last) {
            Narrator.flash(floorName(index))
            balls.visible = false
        }
        route.started = true
        routeTimer.stop()
        stage.transitionTo(index, route.direction, last ? arriveMs : hopMs)
    }

    function placeArrival(index) {
        if (!route)
            return
        const last = route.step === route.stops.length - 1
        if (!last)
            return
        balls.visible = true
        const frame = stage.frame
        if (route.direction > 0) {
            balls.place(route.ball, frame.entryPoint, Qt.vector2d(0, frame.boostSpeed))
        } else {
            balls.place(route.ball, Qt.vector2d((Math.random() - 0.5) * 40, frame.hatchPoint.y),
                        Qt.vector2d(0, -150))
        }
    }

    function arrivedAt(index) {
        if (!route)
            return
        const last = route.step === route.stops.length - 1
        if (!last) {
            route.step += 1
            advanceRoute()
            return
        }
        const direction = route.direction
        route = null
        floor = index
        refreshStatus()
        if (direction > 0 && kettleCharge) {
            ballSaveUntil = Date.now() + saveMs
            kettleCharge = false
        }
        phase = "play"
        if (Narrator.intro(index)) {
            resumePhase = "play"
            phase = "intro"
        }
    }

    function startFinale() {
        if (phase !== "play")
            return
        phase = "finale"
        GameHaptics.play("finale")
        Narrator.beat("finale.ignite")
    }

    function finishFinale() {
        if (phase !== "finale")
            return
        Quest.finaleDone = true
        phase = "epilog"
        epilogStep = 0
        Narrator.beat(epilogIds[0])
    }

    function endEpilog() {
        nightMode = true
        phase = "play"
    }

    function devJump(index) {
        if (route || index < 1 || index > 10)
            return
        if (phase === "attract")
            startShift()
        const keep = mainBall
        if (!keep)
            return
        Narrator.reset()
        balls.removeAllExcept(keep)
        floor = index
        stage.show(index)
        refreshStatus()
        Quest.markVisited(index)
        if (index === 1) {
            balls.place(keep, stage.frame.launchPoint)
            phase = "launch"
        } else {
            balls.place(keep, Qt.vector2d(0, 100))
            phase = "play"
        }
    }

    function start() {
        if (phase === "attract" && !startLocked)
            startShift()
    }

    Timer {
        id: routeTimer
        interval: 100
        repeat: true
        onTriggered: flow.advanceRoute()
    }

    Timer {
        id: startGuard
        interval: flow.startGuardMs
    }

    Timer {
        id: shiftEndText
        interval: flow.shiftEndTextMs
        onTriggered: {
            if (flow.phase === "attract")
                Narrator.say("shift.end")
        }
    }

    Connections {
        target: flow.stage

        function onDrained(ball) { flow.drain(ball) }
        function onClimbed(ball) { flow.climb(ball) }
        function onScored(points, pos) { flow.addScore(points, pos) }
        function onSwapped(index) { flow.placeArrival(index) }
        function onArrived(index) { flow.arrivedAt(index) }
    }

    Connections {
        target: flow.stage ? flow.stage.balls : null

        function onEscaped(ball) { flow.drain(ball) }
    }

    Connections {
        target: TapSensor
        ignoreUnknownSignals: true

        function onShaken(dx, dy) {
            if (flow.phase === "play" && flow.balls)
                flow.balls.nudge(dx, dy)
        }
    }

    Connections {
        target: flow.stage ? flow.stage.plunger : null
        ignoreUnknownSignals: true

        function onLaunched() { flow.launched() }
    }

    Connections {
        target: flow.input
        ignoreUnknownSignals: true

        function onPressed() { flow.start() }
        function onPlungerRelease(power) {
            const plunger = flow.stage ? flow.stage.plunger : null
            if (plunger)
                plunger.release(power < 0 ? undefined : power)
        }
        function onPlungerPull() {
            const plunger = flow.stage ? flow.stage.plunger : null
            if (plunger)
                plunger.pull()
        }
    }

    Connections {
        target: Narrator

        function onFinished(textId) {
            if (flow.phase === "intro" && !Narrator.blocking && Narrator.queue.length === 0) {
                flow.phase = flow.resumePhase
            } else if (flow.phase === "epilog" && Narrator.queue.length === 0) {
                flow.epilogStep += 1
                if (flow.epilogStep < flow.epilogIds.length)
                    Narrator.beat(flow.epilogIds[flow.epilogStep])
                else
                    flow.endEpilog()
            }
        }
    }

    Binding {
        target: flow.stage
        property: "hold"
        value: flow.phase === "intro" || flow.phase === "attract" || flow.phase === "transition"
        when: flow.stage !== null
    }
}

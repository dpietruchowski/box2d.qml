import QtQuick
import Box2D 1.0
import Pinball 1.0
import "."
import "dmdicons.js" as DmdIcons

Item {
    id: flow

    property var stage: null
    property var input: null

    property string phase: "attract"
    property int floor: 1
    property int topFloor: 1
    property int ballsLeft: 0
    property int score: 0
    property real ballSaveUntil: 0
    property bool kettleCharge: false
    property bool nightMode: Quest.finaleDone
    property bool newRecord: false
    property bool arrivalPending: false
    property real lastFallAt: 0
    property bool finaleSuspended: false
    property int climbTarget: 0
    readonly property real entryBoost: 1400

    onFloorChanged: topFloor = Math.max(topFloor, floor)

    readonly property int fallMs: 20000
    readonly property var stairsUpTexts: ({ 6: "f6.stairs.up", 7: "f7.stairs.up", 8: "f8.stairs.up", 9: "f9.stairs.up" })
    readonly property int ballsPerShift: 3
    readonly property int saveMs: 10000
    readonly property int launchSaveMs: 10000
    readonly property int saveWarnMs: 2000
    readonly property int autoServeMs: 700
    readonly property int autoPullMs: 350
    readonly property real autoServePower: 0.75
    property bool launchSaveReady: false
    property bool savePost: false
    property bool saveEnding: false
    property int saveSpan: saveMs
    readonly property int finaleBalls: 2
    readonly property int startGuardMs: 800
    readonly property int shiftEndTextMs: 3000
    readonly property var balls: stage ? stage.balls : null
    readonly property var mainBall: balls && balls.regular.length > 0 ? balls.regular[0] : null
    readonly property bool ballInLane: floor === 1 && mainBall !== null
                                       && (phase === "play" || phase === "launch")
                                       && balls.inLane(mainBall)
    readonly property bool flippersEnabled: phase === "play" || phase === "launch" || phase === "finale" || phase === "epilog"
    readonly property bool startLocked: startGuard.running
    readonly property var epilogIds: {
        Quest.revision
        const ids = ["finale.ship", "epilog.1", "epilog.2"]
        if (Quest.has("f5.telegraph"))
            ids.push("epilog.telegraph", "f10.epilog.telegraph")
        if (Quest.has("f4.photo1") && Quest.has("f4.photo2") && Quest.has("f4.photo3") && Quest.has("f4.photo4"))
            ids.push("epilog.photos", "f10.epilog.photos")
        ids.push("epilog.credits")
        return ids
    }
    property int epilogStep: 0
    readonly property var collectedItems: {
        Quest.revision
        return DmdIcons.order.filter(name => Quest.itemState(name) !== "none")
    }

    readonly property string goalText: {
        Quest.revision
        if (phase === "attract")
            return ""
        const step = Quest.nextStep(floor)
        return step.hint ? Quest.text(step.hint).goal || "" : ""
    }

    readonly property string goalStep: {
        Quest.revision
        return phase === "attract" ? "" : Quest.nextStep(floor).id || ""
    }
    property string lastGoalStep: ""
    property int lastGoalFloor: 0

    property int comboHits: 0
    readonly property int comboWindowMs: 1800
    readonly property int comboStep: 6
    readonly property int maxMultiplier: 4
    readonly property int multiplier: Math.min(maxMultiplier, 1 + Math.floor(comboHits / comboStep))
    readonly property int jackpotPoints: 2500
    readonly property int floorBonus: 10000
    readonly property int stairsSceneMs: 1800
    readonly property int floorTitleMs: 1400
    readonly property int floorBonusMs: 1600
    readonly property int bonusPopupMs: 900
    property var doneFloors: []
    property int stairsRevision: -1
    property int pendingBonus: 0

    Component.onCompleted: rememberDone()

    onCollectedItemsChanged: refreshStatus()

    onBallInLaneChanged: {
        if (!ballInLane && launchSaveReady && phase === "play" && mainBall !== null) {
            launchSaveReady = false
            grantSave(launchSaveMs)
        }
    }
    onGoalTextChanged: refreshStatus()

    onMultiplierChanged: {
        if (multiplier < 2)
            return
        GameSound.play("level_up")
        if (!Narrator.active)
            Narrator.flash("COMBO x" + multiplier)
    }

    onGoalStepChanged: {
        const previous = lastGoalStep
        const sameFloor = lastGoalFloor === floor
        lastGoalStep = goalStep
        lastGoalFloor = floor
        if (previous !== "" && sameFloor && phase === "play" && Quest.step(previous).done === true)
            jackpot()
    }

    signal shiftStarted()
    signal shiftEnded(int score)
    signal ballLost()

    function saveActive() {
        return SimClock.now < ballSaveUntil
    }

    function grantSave(ms) {
        const until = SimClock.now + ms
        if (until > ballSaveUntil) {
            saveSpan = ms
            ballSaveUntil = until
        }
    }

    function refreshSave() {
        const left = ballSaveUntil - SimClock.now
        savePost = left > 0
        saveEnding = left > 0 && left < saveWarnMs
    }

    function floorName(index) {
        return Quest.floorInfo(index).name
    }

    function refreshStatus() {
        Narrator.setStatus(floorName(floor), score, collectedItems, goalText)
    }

    function addScore(points, pos) {
        FrameMeter.begin("score")
        comboHits = comboTimer.running ? comboHits + 1 : 1
        comboTimer.restart()
        const earned = points * multiplier
        score += earned
        if (stage && pos)
            stage.popup(multiplier > 1 ? "+" + earned + " x" + multiplier : "+" + earned, pos, false)
        refreshStatus()
        FrameMeter.end("score")
    }

    function jackpot() {
        FrameMeter.mark("jackpot")
        FrameMeter.begin("jackpot")
        const points = jackpotPoints * floor * multiplier
        FrameMeter.begin("j.score")
        score += points
        FrameMeter.end("j.score")
        if (stage) {
            FrameMeter.begin("j.popup")
            stage.popup("JACKPOT +" + points, Qt.vector2d(0, 0), true)
            FrameMeter.end("j.popup")
            FrameMeter.begin("j.kick")
            if (stage.frame)
                stage.frame.chargeKickback()
            FrameMeter.end("j.kick")
        }
        GameSound.play("reward")
        GameHaptics.play("item_get")
        FrameMeter.begin("j.flash")
        if (!Narrator.active)
            Narrator.flash("JACKPOT")
        FrameMeter.end("j.flash")
        FrameMeter.begin("j.status")
        refreshStatus()
        FrameMeter.end("j.status")
        FrameMeter.end("jackpot")
    }

    function celebrating() {
        return phase === "play" || phase === "finale"
    }

    function celebrationLines(textId) {
        const text = Quest.text(textId).text || ""
        const space = text.indexOf(" ")
        return space < 0 ? [text, ""] : [text.slice(0, space), text.slice(space + 1)]
    }

    function stairsCelebration() {
        const lines = celebrationLines("celebrate.stairs")
        return { animation: "stairs_open", pages: [{ top: lines[0], bottom: lines[1], ms: stairsSceneMs }] }
    }

    function celebrateStairs() {
        stairsRevision = Quest.revision
        GameSound.play("stairs_open")
        GameHaptics.play("stairs")
        Narrator.celebrate([stairsCelebration()])
    }

    function rememberDone() {
        const done = []
        for (let i = 0; i <= Quest.floorCount; ++i)
            done.push(i > 0 && Quest.floorDone(i))
        doneFloors = done
    }

    function checkFloorsDone() {
        const previous = doneFloors
        rememberDone()
        if (celebrating() && doneFloors[floor] && !previous[floor])
            celebrateFloor(floor)
    }

    function celebrateFloor(index) {
        const bonus = floorBonus * index
        score += bonus
        refreshStatus()
        GameSound.play("level_up")
        GameSound.play("chime_chord")
        GameHaptics.play("item_get")
        if (stage && stage.floorItem && stage.floorItem.celebrateDone)
            stage.floorItem.celebrateDone()
        pendingBonus = bonus
        bonusPopup.restart()
        const title = celebrationLines("celebrate.floor")
        const label = Quest.text("celebrate.bonus").text || ""
        const parts = [{ animation: "floor_lit", pages: [
            { top: title[0], bottom: title[1], ms: floorTitleMs, blink: 350 },
            { top: floorName(index), bottom: label + " " + bonus, ms: floorBonusMs, dim: true }
        ] }]
        if (stairsRevision === Quest.revision)
            parts.push(stairsCelebration())
        Narrator.celebrate(parts)
    }

    function resetCombo() {
        comboTimer.stop()
        comboHits = 0
    }

    function startShift() {
        Narrator.reset()
        shiftEndText.stop()
        score = 0
        resetCombo()
        ballsLeft = ballsPerShift
        kettleCharge = false
        ballSaveUntil = 0
        newRecord = false
        topFloor = 1
        finaleSuspended = false
        nightMode = false
        Quest.resetNight()
        stage.reload()
        rememberDone()
        stairsRevision = -1
        shiftStarted()
        newBall()
    }

    function newBall() {
        balls.clear()
        arrivalPending = false
        ballSaveUntil = 0
        launchSaveReady = true
        floor = 1
        stage.show(1)
        stage.settle()
        refreshStatus()
        const frame = stage.frame
        balls.spawn(frame.launchPoint, Qt.vector2d(0, 0))
        phase = "launch"
        Narrator.intro(1)
    }

    function launched() {
        if (phase === "launch") {
            phase = "play"
        }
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
        resetCombo()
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
        const item = stage.floorItem
        if (item && item.multiballPoint) {
            const point = item.multiballPoint
            balls.place(ball, stage.worldPoint(point.x, point.y), Qt.vector2d((Math.random() - 0.5) * 240, 120))
        } else {
            returnToLane(ball)
        }
    }

    function returnToLane(ball) {
        ballSaveUntil = 0
        balls.place(ball, stage.frame.launchPoint)
        phase = "launch"
        Narrator.say("ball.save")
        GameSound.play("ball_save")
        GameHaptics.play("hit")
        autoServe.restart()
    }

    function dropYarn() {
        Narrator.say("reward.yarn.gone")
    }

    function drain(ball, index) {
        if (balls.balls.indexOf(ball) < 0)
            return
        if (index !== undefined && index !== floor)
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
        if (phase === "finale") {
            drainFinale(ball)
            return
        }
        if (phase === "epilog") {
            if (balls.regular.length > 1)
                balls.remove(ball)
            else
                returnBall(ball)
            return
        }
        if (phase !== "play")
            return
        if (saveActive() && floor === 1 && balls.regular.length === 1) {
            returnToLane(ball)
            return
        }
        if (balls.regular.length > 1) {
            loseExtraBall(ball)
            return
        }
        if (floor === 1)
            lose()
        else
            dropThroughHatch(ball)
    }

    function dropThroughHatch(ball) {
        resetCombo()
        balls.place(ball, stage.worldPoint(Math.random() * 40 - 20, stage.frame.hatchDrop.y, floor - 1), Qt.vector2d(0, -150))
    }

    function ballEscaped(ball) {
        if (balls.balls.indexOf(ball) < 0)
            return
        if (ball.kind === "yarn" || balls.regular.length > 1) {
            balls.remove(ball)
            return
        }
        if (phase === "launch") {
            balls.place(ball, stage.frame.launchPoint)
        } else if (floor === 1) {
            drain(ball, 1)
        } else {
            balls.place(ball, stage.worldPoint(0, stage.frame.hatchDrop.y), Qt.vector2d(0, -150))
        }
    }

    function entryPath(from, to) {
        const exit = stage.frame.stairsExit
        const side = Quest.floorInfo(to).entrySide
        const top = stage.offsetOf(from)
        const base = stage.offsetOf(to)
        return [Qt.vector2d(exit.x, top + exit.y),
                Qt.vector2d(side * 230, base - 500),
                Qt.vector2d(side * 230, base + stage.frame.lift(0, -70).y)]
    }

    function climb(ball, index) {
        if (phase !== "play" || ball !== mainBall || index !== floor || balls.carried)
            return
        const target = Math.min(10, index + 1)
        climbTarget = target
        balls.carry(ball, entryPath(index, target))
    }

    function enterFloor(ball) {
        climbTarget = 0
        ball.velocity = Qt.vector2d(0, entryBoost)
    }

    function changeFloor(next) {
        const previous = floor
        if (next === previous)
            return
        if (balls.yarnCount > 0)
            dropYarn()
        balls.removeAllExcept(mainBall)
        floor = next
        stage.setCurrent(next)
        refreshStatus()
        if (next === 10)
            finaleSuspended = false
        if (next > previous)
            ascend(previous, next)
        else
            fall()
    }

    function fall() {
        arrivalPending = false
        const now = SimClock.now
        if (now - lastFallAt < fallMs)
            return
        lastFallAt = now
        GameSound.play("hit")
        GameHaptics.play("hit")
        Narrator.say("fall.above")
    }

    function ascend(previous, next) {
        GameSound.play("stairs_open")
        GameHaptics.play("stairs")
        if (stairsUpTexts[previous]) {
            GameSound.play("wood_creak")
            Narrator.say(stairsUpTexts[previous])
        }
        if (kettleCharge) {
            saveSpan = saveMs
            ballSaveUntil = SimClock.now + saveMs
            kettleCharge = false
        }
        arrivalPending = true
    }

    function watchFloor() {
        const ball = mainBall
        if (!ball || (phase !== "play" && phase !== "launch"))
            return
        const next = stage.floorAt(ball.position.y, floor)
        if (next !== floor)
            changeFloor(next)
        if (arrivalPending && !balls.carried && phase === "play" && stage.localY(ball) > -60) {
            arrivalPending = false
            if (Narrator.intro(floor))
                GameSound.play("wood_creak")
        }
        if (phase === "play" && floor === 10 && !arrivalPending && !balls.carried
                && !finaleSuspended && stage.floorItem && stage.floorItem.finaleReady === true)
            startFinale()
    }

    function startFinale() {
        if (phase !== "play")
            return
        phase = "finale"
        Narrator.beat("finale.ignite")
    }

    function startMultiball() {
        const item = stage.floorItem
        if (phase !== "finale" || !item || !item.multiballPoint)
            return
        const point = item.multiballPoint
        for (let i = 0; i < finaleBalls; ++i) {
            const side = i % 2 === 0 ? -1 : 1
            balls.spawn(stage.worldPoint(point.x + side * 46, point.y), Qt.vector2d(side * 180, 120))
        }
        saveSpan = item.multiballSaveMs
        ballSaveUntil = SimClock.now + saveSpan
        saveEnd.interval = saveSpan
        saveEnd.restart()
        item.multiballStarted()
    }

    function loseExtraBall(ball) {
        balls.remove(ball)
        GameSound.play("hit")
        GameHaptics.play("hit")
    }

    function drainFinale(ball) {
        if (saveActive()) {
            saveBall(ball)
            return
        }
        if (balls.regular.length > 1) {
            loseExtraBall(ball)
            return
        }
        ballSaveUntil = 0
        finaleSuspended = true
        lastFallAt = SimClock.now
        GameSound.play("hit")
        GameHaptics.play("hit")
        Narrator.say("f10.multiball.fall")
        phase = "play"
        dropThroughHatch(ball)
    }

    function finishFinale() {
        if (phase !== "finale")
            return
        balls.removeAllExcept(mainBall)
        ballSaveUntil = 0
        Quest.finaleDone = true
        Narrator.cut()
        phase = "epilog"
        epilogStep = 0
        Narrator.beat(epilogIds[0])
    }

    function endEpilog() {
        nightMode = true
        phase = "play"
    }

    function devJump(index) {
        if (index < 1 || index > 10)
            return
        if (phase === "attract")
            startShift()
        const keep = mainBall
        if (!keep)
            return
        finaleSuspended = false
        Narrator.reset()
        balls.endCarry(false)
        balls.removeAllExcept(keep)
        arrivalPending = false
        floor = index
        stage.jumpTo(index)
        refreshStatus()
        Quest.markVisited(index)
        if (index === 1) {
            balls.place(keep, stage.frame.launchPoint)
            phase = "launch"
        } else {
            balls.place(keep, stage.worldPoint(0, stage.frame.lift(0, 100).y))
            phase = "play"
        }
    }

    function start() {
        if (phase === "attract" && !startLocked)
            startShift()
    }

    SimTimer {
        interval: 50
        repeat: true
        running: flow.phase === "play" || flow.phase === "launch"
        onTriggered: flow.watchFloor()
    }

    SimTimer {
        interval: 100
        repeat: true
        triggeredOnStart: true
        running: flow.ballSaveUntil > 0 || flow.savePost
        onTriggered: flow.refreshSave()
    }

    SimTimer {
        id: startGuard
        interval: flow.startGuardMs
    }

    SimTimer {
        id: comboTimer
        interval: flow.comboWindowMs
        onTriggered: flow.comboHits = 0
    }

    SimTimer {
        id: bonusPopup
        interval: flow.bonusPopupMs
        onTriggered: {
            if (flow.stage)
                flow.stage.popup((Quest.text("celebrate.bonus").text || "").toUpperCase() + " +" + flow.pendingBonus,
                                 Qt.vector2d(0, flow.stage.pan - 130), true)
        }
    }

    SimTimer {
        id: shiftEndText
        interval: flow.shiftEndTextMs
        onTriggered: {
            if (flow.phase === "attract")
                Narrator.say("shift.end")
        }
    }

    SimTimer {
        id: saveEnd
        onTriggered: {
            const item = flow.stage ? flow.stage.floorItem : null
            const inPlay = flow.phase === "finale" || flow.phase === "play"
            if (inPlay && item && item.multiballSaveEnded)
                item.multiballSaveEnded()
        }
    }

    Connections {
        target: flow.stage

        function onDrained(ball, index) { flow.drain(ball, index) }
        function onClimbed(ball, index) { flow.climb(ball, index) }
        function onScored(points, pos) { flow.addScore(points, pos) }
    }

    Connections {
        target: flow.stage ? flow.stage.balls : null

        function onEscaped(ball) { flow.ballEscaped(ball) }
        function onCarryFinished(ball) {
            if (flow.climbTarget > 0)
                flow.enterFloor(ball)
        }
    }

    Connections {
        target: flow.stage ? flow.stage.floorItem : null
        ignoreUnknownSignals: true

        function onFinaleRequested() { flow.startFinale() }
        function onRescued() { flow.finishFinale() }
    }

    Connections {
        target: Quest

        function onStairsOpened(index) {
            if (flow.celebrating() && index === flow.floor)
                flow.celebrateStairs()
            else
                GameSound.play("wood_creak")
            if (flow.phase === "play" && index === 1)
                Narrator.sayOnce("f1.stairs.open")
        }

        function onChanged() { flow.checkFloorsDone() }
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
            if (flow.phase === "finale" && textId === "finale.ignite") {
                flow.startMultiball()
            } else if (flow.phase === "epilog" && textId === flow.epilogIds[flow.epilogStep]) {
                flow.epilogStep += 1
                if (flow.epilogStep < flow.epilogIds.length)
                    Narrator.beat(flow.epilogIds[flow.epilogStep])
                else
                    flow.endEpilog()
            }
        }
    }

    SimTimer {
        id: autoServe
        interval: flow.autoServeMs
        onTriggered: {
            const plunger = flow.stage ? flow.stage.plunger : null
            if (flow.phase === "launch" && flow.ballInLane && plunger) {
                plunger.pull()
                autoFire.restart()
            }
        }
    }

    SimTimer {
        id: autoFire
        interval: flow.autoPullMs
        onTriggered: {
            const plunger = flow.stage ? flow.stage.plunger : null
            if (plunger)
                plunger.release(flow.autoServePower)
        }
    }

    Binding {
        target: flow.stage
        property: "hold"
        value: flow.phase === "attract"
        when: flow.stage !== null
    }
}

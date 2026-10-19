import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: clock

    index: 8
    lampPosition: Qt.point(-160, 160)

    readonly property int weightsNeeded: 10
    readonly property int weights: {
        Quest.revision
        return Quest.count("f8.weights")
    }
    readonly property bool oiled: {
        Quest.revision
        return Quest.has("f8.oiled")
    }
    readonly property bool running: {
        Quest.revision
        return Quest.has("f8.mechanism")
    }
    readonly property bool weightsFull: weights >= weightsNeeded
    readonly property color lampColor: Theme.amber
    readonly property color oilColor: Theme.spark
    readonly property color crankColor: Theme.ochre
    readonly property color leverColor: Theme.warn
    readonly property vector2d lampSpot: Qt.vector2d(-164, 160)
    readonly property vector2d oilSpot: Qt.vector2d(-83, 95)
    readonly property vector2d crankSpot: Qt.vector2d(-11, 60)
    readonly property vector2d leverSpot: Qt.vector2d(-120, -20)
    readonly property alias catSpot: cat
    property double bellSaid: 0

    function addWeight(pos, score) {
        if (!oiled || weightsFull)
            return
        const now = Quest.add("f8.weights", 1, weightsNeeded)
        Narrator.meter(qsTr("CIĘŻARKI"), now, weightsNeeded)
        points(score, pos)
        if (now >= weightsNeeded) {
            sound("chime_chord")
            haptic("item_get")
            points(200, pos)
            say("f8.weights.full")
        } else if (now === weightsNeeded - 1) {
            say("f8.weights.last")
        }
    }

    function lampHit() {
        if (lit)
            return
        if (!lampGoal.ready) {
            sound("hit")
            haptic("hit")
            lampGoal.sayLock()
            return
        }
        Quest.lightFloor(8)
        sound("match_strike")
        sound("chime_chord")
        sound("light_on")
        haptic("light_on")
        lampWave.play()
        points(500, lampSpot)
        say("f8.lamp.lit")
    }

    function oilHit() {
        if (oiled)
            return
        if (!oilGoal.ready) {
            sound("gear_grind")
            haptic("hit")
            oilGoal.sayLock()
            return
        }
        Quest.set("f8.oiled")
        Quest.use("oilcan")
        sound("chime_chord")
        haptic("item_get")
        points(200, oilSpot)
        say("f8.oil.done")
    }

    function crankHit() {
        if (!crankGoal.ready) {
            sound("gear_grind")
            haptic("hit")
            crankGoal.sayLock()
            return
        }
        addWeight(crankSpot, 5)
    }

    function brakeHit() {
        if (running)
            return
        if (!brakeGoal.ready) {
            sound("hit")
            haptic("hit")
            brakeGoal.sayLock()
            return
        }
        Quest.set("f8.mechanism")
        sound("chime_chord")
        haptic("light_on")
        points(300, leverSpot)
        say("f8.mechanism")
    }

    function bellHit() {
        const now = SimClock.now
        if (now - bellSaid > 4000) {
            bellSaid = now
            say("f8.bell")
        }
        haptic("hit")
        addWeight(pendulumBall.position, 10)
    }

    function gearTouched(pos) {
        if (!running)
            return
        sound("gear_tick", 0.5)
        haptic("hit")
        points(5, pos)
    }

    onQuestHit: function(questId) {
        if (questId === "f8.lamp")
            lampHit()
        else if (questId === "f8.oil")
            oilHit()
        else if (questId === "f8.crank")
            crankHit()
        else if (questId === "f8.brake")
            brakeHit()
        else if (questId === "f8.pendulum")
            bellHit()
    }

    StandupTarget {
        id: lampTarget
        position: clock.lampSpot
        angle: 0
        targetWidth: 12
        targetHeight: 54
        score: 0
        questId: "f8.lamp"
        lit: clock.lit
        lightColor: clock.lampColor
        latchLight: true
    }

    LightWave {
        id: lampWave
        origin: clock.lampSpot
        durationMs: 900
        targets: [lampGoal.insert, oilGoal.insert, crankGoal.insert, brakeGoal.insert]
    }

    Objective {
        id: lampGoal
        step: "f8.lamp"
        symbol: "lamp"
        size: 44
        at: Qt.vector2d(clock.lampSpot.x + 30, clock.lampSpot.y)
        owners: [lampTarget]
        color: clock.lampColor
        arrowSide: -1
        aim: Qt.vector2d(clock.lampSpot.x + 6, clock.lampSpot.y)
        along: 0.39
        lockText: "f8.lamp.dark"
    }

    KickoutHole {
        id: oilHole
        position: clock.oilSpot
        radius: 18
        score: 0
        questId: "f8.oil"
        ejectVelocity: Qt.vector2d(150, -260)
    }

    Objective {
        id: oilGoal
        step: "f8.oiled"
        symbol: "oil_drop"
        size: 44
        at: Qt.vector2d(clock.oilSpot.x - 50, clock.oilSpot.y)
        owners: [oilHole]
        color: clock.oilColor
        arrowSide: -1
        aim: clock.oilSpot
        along: 0.68
        lockText: "f8.lock.oil"
    }

    Spinner {
        id: crank
        pivotPosition: clock.crankSpot
        length: 34
        thickness: 6
        score: 0
        questId: "f8.crank"
        soundName: "gear_tick"
    }

    Objective {
        id: crankGoal
        step: "f8.crank"
        symbol: "crank"
        size: 40
        at: Qt.vector2d(clock.crankSpot.x + 11, clock.crankSpot.y + 11)
        owners: [crank]
        color: clock.crankColor
        arrowSide: 1
        aim: Qt.vector2d(clock.crankSpot.x, clock.crankSpot.y - 19)
        along: 0.66
        lockText: "f8.crank.lock"
    }

    ProgressDots {
        n: clock.weightsNeeded
        count: clock.weights
        spacing: 14
        color: clock.crankColor
        x: -40 - width / 2
        y: 135 - height / 2
    }

    StandupTarget {
        id: brake
        position: clock.leverSpot
        angle: 0
        targetWidth: 32
        targetHeight: 12
        score: 0
        questId: "f8.brake"
        lit: clock.running
        lightColor: clock.leverColor
    }

    Objective {
        id: brakeGoal
        step: "f8.brake"
        symbol: "lever"
        size: 40
        at: Qt.vector2d(clock.leverSpot.x, clock.leverSpot.y + 32)
        owners: [brake]
        color: clock.leverColor
        arrowSide: 1
        aim: Qt.vector2d(clock.leverSpot.x, clock.leverSpot.y - 4)
        along: 0.93
        lockText: "f8.brake.lock"
    }

    Gear {
        position: Qt.vector2d(74, -85)
        radius: 28
        toothDepth: 4
        angularSpeed: 1.1
        running: clock.running
        onTouched: clock.gearTouched(position)
    }

    Gear {
        position: Qt.vector2d(74, -55)
        radius: 18
        toothDepth: 4
        angularSpeed: -1.1
        running: clock.running
        onTouched: clock.gearTouched(position)
    }

    CaptiveBall {
        id: pendulumBall
        position: Qt.vector2d(62, 175)
        angle: Math.PI / 2
        channelLength: 58
        channelWidth: 28
        ballRadius: 12
        startX: 8
        released: true
        rearmMs: 500
        questId: "f8.pendulum"
    }

    RubberPost {
        id: pendulumMouthLeft
        position: Qt.vector2d(48, 175)
        radius: 4
    }

    RubberPost {
        id: pendulumMouthRight
        position: Qt.vector2d(76, 175)
        radius: 4
    }

    Bumper {
        id: bellBumper
        position: Qt.vector2d(62, 235)
        radius: 12
        score: 0
        soundName: "bong"
    }

    Insert {
        symbol: "pendulum"
        size: 44
        cx: 62
        cy: 204
        owners: [pendulumBall, pendulumMouthLeft, pendulumMouthRight, bellBumper]
        paintColor: clock.crankColor
        lightColor: clock.crankColor
        insertState: crankGoal.insertState
    }

    Bumper {
        position: Qt.vector2d(-14, 245)
        radius: 17
        soft: true
        score: 0
        soundName: "metal_ding"
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(-90, 205)
        iconOffset: Qt.vector2d(0, 70)
    }
}

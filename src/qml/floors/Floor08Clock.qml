import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: clock

    index: 8
    lampPosition: Qt.point(-200, 240)

    readonly property int weightsNeeded: 10
    readonly property int weights: {
        Quest.revision
        return Quest.count("f8.weights")
    }
    readonly property bool oiled: {
        Quest.revision
        return Quest.has("f8.oiled")
    }
    readonly property bool hasOilcan: {
        Quest.revision
        return Quest.has("item.oilcan")
    }
    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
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
    readonly property vector2d lampSpot: Qt.vector2d(-212, 240)
    readonly property vector2d oilSpot: Qt.vector2d(-83, 195)
    readonly property vector2d crankSpot: Qt.vector2d(-11, 145)
    readonly property vector2d leverSpot: Qt.vector2d(-115, 95)
    readonly property vector2d stairsSpot: Qt.vector2d(153, -45)
    readonly property int lockRepeatMs: 20000
    readonly property alias catSpot: cat
    property var lockSaid: ({})
    property double bellSaid: 0

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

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
        if (!hasMatches) {
            sound("hit")
            haptic("hit")
            sayLock("f8.lamp.dark")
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
        if (!hasOilcan) {
            sound("gear_grind")
            haptic("hit")
            sayLock("f8.lock.oil")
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
        if (!oiled) {
            sound("gear_grind")
            haptic("hit")
            sayLock("f8.crank.lock")
            return
        }
        addWeight(crankSpot, 5)
    }

    function brakeHit() {
        if (running)
            return
        if (!weightsFull) {
            sound("hit")
            haptic("hit")
            sayLock("f8.brake.lock")
            return
        }
        Quest.set("f8.mechanism")
        sound("chime_chord")
        haptic("light_on")
        points(300, leverSpot)
        say("f8.mechanism")
    }

    function bellHit() {
        const now = Date.now()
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

    Connections {
        target: Quest

        function onStairsOpened(floor) {
            if (floor === clock.index) {
                clock.points(150, clock.stairsSpot)
                clock.say("f8.stairs.open")
            }
        }
    }

    Decal {
        symbol: "hatch"
        size: 38
        cx: -6
        cy: 462
        color: Theme.imprint
        opacity: 0.5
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
        targets: [lampInsert, lampArrow]
    }

    Insert {
        id: lampInsert
        symbol: "lamp"
        size: 44
        cx: -184
        cy: 285
        lightColor: clock.lampColor
        insertState: clock.lit ? "lit" : (clock.hasMatches ? "ready" : "off")
    }

    ShotArrow {
        id: lampArrow
        flipperSide: -1
        to: Qt.vector2d(-206, 240)
        along: 0.39
        tint: clock.lampColor
        wanted: clock.hasMatches && !clock.lit
    }

    KickoutHole {
        position: clock.oilSpot
        radius: 18
        score: 0
        questId: "f8.oil"
        symbol: "oil_drop"
        insertSize: 52
        insertState: clock.oiled ? "done" : (clock.hasOilcan ? "ready" : "off")
        ejectVelocity: Qt.vector2d(220, -260)
    }

    ShotArrow {
        flipperSide: -1
        to: clock.oilSpot
        along: 0.68
        tint: clock.oilColor
        wanted: !clock.oiled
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

    ShotArrow {
        flipperSide: 1
        to: Qt.vector2d(-11, 115)
        along: 0.66
        tint: clock.crankColor
        wanted: clock.oiled && !clock.weightsFull
    }

    Insert {
        symbol: "crank"
        size: 40
        cx: 90
        cy: 145
        paintColor: clock.crankColor
        lightColor: clock.crankColor
        insertState: clock.weightsFull ? "done" : (clock.oiled ? "ready" : "off")
    }

    ProgressDots {
        n: clock.weightsNeeded
        count: clock.weights
        spacing: 14
        color: clock.crankColor
        x: -78 - width / 2
        y: 245 - height / 2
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

    Insert {
        symbol: "lever"
        size: 40
        cx: -160
        cy: 95
        paintColor: clock.leverColor
        lightColor: clock.leverColor
        insertState: clock.running ? "done" : (clock.weightsFull ? "ready" : "off")
    }

    ShotArrow {
        flipperSide: 1
        to: Qt.vector2d(-115, 89)
        along: 0.93
        tint: clock.leverColor
        wanted: clock.weightsFull && !clock.running
    }

    Gear {
        position: Qt.vector2d(74, -92)
        radius: 28
        toothDepth: 4
        angularSpeed: 1.1
        running: clock.running
        onTouched: clock.gearTouched(position)
    }

    Gear {
        position: Qt.vector2d(176, -112)
        radius: 18
        toothDepth: 4
        angularSpeed: -1.1
        running: clock.running
        onTouched: clock.gearTouched(position)
    }

    CaptiveBall {
        id: pendulumBall
        position: Qt.vector2d(62, 288)
        angle: Math.PI / 2
        channelLength: 58
        channelWidth: 28
        ballRadius: 12
        startX: 22
        released: true
        rearmMs: 500
        questId: "f8.pendulum"
    }

    Bumper {
        position: Qt.vector2d(62, 372)
        radius: 12
        score: 0
        color: Theme.brass
        soundName: "bong"
    }

    Insert {
        symbol: "pendulum"
        size: 36
        cx: 103
        cy: 335
        insertState: "off"
    }

    Bumper {
        position: Qt.vector2d(8, 400)
        radius: 17
        soft: true
        score: 0
        color: Theme.paint
        soundName: "metal_ding"
    }

    ShotArrow {
        id: stairsArrow
        flipperSide: 1
        to: clock.stairsSpot
        along: 0.82
        tint: Theme.stairs
        wanted: clock.lit && clock.running && !clock.stairsOpen
    }

    ChaseLights {
        start: Qt.vector2d(112.5, -125)
        end: Qt.vector2d(129, -89)
        count: 3
        color: Theme.stairs
        running: clock.lit && !clock.stairsOpen
        opacity: running ? 1 : 0.25
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(-100, 345)
    }
}

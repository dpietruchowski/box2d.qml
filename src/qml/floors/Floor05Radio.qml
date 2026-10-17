import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: radio

    index: 5
    lampPosition: Qt.point(-142, 120)

    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
    readonly property bool phonesDone: {
        Quest.revision
        return Quest.has("f5.headphones")
    }
    readonly property bool telegraphDone: {
        Quest.revision
        return Quest.has("f5.telegraph")
    }
    readonly property color lampColor: Theme.amber
    readonly property color knobColor: Theme.sea
    readonly property color phonesColor: Theme.warn
    readonly property color telegraphColor: Theme.spark
    readonly property vector2d lampSpot: Qt.vector2d(-156, 120)
    readonly property vector2d knobSpot: Qt.vector2d(40, 170)
    readonly property vector2d phonesSpot: Qt.vector2d(86, 60)
    readonly property vector2d telegraphSpot: Qt.vector2d(-86, 230)
    readonly property vector2d stairsCentre: Qt.vector2d(-135, 425)
    readonly property vector2d cableCentre: Qt.vector2d(-6, 335)
    readonly property var cableSpecs: [Qt.vector2d(-90, 372), Qt.vector2d(50, 376), Qt.vector2d(84, 318)]
    readonly property int lockRepeatMs: 20000
    readonly property int shipMin: 60
    readonly property int shipMax: 80
    readonly property int needleStep: 20
    readonly property bool inShipRange: needle >= shipMin && needle <= shipMax
    property var lockSaid: ({})
    property real needle: 0
    property bool waveOn: false
    property bool waveReady: true
    property int telegraphStep: 0

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

    function arrowEnds(x, y, angleDeg, length) {
        const a = angleDeg * Math.PI / 180
        const dx = Math.cos(a) * length / 2
        const dy = Math.sin(a) * length / 2
        return { start: Qt.vector2d(x - dx, y - dy), end: Qt.vector2d(x + dx, y + dy) }
    }

    function lampHit() {
        if (lit)
            return
        if (!hasMatches) {
            sayLock("f5.lock.lamp")
            return
        }
        Quest.lightFloor(5)
        sound("match_strike")
        sound("chime_chord")
        haptic("light_on")
        lampWave.play()
        points(500, lampSpot)
        say("f5.lamp.lit")
    }

    function turnKnob() {
        needle = Math.min(100, needle + needleStep)
        Narrator.meter(qsTr("STROJENIE"), Math.round(needle), 100)
        updateWave()
    }

    function updateWave() {
        if (!inShipRange) {
            waveReady = true
            if (waveOn)
                loseWave()
        } else if (waveReady && !waveOn && !phonesDone) {
            waveReady = false
            catchWave()
        }
    }

    function catchWave() {
        waveOn = true
        waveTimer.restart()
        Quest.set("f5.wave")
        sound("chime_chord")
        haptic("item_get")
        points(200, knobSpot)
        say("f5.wave.caught")
    }

    function loseWave() {
        waveOn = false
        waveTimer.stop()
        sound("wood_creak")
        say("f5.wave.lost")
    }

    function phonesHit() {
        if (!waveOn || phonesDone)
            return
        waveOn = false
        waveTimer.stop()
        Quest.set("f5.headphones")
        sound("chime_chord")
        haptic("item_get")
        points(300, phonesSpot)
        say("f5.headphones")
    }

    function telegraphHit(index) {
        if (!lit || telegraphDone)
            return
        const correct = index === telegraphStep
        telegraphStep = correct ? telegraphStep + 1 : (index === 0 ? 1 : 0)
        if (!correct) {
            sound("bump")
            return
        }
        if (telegraphStep === 3) {
            Quest.set("f5.telegraph")
            sound("chime_chord")
            points(300, telegraphSpot)
            say("f5.telegraph")
            return
        }
        sound("chime_up")
        points(20, telegraphSpot)
    }

    function testArm() {
        waveOn = true
    }

    onQuestHit: function(questId) {
        if (questId === "f5.lamp")
            lampHit()
        else if (questId === "f5.knob") {
            if (lit)
                turnKnob()
        } else if (questId === "f5.headphones")
            phonesHit()
        else if (questId.startsWith("f5.tg"))
            telegraphHit(Number(questId.slice(-1)) - 1)
    }

    Connections {
        target: Quest

        function onStairsOpened(floor) {
            if (floor === radio.index) {
                radio.points(150, radio.stairsCentre)
                radio.say("f5.stairs.open")
            }
        }
    }

    Timer {
        id: needleTimer
        interval: 250
        repeat: true
        running: radio.needle > 0
        onTriggered: {
            radio.needle = Math.max(0, radio.needle - 1.5)
            radio.updateWave()
        }
    }

    Timer {
        id: waveTimer
        interval: 20000
        onTriggered: radio.loseWave()
    }

    StandupTarget {
        position: Qt.vector2d(-162, 120)
        targetWidth: 12
        targetHeight: 54
        questId: "f5.lamp"
        score: 0
        lit: radio.lit
        lightColor: radio.lampColor
        soundName: "wood_knock"
    }

    Insert {
        id: lampInsert
        symbol: "desk_lamp"
        size: 44
        cx: -142
        cy: 165
        insertState: radio.lit ? "lit" : (radio.hasMatches ? "ready" : "off")
        paintColor: radio.lampColor
        lightColor: radio.lampColor
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(-156, 120)
        along: 0.751
        tint: radio.lampColor
        wanted: radio.hasMatches && !radio.lit
    }

    LightWave {
        id: lampWave
        origin: radio.lampSpot
        durationMs: 900
        targets: [lampInsert, knobInsert, telegraphInsert, stairsInsert]
    }

    Spinner {
        pivotPosition: radio.knobSpot
        length: 34
        thickness: 6
        angularDamping: 0.2
        turnAngle: Math.PI
        score: 0
        soundName: "radio_static"
        questId: "f5.knob"
    }

    Wall {
        positionA: Qt.vector2d(12, 142)
        positionB: Qt.vector2d(12, 198)
    }

    Wall {
        positionA: Qt.vector2d(68, 142)
        positionB: Qt.vector2d(68, 198)
    }

    Wall {
        positionA: Qt.vector2d(12, 198)
        positionB: Qt.vector2d(40, 214)
    }

    Wall {
        positionA: Qt.vector2d(40, 214)
        positionB: Qt.vector2d(68, 198)
    }

    Insert {
        id: knobInsert
        symbol: "tuning_knob"
        size: 34
        cx: 92
        cy: 210
        insertState: radio.waveOn ? "lit" : (radio.lit ? "ready" : "off")
        paintColor: radio.knobColor
        lightColor: radio.knobColor
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(40, 142)
        along: 0.928
        tint: radio.knobColor
        wanted: radio.lit
    }

    KickoutHole {
        position: radio.phonesSpot
        radius: 18
        questId: "f5.headphones"
        active: !radio.phonesDone
        locked: !radio.waveOn
        soundName: "radio_beep"
        score: 0
        symbol: "headphones"
        insertSize: 56
        insertState: radio.phonesDone ? "done" : (radio.waveOn ? "lit" : (radio.lit ? "ready" : "off"))
        ejectVelocity: Qt.vector2d(-180, -260)
        onLockedTouched: radio.sayLock("f5.phones.miss")
    }

    ShotArrow {
        flipperSide: 1
        to: radio.phonesSpot
        along: 0.761
        tint: radio.phonesColor
        wanted: radio.waveOn && !radio.phonesDone
    }

    Repeater {
        model: 3

        StandupTarget {
            required property int index
            position: Qt.vector2d(-116 + 30 * index, 230)
            targetWidth: 24
            targetHeight: 12
            questId: "f5.tg" + (index + 1)
            score: 0
            lit: radio.telegraphDone || radio.telegraphStep > index
            lightColor: radio.telegraphColor
            soundName: "tick"
        }
    }

    Insert {
        id: telegraphInsert
        symbol: "telegraph_key"
        size: 40
        cx: -86
        cy: 270
        insertState: radio.telegraphDone ? "done" : (radio.lit ? "ready" : "off")
        paintColor: radio.telegraphColor
        lightColor: radio.telegraphColor
    }

    ShotArrow {
        flipperSide: -1
        to: radio.telegraphSpot
        along: 0.723
        tint: radio.telegraphColor
        wanted: radio.lit && !radio.telegraphDone
    }

    Repeater {
        model: radio.cableSpecs

        Bumper {
            required property vector2d modelData

            position: modelData
            radius: 17
            soft: true
            score: 0
            color: Theme.iron
            soundName: "spark"
        }
    }

    Decal {
        symbol: "spark_cable"
        size: 48
        cx: radio.cableCentre.x
        cy: radio.cableCentre.y
        color: Theme.imprint
        opacity: 0.6
    }

    Insert {
        id: stairsInsert
        symbol: "stairs"
        size: 42
        cx: radio.stairsCentre.x
        cy: radio.stairsCentre.y
        insertState: radio.stairsOpen ? "lit" : "off"
        lightColor: Theme.stairs
    }

    ChaseLights {
        readonly property var ends: radio.arrowEnds(-155.3, -113.3, 118.9, 24)

        start: ends.start
        end: ends.end
        count: 3
        color: Theme.stairs
        running: radio.lit && !radio.stairsOpen
        opacity: running ? 1 : 0.25
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(-161, -103)
        along: 0.97
        tint: Theme.stairs
        wanted: radio.lit && !radio.stairsOpen
    }

    Decal {
        symbol: "hatch"
        size: 38
        cx: -6
        cy: 462
        color: Theme.imprint
        opacity: 0.5
    }
}

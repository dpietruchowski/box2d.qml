import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."
import "../kit/kit.js" as Kit

Floor {
    id: ground

    index: 1
    lampPosition: Qt.point(90, 300)

    readonly property int crateNeeded: 3
    readonly property int crateHits: {
        Quest.revision
        return Quest.count("f1.crate")
    }
    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
    readonly property bool hasKey: {
        Quest.revision
        return Quest.has("item.key")
    }
    readonly property bool keyOpen: {
        Quest.revision
        return Quest.has("f1.key.open")
    }
    readonly property bool barrelsStarted: {
        Quest.revision
        return Quest.has("f1.barrels.started")
    }
    readonly property color lampColor: Theme.amber
    readonly property color barrelColor: Theme.spark
    readonly property color crateColor: Theme.warn
    readonly property var crateScores: [10, 20, 100, 5]
    readonly property int crateScore: crateScores[Math.min(crateHits, crateNeeded)]
    readonly property vector2d crateCentre: Qt.vector2d(122, -60)
    readonly property vector2d lampCentre: Qt.vector2d(90, 300)
    readonly property vector2d stairsCentre: Qt.vector2d(-135, 425)
    readonly property vector2d keyCentre: Qt.vector2d(-58.2, 171.3)
    readonly property int lockRepeatMs: 20000
    readonly property var barrelLetters: ["B", "E", "C", "A", "K", "Z"]
    readonly property var barrelSpecs: [
        { letter: "B", x: -102.3, y: 95.1 },
        { letter: "E", x: -96.4, y: 129.5 },
        { letter: "C", x: -90.4, y: 163.8 },
        { letter: "A", x: 13.1, y: 119.6 },
        { letter: "K", x: -6.4, y: 148.6 },
        { letter: "Z", x: -25.8, y: 177.6 }
    ]
    readonly property var bumperSpecs: [
        Qt.vector2d(-38, 350),
        Qt.vector2d(6, 300),
        Qt.vector2d(50, 344)
    ]
    readonly property var sparkDividers: [-60, -24, 12, 48]
    property var lockSaid: ({})
    property var sparkLit: [false, false, false]
    property int blinkLane: -1
    property bool blinkOn: false
    property int burst: 0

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

    function brokenTotal() {
        let n = 0
        for (const id of barrelLetters)
            if (Quest.has("f1.barrels." + id))
                n += 1
        return n
    }

    function barrelHit(letter, stage, at) {
        if (stage === 3) {
            if (keyOpen && !hasKey)
                sayLock("f1.key.hint")
            return
        }
        if (stage === 1) {
            Quest.set("f1.barrels.started")
            sound("wood_creak")
            points(10, at)
        } else {
            sound("wood_knock")
            points(50, at)
            say("f1.barrel.broke")
        }
        burst += 1
        burstTimer.restart()
        if (burst === 3) {
            burst = 0
            points(100, at)
            sound("thud")
            say("f1.salvo")
        }
    }

    function barrelBroke() {
        checkArm(["B", "E", "C"], "f1.arm.left", Qt.vector2d(-60, 140))
        checkArm(["A", "K", "Z"], "f1.arm.right", Qt.vector2d(0, 150))
        if (brokenTotal() === barrelLetters.length && !keyOpen)
            dropKey()
    }

    function checkArm(letters, flag, at) {
        if (Quest.has(flag))
            return
        for (const id of letters)
            if (!Quest.has("f1.barrels." + id))
                return
        Quest.set(flag)
        points(200, at)
        sound("chime_chord")
        haptic("item_get")
        say("f1.arm.done")
    }

    function dropKey() {
        Quest.set("f1.key.open")
        points(300, Qt.vector2d(-40, 160))
        sound("chime_chord")
        haptic("item_get")
        say("f1.key.drop")
    }

    function keyRolled() {
        keyPlate.reset()
        if (!keyOpen || hasKey)
            return
        Quest.give("key")
        sound("item_get")
        haptic("item_get")
        points(500, keyCentre)
        say("f1.key.found")
    }

    function crateHit() {
        const score = crateScore
        if (crateHits >= crateNeeded) {
            points(score, crateCentre)
            return
        }
        const now = Quest.add("f1.crate", 1, crateNeeded)
        if (now < crateNeeded) {
            sound("wood_creak")
            points(score, crateCentre)
            if (now === 1)
                sayLock("f1.hint.crate")
            return
        }
        points(score, crateCentre)
        say("f1.crate.open")
        Quest.give("matches")
        sound("item_get")
        haptic("item_get")
        points(500, crateCentre)
        say("f1.matches.taken")
    }

    function lightLamp() {
        Quest.use("matches")
        Quest.lightFloor(1)
        sound("chime_chord")
        haptic("light_on")
        points(500, lampCentre)
        lampWave.play()
        say("f1.lamp.lit")
    }

    function shiftSparks() {
        sparkLit = [sparkLit[2], sparkLit[0], sparkLit[1]]
        refreshSparks()
    }

    function refreshSparks() {
        const lanes = [spark0, spark1, spark2]
        for (let i = 0; i < lanes.length; ++i)
            lanes[i].lit = sparkLit[i] || (blinkLane === i && blinkOn)
    }

    function startBlink() {
        blinkLane = Math.random() < 0.5 ? 0 : 1
        blinkOn = true
        blinkTimer.restart()
        blinkTimeout.restart()
        refreshSparks()
    }

    function stopBlink() {
        blinkLane = -1
        blinkOn = false
        blinkTimer.stop()
        blinkTimeout.stop()
        refreshSparks()
    }

    function sparkRolled(index) {
        if (blinkLane === index) {
            stopBlink()
            frame.chargeKickback()
            sound("chime_chord")
            haptic("item_get")
            say("reward.skillshot")
        }
        const next = sparkLit.slice()
        next[index] = true
        if (next.every(Boolean)) {
            next.fill(false)
            points(500, Qt.vector2d(0, 408))
            sound("chime_chord")
            haptic("light_on")
            say("f1.sparks.full")
        }
        sparkLit = next
        refreshSparks()
    }

    component RubberPost: Body {
        type: Body.Static
        fixtures: [
            Fixture {
                restitution: 0.6
                shape: CircleShape {
                    radius: 5
                    fillColor: Theme.iron
                    strokeColor: Theme.paint
                    strokeWidth: 1
                }
            }
        ]
    }

    onQuestHit: function(questId) {
        if (questId !== "f1.lamp" || lit)
            return
        if (hasMatches)
            lightLamp()
        else
            sayLock("f1.lamp.dark")
    }

    Connections {
        target: Quest

        function onStairsOpened(floor) {
            if (floor === ground.index)
                ground.points(150, ground.stairsCentre)
        }
    }

    Connections {
        target: ground.frame.plunger
        ignoreUnknownSignals: true

        function onLaunched() { ground.startBlink() }
    }

    Connections {
        target: ground.frame

        function onLeftActiveChanged() {
            if (ground.frame.leftActive)
                ground.shiftSparks()
        }

        function onRightActiveChanged() {
            if (ground.frame.rightActive)
                ground.shiftSparks()
        }
    }

    Timer {
        id: blinkTimer
        interval: 250
        repeat: true
        onTriggered: {
            ground.blinkOn = !ground.blinkOn
            ground.refreshSparks()
        }
    }

    Timer {
        id: blinkTimeout
        interval: 4000
        onTriggered: ground.stopBlink()
    }

    Timer {
        id: burstTimer
        interval: 2500
        onTriggered: ground.burst = 0
    }

    Timer {
        id: orbitCooldown
        interval: 1500
    }

    Repeater {
        model: ground.barrelSpecs

        BreakableBarrel {
            required property var modelData

            position: Qt.vector2d(modelData.x, modelData.y)
            letter: modelData.letter
            questId: "f1.barrel." + modelData.letter
            persistId: "f1.barrels." + modelData.letter
            onHit: (stage, at) => ground.barrelHit(letter, stage, at)
            onBroken: ground.barrelBroke()
        }
    }

    Wall {
        positionA: Qt.vector2d(-103.9, 184.1)
        positionB: Qt.vector2d(-21.7, 201.5)
        thickness: 4
    }

    Insert {
        id: barrelInsert
        symbol: "barrel"
        size: 48
        cx: -49.9
        cy: 132.2
        insertState: ground.keyOpen ? "lit" : "off"
        lightColor: ground.barrelColor
    }

    ShotArrow {
        flipperSide: 1
        to: Qt.vector2d(-42, 95)
        along: 0.92
        tint: ground.barrelColor
        wanted: ground.barrelsStarted && !ground.hasKey
    }

    Insert {
        symbol: "key"
        size: 34
        cx: ground.keyCentre.x
        cy: ground.keyCentre.y
        insertState: ground.hasKey ? "done" : (ground.keyOpen ? "lit" : "off")
        lightColor: ground.barrelColor
    }

    Rollover {
        id: keyPlate
        position: ground.keyCentre
        radius: 14
        score: 0
        soundName: "tick"
        questId: "f1.key"
        onRolled: ground.keyRolled()
    }

    StandupTarget {
        position: Qt.vector2d(103, -60)
        angle: Math.PI / 2
        targetWidth: 42
        targetHeight: 10
        lightColor: ground.crateColor
        latchLight: true
        soundName: "wood_knock"
        questId: "f1.crate"
        score: ground.crateScore
        onStruck: ground.crateHit()
    }

    Insert {
        id: crateInsert
        symbol: "crate"
        size: 62
        cx: ground.crateCentre.x
        cy: ground.crateCentre.y
        insertState: ground.crateHits >= ground.crateNeeded ? "done" : "lit"
        lightColor: ground.crateColor
    }

    Insert {
        visible: ground.crateHits >= ground.crateNeeded
        symbol: "matches"
        size: 22
        cx: ground.crateCentre.x
        cy: ground.crateCentre.y - 14
        insertState: "lit"
        lightColor: ground.lampColor
    }

    ProgressDots {
        n: ground.crateNeeded
        count: Math.min(ground.crateHits, ground.crateNeeded)
        color: ground.crateColor
        x: ground.crateCentre.x - width / 2
        y: -18 - height / 2
    }

    ShotArrow {
        flipperSide: 1
        to: ground.crateCentre
        along: 0.73
        tint: ground.crateColor
        wanted: ground.crateHits < ground.crateNeeded
    }

    KickoutHole {
        position: ground.lampCentre
        radius: 22
        questId: "f1.lamp"
        holdWhile: Narrator.beatActive
        ejectVelocity: Qt.vector2d(-170, -880)
    }

    Insert {
        id: lampInsert
        symbol: "lamp"
        size: 53
        cx: ground.lampCentre.x
        cy: ground.lampCentre.y
        insertState: ground.lit ? "lit" : (ground.hasMatches ? "ready" : "off")
        paintColor: ground.lampColor
        lightColor: ground.lampColor
    }

    ChaseLights {
        readonly property var ends: ground.arrowEnds(79.8, 180.4, 85.1, 24)

        start: ends.start
        end: ends.end
        count: 3
        color: ground.lampColor
        running: ground.hasMatches && !ground.lit
        opacity: running ? 1 : 0.25
    }

    LightWave {
        id: lampWave
        origin: ground.lampCentre
        durationMs: 900
        targets: [lampInsert, crateInsert, doorInsert, barrelInsert, stairsInsert]
    }

    Insert {
        id: doorInsert
        symbol: "door"
        size: 76
        cx: 138
        cy: 230
        insertState: "off"
        lightColor: ground.lampColor
    }

    Insert {
        id: stairsInsert
        symbol: "stairs"
        size: 42
        cx: ground.stairsCentre.x
        cy: ground.stairsCentre.y
        insertState: ground.stairsOpen ? "lit" : "off"
        lightColor: Theme.stairs
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(-193, -45)
        along: 0.83
        tint: Theme.stairs
        wanted: ground.stairsOpen
    }

    Body {
        type: Body.Static
        position: Qt.vector2d(-90, 483)
        fixtures: [
            Fixture {
                sensor: true
                shape: BoxShape {
                    width: 64
                    height: 8
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => {
            if (!Kit.isBall(other.body) || ground.stairsOpen || orbitCooldown.running)
                return
            orbitCooldown.restart()
            ground.points(25, Qt.vector2d(-90, 483))
            ground.sound("chime_up")
            ground.sayLock("f1.orbit.closed")
        }
    }

    Insert {
        symbol: "hatch"
        size: 38
        cx: -6
        cy: 462
        insertState: "off"
    }

    Repeater {
        model: ground.sparkDividers

        Item {
            id: divider

            required property real modelData

            Wall {
                positionA: Qt.vector2d(divider.modelData, 392)
                positionB: Qt.vector2d(divider.modelData, 424)
                thickness: 4
            }

            RubberPost {
                position: Qt.vector2d(divider.modelData, 426)
            }
        }
    }

    Rollover {
        id: spark0
        position: Qt.vector2d(-42, 408)
        score: 25
        soundName: "tick"
        onRolled: ground.sparkRolled(0)
    }

    Rollover {
        id: spark1
        position: Qt.vector2d(-6, 408)
        score: 25
        soundName: "tick"
        onRolled: ground.sparkRolled(1)
    }

    Rollover {
        id: spark2
        position: Qt.vector2d(30, 408)
        score: 25
        soundName: "tick"
        onRolled: ground.sparkRolled(2)
    }

    Repeater {
        model: ground.bumperSpecs

        Bumper {
            required property vector2d modelData

            position: modelData
            radius: 17
            soft: true
            score: 10
            soundName: "bell_small"
        }
    }

    Wall {
        positionA: Qt.vector2d(122, 186)
        positionB: Qt.vector2d(148, 168)
        thickness: 4
    }

    Spinner {
        pivotPosition: Qt.vector2d(138, 230)
        length: 40
        score: 10
        soundName: "wood_creak"
    }
}

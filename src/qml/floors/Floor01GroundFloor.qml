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
    lampPosition: Qt.point(130, 190)

    readonly property int crateNeeded: 3
    readonly property int crateHits: {
        Quest.revision
        return Quest.count("f1.crate")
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
    readonly property vector2d crateCentre: Qt.vector2d(176, 30)
    readonly property vector2d crateFace: Qt.vector2d(146, 30)
    readonly property vector2d crateBox: Qt.vector2d(176, 28)
    readonly property vector2d lampCentre: Qt.vector2d(130, 190)
    readonly property vector2d keyCentre: Qt.vector2d(-68, 60)
    readonly property real letterGap: 28
    readonly property var barrelLetters: ["B", "E", "C", "A", "K", "Z"]
    readonly property var barrelSpecs: [
        { letter: "B", x: -112, y: -16 },
        { letter: "E", x: -106, y: 18 },
        { letter: "C", x: -100, y: 53 },
        { letter: "A", x: -6, y: 9 },
        { letter: "K", x: -16, y: 38 },
        { letter: "Z", x: -36, y: 67 }
    ]
    readonly property var bumperSpecs: [
        Qt.vector2d(-60, 165),
        Qt.vector2d(20, 135),
        Qt.vector2d(-148, 105),
        Qt.vector2d(-135, 185)
    ]
    readonly property var sparkDividers: [-54, 54]
    property var sparkLit: [false, false, false]
    property int blinkLane: -1
    property bool blinkOn: false
    property int burst: 0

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
        checkArm(["B", "E", "C"], "f1.arm.left", Qt.vector2d(-106, 18))
        checkArm(["A", "K", "Z"], "f1.arm.right", Qt.vector2d(-18, 38))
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
        points(300, keyCentre)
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
            points(500, Qt.vector2d(0, 268))
            sound("chime_chord")
            haptic("light_on")
            say("f1.sparks.full")
        }
        sparkLit = next
        refreshSparks()
    }

    onQuestHit: function(questId) {
        if (questId !== "f1.lamp" || lit)
            return
        if (lampGoal.ready)
            lightLamp()
        else
            lampGoal.sayLock()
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

    SimTimer {
        id: blinkTimer
        interval: 250
        repeat: true
        onTriggered: {
            ground.blinkOn = !ground.blinkOn
            ground.refreshSparks()
        }
    }

    SimTimer {
        id: blinkTimeout
        interval: 4000
        onTriggered: ground.stopBlink()
    }

    SimTimer {
        id: burstTimer
        interval: 2500
        onTriggered: ground.burst = 0
    }

    SimTimer {
        id: orbitCooldown
        interval: 1500
    }

    Repeater {
        model: ground.barrelSpecs

        BreakableBarrel {
            required property var modelData

            position: Qt.vector2d(modelData.x, modelData.y)
            letter: modelData.letter
            letterOffset: Qt.vector2d(modelData.x < -50 ? -ground.letterGap : ground.letterGap, 0)
            questId: "f1.barrel." + modelData.letter
            persistId: "f1.barrels." + modelData.letter
            onHit: (stage, at) => ground.barrelHit(letter, stage, at)
            onBroken: ground.barrelBroke()
        }
    }

    Insert {
        id: barrelInsert
        symbol: "barrel"
        size: 48
        cx: -60
        cy: 15
        insertState: ground.keyOpen ? "lit" : "off"
        lightColor: ground.barrelColor
    }

    ShotArrow {
        flipperSide: 1
        to: Qt.vector2d(-60, -5)
        along: 0.78
        tint: ground.barrelColor
        wanted: ground.barrelsStarted && !ground.hasKey
    }

    Objective {
        step: "f1.key"
        symbol: "key"
        size: 34
        at: ground.keyCentre
        owners: [keyPlate]
        color: ground.barrelColor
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
        id: crateTarget
        position: ground.crateBox
        targetWidth: 64
        targetHeight: 52
        ridged: false
        lightColor: ground.crateColor
        bodyColor: Theme.clear
        edgeColor: Theme.clear
        soundName: "wood_knock"
        questId: "f1.crate"
        score: ground.crateScore
        onStruck: ground.crateHit()
    }

    Objective {
        id: crateGoal
        step: "f1.crate"
        symbol: "crate"
        size: 56
        at: ground.crateCentre
        owners: [crateTarget]
        aim: ground.crateFace
        color: ground.crateColor
        arrowSide: 1
        along: 0.73
    }

    Insert {
        visible: ground.crateHits >= ground.crateNeeded
        symbol: "matches"
        size: 22
        cx: ground.crateCentre.x
        cy: ground.crateCentre.y - 66
        insertState: "lit"
        lightColor: ground.lampColor
    }

    ProgressDots {
        n: ground.crateNeeded
        count: Math.min(ground.crateHits, ground.crateNeeded)
        color: ground.crateColor
        x: ground.crateCentre.x - width / 2
        y: ground.crateCentre.y - 42 - height / 2
    }

    Wall {
        positionA: Qt.vector2d(150, 72)
        positionB: Qt.vector2d(210, 94)
        thickness: 4
    }

    KickoutHole {
        id: lampHole
        position: ground.lampCentre
        radius: 22
        questId: "f1.lamp"
        locked: !lampGoal.ready
        holdWhile: Narrator.beatActive
        onLockedTouched: lampGoal.sayLock()
        ejectVelocity: Qt.vector2d(-310, -815)
    }

    Objective {
        id: lampGoal
        step: "f1.lamp"
        symbol: "lamp"
        size: 48
        at: ground.lampCentre
        owners: [lampHole]
        aim: ground.lampCentre
        color: ground.lampColor
        arrowSide: 1
        along: 0.85
        lockText: "f1.lamp.dark"
    }

    LightWave {
        id: lampWave
        origin: ground.lampCentre
        durationMs: 900
        targets: [lampGoal.insert, crateGoal.insert, barrelInsert]
    }

    Body {
        type: Body.Static
        position: Qt.vector2d(-90, 343)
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
            ground.points(25, Qt.vector2d(-90, 343))
            ground.sound("chime_up")
            ground.sayLock("f1.orbit.closed")
        }
    }

    Repeater {
        model: ground.sparkDividers

        Item {
            id: divider

            required property real modelData

            Wall {
                positionA: Qt.vector2d(divider.modelData, 254.9)
                positionB: Qt.vector2d(divider.modelData, 284)
                thickness: 4
            }

            RubberPost {
                position: Qt.vector2d(divider.modelData, 286)
            }
        }
    }

    Rollover {
        id: spark0
        position: Qt.vector2d(-36, 268)
        score: 25
        soundName: "tick"
        onRolled: ground.sparkRolled(0)
    }

    Rollover {
        id: spark1
        position: Qt.vector2d(0, 268)
        score: 25
        soundName: "tick"
        onRolled: ground.sparkRolled(1)
    }

    Rollover {
        id: spark2
        position: Qt.vector2d(36, 268)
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
}

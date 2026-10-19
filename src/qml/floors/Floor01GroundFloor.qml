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
    readonly property bool hasKey: {
        Quest.revision
        return Quest.has("item.key")
    }
    readonly property bool keyOpen: {
        Quest.revision
        return Quest.has("f1.key.open")
    }
    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
    readonly property bool crateOpen: {
        Quest.revision
        return Quest.count("f1.crate") >= crateNeeded
    }
    readonly property int barrelNeeded: 6
    readonly property int barrelHits: {
        Quest.revision
        return Quest.count("f1.barrel")
    }
    readonly property color lampColor: Theme.amber
    readonly property color barrelColor: Theme.spark
    readonly property color crateColor: Theme.warn
    readonly property var crateScores: [10, 20, 100]
    readonly property vector2d crateCentre: Qt.vector2d(130, 30)
    readonly property vector2d crateFace: Qt.vector2d(130, -12)
    readonly property vector2d lampCentre: Qt.vector2d(130, 190)
    readonly property vector2d barrelCentre: Qt.vector2d(-62, 28)
    readonly property vector2d keyCentre: Qt.vector2d(-62, 28)
    readonly property vector2d matchesCentre: Qt.vector2d(130, 30)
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

    function barrelStruck(count, at) {
        points(50, at)
        burst += 1
        burstTimer.restart()
        if (burst === 3) {
            burst = 0
            points(100, at)
            if (count % 3 !== 0)
                say("f1.salvo")
        }
    }

    function barrelCracked() {
        points(200, barrelCentre)
        say("f1.barrel.broke")
    }

    function dropKey() {
        if (keyOpen)
            return
        Quest.set("f1.key.open")
        points(300, keyCentre)
        sound("chime_chord")
        haptic("item_get")
        say("f1.key.drop")
    }

    function keyCollected() {
        if (!keyOpen || hasKey)
            return
        Quest.give("key")
        sound("item_get")
        haptic("item_get")
        points(500, keyCentre)
        say("f1.key.found")
    }

    function crateStruck(count) {
        points(crateScores[Math.max(0, count - 1)], crateCentre)
        if (count === 1)
            sayLock("f1.hint.crate")
    }

    function crateOpened() {
        points(300, crateCentre)
        sound("chime_chord")
        say("f1.crate.open")
    }

    function matchesCollected() {
        if (!crateOpen || hasMatches)
            return
        Quest.give("matches")
        sound("item_get")
        haptic("item_get")
        points(500, matchesCentre)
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

    PropArt {
        z: Theme.zArt
        position: Qt.vector2d(0, -150)
        artWidth: 250
        artHeight: 156
        image: "f1_rug"
        opacity: 0.42
    }

    TableProp {
        id: barrel
        position: ground.barrelCentre
        artWidth: 85
        artHeight: 105
        art: ["barrel", "barrel_cracked", "barrel_broken"]
        stageAt: [3, ground.barrelNeeded]
        parts: [{ points: [[-20.2, 44.6], [20.2, 44.6], [31, 21.4], [31, -21.4], [20.2, -44.6], [-20.2, -44.6], [-31, -21.4], [-31, 21.4]] }]
        kickSpeed: 600
        vanishes: true
        questId: "f1.barrel"
        counter: "f1.barrel"
        needed: ground.barrelNeeded
        lampCentre: Qt.vector2d(0, -artHeight / 2 - 9)
        lampSize: 10
        lampSpacing: 13
        lightColor: ground.barrelColor
        onStruck: (count, at) => ground.barrelStruck(count, at)
        onStageReached: stage => {
            if (stage === 1)
                ground.barrelCracked()
        }
        onCompleted: ground.dropKey()
    }

    ShotArrow {
        flipperSide: 1
        to: Qt.vector2d(ground.barrelCentre.x, ground.barrelCentre.y - 38)
        along: 0.78
        tint: ground.barrelColor
        wanted: ground.barrelHits > 0 && !ground.hasKey
    }

    PropPickup {
        id: keyPickup
        position: ground.keyCentre
        artWidth: 92
        artHeight: 51
        radius: 30
        image: "f1_key"
        lightColor: ground.barrelColor
        present: ground.keyOpen && !ground.hasKey
        questId: "f1.key"
        onCollected: ground.keyCollected()
    }

    TableProp {
        id: crate
        position: ground.crateCentre
        artWidth: 94
        artHeight: 88
        art: ["f1_crate", "f1_crate_1", "f1_crate_2", "f1_crate_open"]
        stageAt: [1, 2, ground.crateNeeded]
        parts: [{ points: [[-35, 39.5], [0, 43], [35, 39.5], [45.4, 20.5], [45.4, -42.4], [-45.4, -42.4], [-45.4, 20.5]] }]
        questId: "f1.crate"
        counter: "f1.crate"
        needed: ground.crateNeeded
        vanishes: true
        showLamps: false
        lightColor: ground.crateColor
        onStruck: count => ground.crateStruck(count)
        onCompleted: ground.crateOpened()
    }

    PropPickup {
        id: matchesPickup
        position: ground.matchesCentre
        artWidth: 83
        artHeight: 58
        radius: 30
        image: "f1_matches"
        lightColor: ground.crateColor
        present: ground.crateOpen && !ground.hasMatches
        questId: "f1.matches"
        onCollected: ground.matchesCollected()
    }

    Objective {
        id: crateGoal
        step: "f1.crate"
        at: ground.crateCentre
        aim: ground.crateFace
        color: ground.crateColor
        arrowSide: 1
        along: 0.73
    }

    PropInlet {
        id: lamp
        position: ground.lampCentre
        artWidth: 80
        artHeight: 104
        art: ["f1_lamp_dark", "f1_lamp_lit"]
        stageAt: [1]
        parts: [
            { points: [[-26, -16], [26, -16], [30, 8], [24, 28], [0, 50], [-24, 28], [-30, 8]] },
            { points: [[-30, -16], [-22, -16], [-22, -52], [-36, -52], [-36, -40]] },
            { points: [[22, -16], [30, -16], [36, -40], [36, -52], [22, -52]] }
        ]
        closedParts: [{ points: [[-22, -38], [22, -38], [22, -52], [-22, -52]] }]
        mouth: Qt.vector2d(0, -34)
        mouthRadius: 20
        questId: "f1.lamp"
        external: ground.lit ? 1 : 0
        showLamps: false
        active: {
            Quest.revision
            return Quest.has("item.matches")
        }
        holdWhile: Narrator.beatActive
        ejectVelocity: Qt.vector2d(-310, -815)
        lightColor: ground.lampColor
        onBlocked: if (!ground.lit) lampGoal.sayLock()
        onKnocked: if (!ground.lit) lampGoal.sayLock()
    }

    Objective {
        id: lampGoal
        step: "f1.lamp"
        at: ground.lampCentre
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
        targets: [lamp, crate]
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
            radius: 22
            soft: true
            score: 10
            image: "bumper_rope"
            soundName: "bell_small"
        }
    }
}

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

    readonly property int drawersNeeded: 3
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
    readonly property int drawersShut: {
        Quest.revision
        return Quest.count("f1.drawers")
    }
    readonly property int barrelNeeded: 6
    readonly property int barrelHits: {
        Quest.revision
        return Quest.count("f1.barrel")
    }
    readonly property color lampColor: Theme.amber
    readonly property color barrelColor: Theme.spark
    readonly property color drawerColor: Theme.warn
    readonly property vector2d dresserCentre: Qt.vector2d(28, 38)
    readonly property real drawerY: -4
    readonly property vector2d drawerFace: Qt.vector2d(dresserCentre.x, drawerY - 6)
    readonly property real drawerSpacing: 29
    readonly property vector2d lampCentre: Qt.vector2d(130, 190)
    readonly property vector2d barrelCentre: Qt.vector2d(-92, 28)
    readonly property vector2d keyCentre: barrelCentre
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

    function drawerShut(index) {
        const count = Quest.add("f1.drawers", 1, drawersNeeded)
        drawerArt.itemAt(index).hit(drawerArt.itemAt(index).position)
        if (count === 1)
            say("f1.drawer.empty")
        else if (count === 2)
            say("f1.drawer.empty2")
    }

    function matchesFound() {
        if (hasMatches)
            return
        Quest.give("matches")
        sound("chime_chord")
        haptic("item_get")
        points(500, dresserCentre)
        say("f1.matches.taken")
    }

    function drawerOpen(index) {
        Quest.revision
        return !Quest.has("f1.drawer." + index) && drawersShut < drawersNeeded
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
        along: 0.885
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
        id: dresser
        position: ground.dresserCentre
        artWidth: 92
        artHeight: 72
        art: ["f1_dresser"]
        parts: [{ points: [[-46, -36], [46, -36], [46, 24], [0, 36], [-46, 24]] }]
        breaks: false
        showLamps: false
        lightColor: ground.drawerColor
    }

    Repeater {
        id: drawerArt
        model: ground.drawersNeeded

        PropArt {
            required property int index
            readonly property bool open: ground.drawerOpen(index)

            position: Qt.vector2d(ground.dresserCentre.x + (index - 1) * ground.drawerSpacing, open ? ground.drawerY + 6 : ground.drawerY + 12)
            artWidth: 26
            artHeight: open ? 24 : 12
            image: open ? "f1_drawer_open" : "f1_drawer_shut"
            lightColor: ground.drawerColor
        }
    }

    TargetBank {
        id: drawers
        position: Qt.vector2d(ground.dresserCentre.x, ground.drawerY)
        spacing: ground.drawerSpacing
        letters: "SZU"
        persistPrefix: "f1.drawer"
        questPrefix: "f1.drawer"
        inserts: false
        drawTargets: false
        targetWidth: 26
        targetHeight: 12
        score: 100
        lightColor: ground.drawerColor
        onTargetDown: index => ground.drawerShut(index)
        onCompleted: ground.matchesFound()
    }

    QtObject {
        id: drawerProxy

        readonly property vector2d position: {
            for (let i = 0; i < ground.drawersNeeded; ++i)
                if (ground.drawerOpen(i))
                    return Qt.vector2d(ground.dresserCentre.x + (i - 1) * ground.drawerSpacing, ground.drawerY)
            return ground.drawerFace
        }

        function simulateHit() {
            for (let i = 0; i < ground.drawersNeeded; ++i)
                if (ground.drawerOpen(i)) {
                    drawers.knock(i)
                    return
                }
            if (ground.drawersShut >= ground.drawersNeeded)
                ground.matchesFound()
        }
    }

    Component.onCompleted: register("f1.drawers", drawerProxy)

    Objective {
        id: drawerGoal
        step: "f1.drawers"
        at: ground.dresserCentre
        aim: ground.drawerFace
        color: ground.drawerColor
        arrowSide: 1
        along: 0.92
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
        targets: [lamp, dresser]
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

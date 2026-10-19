import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../kit/kit.js" as Kit
import "../game"
import ".."

Floor {
    id: lantern

    index: 10
    lampPosition: Qt.point(-70, 120)

    readonly property int shipNeeded: 6
    readonly property int shipHits: {
        Quest.revision
        return Quest.count("f10.ship")
    }
    readonly property bool calmNight: {
        Quest.revision
        return Quest.finaleDone
    }
    readonly property bool telegraph: {
        Quest.revision
        return Quest.has("f5.telegraph")
    }
    readonly property bool hasKerosene: {
        Quest.revision
        return Quest.has("f10.kerosene")
    }
    readonly property bool hasWick: {
        Quest.revision
        return Quest.has("f10.wick")
    }
    readonly property bool lampArmed: hasKerosene && hasWick
    readonly property vector2d lampSpot: Qt.vector2d(-70, 120)
    readonly property vector2d tankSpot: Qt.vector2d(68, 45)
    readonly property vector2d wickSpot: Qt.vector2d(-135, -6.8)
    readonly property vector2d shipPath: Qt.vector2d(-92, 230)
    readonly property bool shipLit: lit && !sailingAway && shipLoader.item !== null
                                    && beam.covers(shipLoader.item.position)
    readonly property bool finaleReady: lit && !calmNight && !sailingAway && shipHits < shipNeeded
    readonly property vector2d multiballPoint: lampSpot
    readonly property int multiballSaveMs: 20000
    readonly property int shipScoreFactor: telegraph ? 2 : 1
    readonly property int bonusCooldownMs: 300
    readonly property int contactSpeed: 60
    property real bonusAt: 0
    readonly property var smallFlipper: ({ name: "small", side: 1, pivot: Qt.vector2d(-166, 53.3), length: 52,
                                           lower: -0.384, upper: 0.489 })
    readonly property var extraFlippers: [smallFlipper]
    property bool igniting: false
    property bool sailingAway: false
    property bool shipForced: false
    property vector2d sailFrom: shipPath

    signal finaleRequested()
    signal rescued()

    function ignite() {
        Quest.lightFloor(10)
        sound("match_strike")
        sound("chime_chord")
        haptic("light_on")
        points(1000, lampSpot)
        igniting = true
        ignition.restart()
        finaleRequested()
        say("f10.lamp.lit")
    }

    function multiballStarted() {
        sound("chime_chord")
        haptic("item_get")
        points(500, multiballPoint)
        say("f10.multiball.20")
    }

    function multiballSaveEnded() {
        sound("chime", 0.5)
        say("f10.multiball.end")
    }

    function beamBonus(pos) {
        if (!lit || igniting || !beam.covers(pos))
            return false
        const now = SimClock.now
        if (now - bonusAt < bonusCooldownMs)
            return false
        bonusAt = now
        sound("chime")
        haptic("hit")
        points(100, pos)
        say("f10.bonus")
        return true
    }

    function shipStruck(simulated) {
        shipForced = simulated
        reportHit("f10.ship")
        shipForced = false
    }

    function shipPosition() {
        return shipLoader.item ? shipLoader.item.position : shipPath
    }

    function rescue() {
        sailFrom = shipPosition()
        sailingAway = true
        sound("siren")
        rescueShow.restart()
        rescued()
        say("f10.rescue")
    }

    onQuestHit: function(questId) {
        if (questId === "f10.tank") {
            if (hasKerosene)
                return
            if (tankGoal.ready) {
                Quest.set("f10.kerosene")
                Quest.use("kerosene")
                sound("chime")
                haptic("item_get")
                points(200, tankSpot)
                say("f10.kerosene")
            } else {
                sound("hit")
                haptic("hit")
                tankGoal.sayLock()
            }
        } else if (questId === "f10.wick") {
            if (hasWick)
                return
            if (wickGoal.ready) {
                Quest.set("f10.wick")
                Quest.use("wick")
                sound("chime_up")
                haptic("item_get")
                points(200, wickSpot)
                say("f10.wick")
            } else {
                sound("hit")
                haptic("hit")
                wickGoal.sayLock()
            }
        } else if (questId === "f10.lamp") {
            if (lit)
                return
            if (!lampGoal.ready) {
                sound("hit")
                haptic("hit")
                lampGoal.sayLock()
                return
            }
            ignite()
        } else if (questId === "f10.ship") {
            if (!lit || sailingAway)
                return
            if (!shipForced && !shipLit) {
                sound("hit", 0.5)
                return
            }
            const hits = Quest.add("f10.ship", 1, shipNeeded)
            haptic("hit")
            if (hits >= shipNeeded) {
                points(5000 * shipScoreFactor, shipPosition())
                rescue()
                return
            }
            points(200 * hits * shipScoreFactor, shipPosition())
            sound("chime_up")
            say("f10.ship." + hits)
        }
    }

    Component.onCompleted: register("f10.ship", shipProxy)

    QtObject {
        id: shipProxy

        function simulateHit() { lantern.shipStruck(true) }
    }

    Objective {
        id: tankGoal
        step: "f10.kerosene"
        symbol: "kerosene"
        size: 58
        at: Qt.vector2d(lantern.tankSpot.x + 2.4, lantern.tankSpot.y + 8)
        owners: [tankHole]
        color: Theme.sea
        arrowSide: -1
        aim: lantern.tankSpot
        along: 0.62
        lockText: "f10.lock.tank"
    }

    Objective {
        id: wickGoal
        step: "f10.wick"
        symbol: "wick"
        size: 48
        at: Qt.vector2d(lantern.wickSpot.x + 8, lantern.wickSpot.y + 2)
        owners: [wickHole]
        discSide: -1
        color: Theme.warn
        arrowSide: 1
        aim: lantern.wickSpot
        along: 0.863
        lockText: "f10.lock.wick"
    }

    Objective {
        id: lampGoal
        step: "f10.lamp"
        symbol: "great_lamp"
        size: 48
        at: Qt.vector2d(lantern.lampSpot.x, lantern.lampSpot.y - 5.25)
        owners: [lampHole]
        color: Theme.amber
        arrowSide: -1
        aim: lantern.lampSpot
        along: 0.606
        lockText: lantern.lampArmed ? "f10.lock.lamp" : "f10.lamp.cold"
    }

    KickoutHole {
        id: tankHole
        position: lantern.tankSpot
        radius: 18
        questId: "f10.tank"
        score: 0
        ejectVelocity: Qt.vector2d(-150, -240)
    }

    KickoutHole {
        id: wickHole
        position: lantern.wickSpot
        radius: 18
        questId: "f10.wick"
        score: 0
        ejectVelocity: Qt.vector2d(150, -240)
    }

    KickoutHole {
        id: lampHole
        position: lantern.lampSpot
        radius: 22
        questId: "f10.lamp"
        holdWhile: lantern.igniting
        score: 0
        ejectVelocity: Qt.vector2d(120, -260)
    }

    Beam {
        id: beam
        origin: lantern.lampSpot
        length: 200
        width: 0.45
        angle: 1.85
        angularSpeed: 0.6
        sweepFrom: 1.45
        sweepTo: 2.0
        rotating: lantern.lit
        visible: lantern.lit && !lantern.igniting
    }

    Flipper {
        side: lantern.smallFlipper.side
        pivotPosition: lantern.smallFlipper.pivot
        flipperLength: lantern.smallFlipper.length
        flipperHeight: 12
        lowerAngle: lantern.smallFlipper.lower
        upperAngle: lantern.smallFlipper.upper
        motorSpeed: lantern.frame.leftActive ? 30 : -15

        onBeginContact: (own, other) => {
            if (Kit.isBall(other.body) && Kit.speed(other.body) >= lantern.contactSpeed)
                lantern.sound("hit", 0.5)
        }
    }

    Repeater {
        model: [Qt.vector2d(-152, 255), Qt.vector2d(-32, 255), Qt.vector2d(-152, 214), Qt.vector2d(-32, 214)]

        Body {
            required property vector2d modelData
            type: Body.Static
            position: modelData
            fixtures: [
                Fixture {
                    restitution: 0.4
                    shape: CircleShape {
                        radius: 9
                        fillColor: Theme.iron
                        strokeColor: Theme.paint
                        strokeWidth: 1
                    }
                }
            ]

            Rectangle {
                id: glint
                x: -12
                y: -12
                width: 24
                height: 24
                radius: 12
                color: Theme.amber
                opacity: 0
            }

            SequentialAnimation {
                id: flash
                NumberAnimation { target: glint; property: "opacity"; to: 0.8; duration: 40 }
                NumberAnimation { target: glint; property: "opacity"; to: 0; duration: 220; easing.type: Easing.OutQuad }
            }

            onBeginContact: (own, other) => {
                if (Kit.isBall(other.body) && Kit.speed(other.body) >= lantern.contactSpeed && lantern.beamBonus(modelData))
                    flash.restart()
            }
        }
    }

    ShotArrow {
        origin: Qt.vector2d(-128, 62.2)
        to: lantern.shipPath
        along: 0.5
        tint: Theme.amber
        wanted: lantern.shipLit
    }

    ProgressDots {
        n: lantern.shipNeeded
        count: lantern.shipHits
        color: Theme.amber
        x: -92 - width / 2
        y: 295 - height / 2
    }

    Loader {
        id: shipLoader
        active: !lantern.sailingAway
        sourceComponent: Mover {
            from: Qt.vector2d(-112, 230)
            to: Qt.vector2d(-72, 230)
            speed: lantern.lit ? 70 : 35
            bodyWidth: 34
            bodyHeight: 16
            symbol: "ship"
            symbolSize: 40
            soundName: "wood_knock"
            onStruck: lantern.shipStruck(false)

            LightPool {
                x: -radius
                y: -radius
                radius: 40
                color: Theme.amber
                strength: 0.6
                visible: lantern.telegraph && lantern.lit && !lantern.calmNight
                opacity: answer.on ? 1 : 0
            }
        }
    }

    SimTimer {
        id: answer
        property bool on: false
        interval: 450
        repeat: true
        running: lantern.telegraph && lantern.lit && !lantern.calmNight
        onTriggered: on = !on
    }

    Loader {
        id: sailingLoader
        active: lantern.sailingAway
        x: lantern.sailFrom.x
        y: lantern.sailFrom.y
        sourceComponent: Item {
            LightPool {
                x: -radius
                y: -radius
                radius: 60
                color: Theme.amber
                strength: 0.5
            }

            Decal {
                symbol: "ship"
                size: 56
                cx: 0
                cy: -73.3
                color: Theme.imprint
            }
        }
    }

    LightWave {
        id: wave
        origin: lantern.lampSpot
        targets: [lampGoal.insert, tankGoal.insert, wickGoal.insert]
    }

    Rectangle {
        id: blackout
        x: Theme.fieldLeft
        y: Theme.fieldBottom
        width: Theme.fieldWidth
        height: Theme.fieldHeight
        color: Theme.night
        opacity: 0
    }

    Rectangle {
        id: flare
        x: Theme.fieldLeft
        y: Theme.fieldBottom
        width: Theme.fieldWidth
        height: Theme.fieldHeight
        color: Theme.amber
        opacity: 0
    }

    SequentialAnimation {
        id: ignition

        ScriptAction {
            script: {
                GameHaptics.pattern(["tick", "tick", "tick", "hit", "hit", "hit", "launch", "finale"], 140)
            }
        }
        NumberAnimation { target: blackout; property: "opacity"; to: 0.92; duration: 200 }
        PauseAnimation { duration: 800 }
        ScriptAction {
            script: {
                lantern.sound("flame_whoosh")
                wave.play()
            }
        }
        ParallelAnimation {
            NumberAnimation { target: blackout; property: "opacity"; to: 0; duration: 600 }
            SequentialAnimation {
                NumberAnimation { target: flare; property: "opacity"; to: 0.75; duration: 150 }
                NumberAnimation { target: flare; property: "opacity"; to: 0; duration: 900; easing.type: Easing.InQuad }
            }
        }
        ScriptAction {
            script: {
                lantern.igniting = false
            }
        }
    }

    SequentialAnimation {
        id: rescueShow

        ScriptAction {
            script: {
                GameHaptics.pattern(["hit", "launch", "item_get", "light_on", "finale"], 220)
                wave.play()
            }
        }
        ParallelAnimation {
            NumberAnimation { target: sailingLoader; property: "y"; to: 520; duration: 4000; easing.type: Easing.InQuad }
            SequentialAnimation {
                loops: 3
                NumberAnimation { target: flare; property: "opacity"; to: 0.5; duration: 160 }
                NumberAnimation { target: flare; property: "opacity"; to: 0; duration: 500 }
                ScriptAction { script: lantern.sound("chime_chord") }
            }
        }
    }
}

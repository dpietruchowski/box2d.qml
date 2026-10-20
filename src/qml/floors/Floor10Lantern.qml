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
    lampPosition: Qt.point(lampSpot.x, lampSpot.y)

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
    readonly property int keroseneNeeded: 2
    readonly property int keroseneLevel: {
        Quest.revision
        return Quest.count("f10.kerosene")
    }
    readonly property bool hasKerosene: keroseneLevel >= keroseneNeeded
    readonly property bool hasWick: {
        Quest.revision
        return Quest.has("f10.wick")
    }
    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
    readonly property bool lampArmed: hasKerosene && hasWick
    readonly property bool lampReady: lampArmed && hasMatches
    readonly property vector2d lampSpot: Qt.vector2d(-62, 120)
    readonly property vector2d tankSpot: Qt.vector2d(68, 45)
    readonly property vector2d wickSpot: Qt.vector2d(-86, -22)
    readonly property var fuelPipe: [Qt.vector2d(42, 30), Qt.vector2d(4, 30), Qt.vector2d(-24, 75)]
    readonly property var wickPipe: [Qt.vector2d(-66, -22), Qt.vector2d(-34, -8), Qt.vector2d(-34, 75)]
    readonly property real pipeWidth: 9
    readonly property color pipeEdge: Qt.darker(Theme.brass, 1.9)
    readonly property var pipeFlanges: flanges(fuelPipe).concat(flanges(wickPipe))
    readonly property var chainLines: [{ x: -168, from: 346, to: 276 }, { x: -14, from: 346, to: 288 }]
    readonly property real chainPitch: 6.5
    readonly property real shipBaseY: 230
    readonly property real shipStep: 12
    readonly property vector2d shipPath: Qt.vector2d(-88, shipBaseY + shipStep * Math.min(shipHits, shipNeeded - 1))
    readonly property vector2d portSpot: Qt.vector2d(-92, 350)
    readonly property var buoys: [Qt.vector2d(-168, 276), Qt.vector2d(-14, 288), Qt.vector2d(-168, 300),
                                  Qt.vector2d(-14, 312), Qt.vector2d(-168, 324), Qt.vector2d(-14, 336)]
    readonly property bool shipLit: lit && !sailingAway && shipLoader.item !== null
                                    && beam.covers(shipLoader.item.position)
    readonly property bool finaleReady: lit && !calmNight && !sailingAway && shipHits < shipNeeded
    readonly property vector2d multiballPoint: lampSpot
    readonly property int multiballSaveMs: 20000
    readonly property int shipScoreFactor: telegraph ? 2 : 1
    readonly property int contactSpeed: 60
    property real wickFeed: hasWick ? 1 : 0
    readonly property var smallFlipper: ({ name: "small", side: 1, pivot: Qt.vector2d(-166, 53.3), length: 52,
                                           lower: -0.384, upper: 0.489 })
    readonly property var extraFlippers: [smallFlipper]
    property bool igniting: false
    property bool sailingAway: false
    property bool shipForced: false
    property vector2d sailFrom: shipPath

    signal finaleRequested()
    signal rescued()

    Behavior on wickFeed { NumberAnimation { duration: 1400; easing.type: Easing.InOutQuad } }

    function pipeLength(points, upTo) {
        let total = 0
        for (let i = 0; i < upTo; ++i)
            total += points[i + 1].minus(points[i]).length()
        return total
    }

    function flanges(points) {
        const out = []
        for (let i = 1; i < points.length - 1; ++i) {
            const span = points[i + 1].minus(points[i - 1])
            out.push({ x: points[i].x, y: points[i].y, angle: Math.atan2(span.y, span.x) })
        }
        for (let i = 0; i < points.length - 1; ++i) {
            const span = points[i + 1].minus(points[i])
            if (span.length() > 45)
                out.push({ x: points[i].x + span.x / 2, y: points[i].y + span.y / 2, angle: Math.atan2(span.y, span.x) })
        }
        return out
    }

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

    function shipStruck(simulated) {
        shipForced = simulated
        reportHit("f10.ship")
        shipForced = false
    }

    function shipPosition() {
        return shipLoader.item ? shipLoader.item.position : shipPath
    }

    function tankStruck(count) {
        if (count >= keroseneNeeded)
            return
        points(100, tankSpot)
        say("f10.kerosene.half")
    }

    function tankFilled() {
        Quest.use("kerosene")
        sound("chime")
        haptic("item_get")
        points(200, tankSpot)
        say("f10.kerosene")
    }

    function rescue() {
        sailFrom = Qt.vector2d(portSpot.x, shipPosition().y)
        sailingAway = true
        sound("siren")
        rescueShow.restart()
        rescued()
    }

    onQuestHit: function(questId) {
        if (questId === "f10.wick") {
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
                if (shipLoader.item)
                    shipLoader.item.art.shake(Qt.vector2d(0, 20))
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

    PropArt {
        z: Theme.zArt
        position: Qt.vector2d(0, -158)
        artWidth: 250
        artHeight: 156
        image: "f10_inlay"
        opacity: 0.3
    }

    Item {
        id: sealedLane

        readonly property real sealBottom: lantern.frame.lift(0, 0).y
        readonly property real sealTop: lantern.frame.lift(0, 410).y
        readonly property real course: 13
        readonly property real brick: 21

        x: lantern.frame.mirror > 0 ? -246 : 204
        y: sealBottom
        z: Theme.zArt
        width: 42
        height: sealTop - sealBottom
        clip: true

        Repeater {
            model: Math.ceil(sealedLane.height / sealedLane.course)

            Item {
                id: courseRow

                required property int index

                y: index * sealedLane.course
                width: sealedLane.width
                height: sealedLane.course

                Repeater {
                    model: 3

                    Rectangle {
                        required property int index
                        x: index * sealedLane.brick - (courseRow.index % 2) * sealedLane.brick / 2 + 1
                        y: 1
                        width: sealedLane.brick - 2
                        height: sealedLane.course - 2
                        radius: 1.5
                        color: Qt.darker(Theme.wood, 1.35)
                        border.width: 1
                        border.color: Qt.darker(Theme.wood, 2.2)
                    }
                }
            }
        }
    }

    Objective {
        id: tankGoal
        step: "f10.kerosene"
        at: lantern.tankSpot
        color: Theme.sea
        arrowSide: -1
        aim: lantern.tankSpot
        along: 0.8
        lockText: "f10.lock.tank"
    }

    Objective {
        id: wickGoal
        step: "f10.wick"
        at: lantern.wickSpot
        color: Theme.warn
        arrowSide: 1
        aim: lantern.wickSpot
        along: 0.89
        lockText: "f10.lock.wick"
    }

    Objective {
        id: lampGoal
        step: "f10.lamp"
        at: lantern.lampSpot
        color: Theme.amber
        arrowSide: -1
        aim: lantern.lampSpot
        along: 0.7
        lockText: lantern.lampArmed ? "f10.lock.lamp" : "f10.lamp.cold"
    }

    TableProp {
        id: tank
        position: lantern.tankSpot
        artWidth: 68
        artHeight: 91
        art: ["f10_tank_0", "f10_tank_1", "f10_tank_2"]
        stageAt: [1, lantern.keroseneNeeded]
        parts: [{ points: [[-25.4, 36.9], [25.4, 36.9], [28.2, 34.2], [28.2, -34.2], [25.4, -36.9], [-25.4, -36.9], [-28.2, -34.2], [-28.2, 34.2]] }]
        questId: "f10.tank"
        counter: "f10.kerosene"
        needed: lantern.keroseneNeeded
        breaks: false
        active: {
            Quest.revision
            return Quest.has("item.kerosene")
        }
        hitSound: "metal_ding"
        stageSound: "chime_up"
        showLamps: false
        lightColor: Theme.sea
        onStruck: count => lantern.tankStruck(count)
        onCompleted: lantern.tankFilled()
        onBlocked: tankGoal.sayLock()
    }

    Repeater {
        model: lantern.fuelPipe.length - 1

        Item {
            id: fuelSegment

            required property int index
            readonly property vector2d a: lantern.fuelPipe[index]
            readonly property vector2d b: lantern.fuelPipe[index + 1]
            readonly property real span: b.minus(a).length()
            x: a.x
            y: a.y
            z: Theme.zArt + 1
            rotation: Math.atan2(b.y - a.y, b.x - a.x) * 180 / Math.PI

            Rectangle {
                x: -lantern.pipeWidth / 2
                y: -lantern.pipeWidth / 2
                width: fuelSegment.span + lantern.pipeWidth
                height: lantern.pipeWidth
                radius: lantern.pipeWidth / 2
                color: Theme.brass
                border.width: 1.5
                border.color: lantern.pipeEdge
            }

            Rectangle {
                visible: lantern.hasKerosene
                x: -2
                y: -2
                width: fuelSegment.span + 4
                height: 4
                radius: 2
                color: Theme.sea
            }
        }
    }

    Rollover {
        id: wickBurner
        position: lantern.wickSpot
        radius: 24
        questId: "f10.wick"
        score: 0
        marked: false
        soundName: "tick"
    }

    PropArt {
        id: wickArt
        z: Theme.zArt + 1
        position: lantern.wickSpot
        artWidth: 59
        artHeight: 59
        image: lantern.hasWick ? "f10_burner_wick" : "f10_burner"
        lightColor: Theme.warn
    }

    Repeater {
        model: lantern.wickPipe.length - 1

        Item {
            id: wickSegment

            required property int index
            readonly property vector2d a: lantern.wickPipe[index]
            readonly property vector2d b: lantern.wickPipe[index + 1]
            readonly property real span: b.minus(a).length()
            readonly property real before: lantern.pipeLength(lantern.wickPipe, index)
            readonly property real total: lantern.pipeLength(lantern.wickPipe, lantern.wickPipe.length - 1)
            readonly property real fill: Math.max(0, Math.min(1, (lantern.wickFeed * total - before) / span))
            x: a.x
            y: a.y
            z: Theme.zArt + 1
            rotation: Math.atan2(b.y - a.y, b.x - a.x) * 180 / Math.PI

            Rectangle {
                x: -lantern.pipeWidth / 2
                y: -lantern.pipeWidth / 2
                width: wickSegment.span + lantern.pipeWidth
                height: lantern.pipeWidth
                radius: lantern.pipeWidth / 2
                color: Theme.brass
                border.width: 1.5
                border.color: lantern.pipeEdge
            }

            Rectangle {
                visible: wickSegment.fill > 0
                x: -2
                y: -2
                width: wickSegment.span * wickSegment.fill + 4
                height: 4
                radius: 2
                color: Theme.warn
            }
        }
    }

    Repeater {
        model: lantern.pipeFlanges

        Rectangle {
            required property var modelData
            x: modelData.x - width / 2
            y: modelData.y - height / 2
            z: Theme.zArt + 2
            width: 6
            height: lantern.pipeWidth + 6
            radius: 1.5
            rotation: modelData.angle * 180 / Math.PI
            color: Qt.darker(Theme.brass, 1.15)
            border.width: 1.5
            border.color: lantern.pipeEdge
        }
    }

    PropInlet {
        id: lamp
        position: lantern.lampSpot
        artWidth: 86
        artHeight: 101
        art: ["f10_lamp_dark", "f10_lamp_ready", "f10_lamp_lit"]
        stageAt: [1, 2]
        parts: [
            { points: [[-16.8, 50.4], [0, 57.6], [16.8, 50.4], [36, 28.8], [36, 14.4], [-36, 14.4], [-36, 28.8]] },
            { points: [[-36, 14.4], [-24, 14.4], [-24, -50.4], [-40.8, -50.4], [-40.8, -24]] },
            { points: [[24, 14.4], [36, 14.4], [40.8, -24], [40.8, -50.4], [24, -50.4]] }
        ]
        closedParts: [{ points: [[-24, -33.6], [24, -33.6], [24, -50.4], [-24, -50.4]] }]
        mouth: Qt.vector2d(0, -31)
        mouthRadius: 21
        questId: "f10.lamp"
        needed: 2
        external: lantern.lit ? 2 : (lantern.lampReady ? 1 : 0)
        showLamps: false
        active: lantern.lampReady
        holdWhile: lantern.igniting
        score: 0
        ejectVelocity: Qt.vector2d(120, -260)
        stageSound: "metal_ding"
        lightColor: Theme.amber
        onBlocked: if (!lantern.lit) lampGoal.sayLock()
        onKnocked: if (!lantern.lit) lampGoal.sayLock()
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

    Bumper {
        position: Qt.vector2d(52, 180)
        radius: 21
        score: 10
        image: "bumper_buoy"
    }

    Repeater {
        model: [Qt.vector2d(-159, 250), Qt.vector2d(-17, 250), Qt.vector2d(-159, 216), Qt.vector2d(-17, 216)]

        Body {
            id: rock
            required property vector2d modelData
            type: Body.Static
            position: modelData
            fixtures: [
                Fixture {
                    restitution: 0.4
                    shape: CircleShape {
                        radius: 16
                        fillColor: Theme.clear
                        strokeColor: Theme.clear
                    }
                }
            ]

            PropArt {
                position: Qt.vector2d(rock.width / 2, rock.height / 2)
                artWidth: 39
                artHeight: 39
                image: "f10_rock"
            }
        }
    }

    Repeater {
        model: lantern.chainLines

        Item {
            id: chainLine

            required property var modelData
            readonly property real span: modelData.from - modelData.to

            x: modelData.x
            y: modelData.to
            z: Theme.zArt + 1

            Repeater {
                model: Math.floor(chainLine.span / lantern.chainPitch) + 1

                Rectangle {
                    required property int index
                    readonly property bool flat: index % 2 === 1
                    x: -width / 2
                    y: index * lantern.chainPitch - height / 2
                    width: flat ? 3 : 6
                    height: 9
                    radius: width / 2
                    color: flat ? Theme.ochre : "transparent"
                    border.width: flat ? 0.8 : 2
                    border.color: flat ? Qt.darker(Theme.brass, 1.6) : Theme.ochre
                }
            }
        }
    }

    Repeater {
        model: lantern.buoys

        Item {
            id: buoy

            required property int index
            required property vector2d modelData
            readonly property bool passed: index < lantern.shipHits
            x: modelData.x
            y: modelData.y
            z: Theme.zArt + 1

            LightPool {
                visible: buoy.passed
                x: -radius
                y: -radius
                radius: 16
                color: Theme.amber
                strength: 0.7
            }

            Rectangle {
                x: -6
                y: -6
                width: 12
                height: 12
                radius: 6
                color: buoy.passed ? Theme.amber : Theme.night
                border.color: buoy.passed ? Theme.paint : Theme.imprint
                border.width: 2
            }
        }
    }

    Item {
        x: lantern.portSpot.x
        y: lantern.portSpot.y
        z: Theme.zArt + 1

        Repeater {
            model: [-1, 1]

            Item {
                required property real modelData

                Rectangle {
                    x: modelData < 0 ? -76 : 20
                    y: -4
                    width: 56
                    height: 8
                    radius: 3
                    color: "#59606A"
                    border.color: "#7D838C"
                    border.width: 1
                }

                Rectangle {
                    x: modelData * 20 - 4
                    y: -4
                    width: 8
                    height: 8
                    radius: 4
                    color: lantern.shipHits >= lantern.shipNeeded || lantern.calmNight ? Theme.amber : Theme.paint
                    opacity: 0.8
                }
            }
        }
    }

    ShotArrow {
        origin: Qt.vector2d(-128, 62.2)
        to: lantern.shipPath
        along: 0.2
        tint: Theme.amber
        wanted: lantern.shipLit
    }

    Loader {
        id: shipLoader
        active: !lantern.sailingAway
        sourceComponent: Mover {
            property alias art: shipArt

            from: Qt.vector2d(lantern.shipPath.x - 12, lantern.shipPath.y)
            to: Qt.vector2d(lantern.shipPath.x + 12, lantern.shipPath.y)
            speed: lantern.lit ? 70 : 35
            bodyWidth: 73
            bodyHeight: 29
            drawBody: false
            solid: lantern.shipLit
            soundName: "wood_knock"
            onStruck: {
                shipArt.shake(Qt.vector2d(0, 20))
                lantern.shipStruck(false)
            }

            LightPool {
                z: -1
                visible: lantern.shipLit
                x: -radius
                y: -radius
                radius: 40
                color: Theme.amber
                strength: 0.7
            }

            TableProp {
                id: shipArt
                artWidth: 84
                artHeight: 52
                art: ["f10_ship", "f10_ship_hit"]
                stageAt: [1]
                parts: []
                needed: lantern.shipNeeded
                external: lantern.shipHits
                breaks: false
                present: lantern.shipLit
                showLamps: false
                lightColor: Theme.amber
            }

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

            PropArt {
                artWidth: 84
                artHeight: 52
                image: "f10_ship_hit"
                lightColor: Theme.amber
            }
        }
    }

    LightWave {
        id: wave
        origin: lantern.lampSpot
        targets: [lamp, tank, wickArt]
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
        NumberAnimation { target: sailingLoader; property: "y"; to: lantern.portSpot.y; duration: 1200; easing.type: Easing.OutQuad }
        PauseAnimation { duration: 500 }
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

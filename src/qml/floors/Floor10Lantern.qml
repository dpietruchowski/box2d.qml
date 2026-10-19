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
    readonly property vector2d wickSpot: Qt.vector2d(-86, -22)
    readonly property var fuelPipe: [Qt.vector2d(48, 30), Qt.vector2d(-4, 30), Qt.vector2d(-46, 98)]
    readonly property var wickPipe: [Qt.vector2d(-70, -22), Qt.vector2d(-42, -8), Qt.vector2d(-42, 62), Qt.vector2d(-62, 93)]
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

    function rescue() {
        const ship = shipLoader.item
        sailFrom = Qt.vector2d(portSpot.x, shipPosition().y + (ship ? ship.symbolClearance + ship.symbolSize / 2 : 0))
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
                shake.restart()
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
        size: 48
        at: Qt.vector2d(lantern.tankSpot.x, lantern.tankSpot.y + 70)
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
        owners: [wickBurner]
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

    StandupTarget {
        position: lantern.tankSpot
        targetWidth: 40
        targetHeight: 50
        ridged: false
        questId: "f10.tank"
        score: 0
        lit: lantern.hasKerosene
        bodyColor: Theme.iron
        edgeColor: Theme.brass
        lightColor: Theme.sea
        soundName: "wood_knock"
    }

    Item {
        x: lantern.tankSpot.x
        y: lantern.tankSpot.y
        z: Theme.zElements + 1

        Rectangle {
            x: -20
            y: -27
            width: 40
            height: 4
            radius: 2
            color: Theme.brass
        }

        Rectangle {
            x: -20
            y: 23
            width: 40
            height: 4
            radius: 2
            color: Theme.brass
        }

        Rectangle {
            x: -14
            y: 27
            width: 8
            height: 6
            color: Theme.brass
        }

        Rectangle {
            x: -17
            y: 32
            width: 14
            height: 4
            radius: 2
            color: Theme.brass
        }

        Rectangle {
            x: -20
            y: -1
            width: 40
            height: 2
            color: Theme.brass
            opacity: 0.6
        }

        Rectangle {
            x: 6
            y: -20
            width: 9
            height: 40
            radius: 2
            color: Theme.night
            border.color: Theme.brass
            border.width: 1

            Rectangle {
                x: 2
                y: 2
                width: 5
                height: lantern.hasKerosene ? 36 : 5
                radius: 1
                color: Theme.sea

                Behavior on height { NumberAnimation { duration: 900; easing.type: Easing.OutQuad } }
            }
        }
    }

    Repeater {
        model: lantern.fuelPipe.length - 1

        Rectangle {
            required property int index
            readonly property vector2d a: lantern.fuelPipe[index]
            readonly property vector2d b: lantern.fuelPipe[index + 1]
            x: (a.x + b.x) / 2 - width / 2
            y: (a.y + b.y) / 2 - height / 2
            z: Theme.zArt + 1
            width: b.minus(a).length() + 5
            height: 5
            radius: 2.5
            rotation: Math.atan2(b.y - a.y, b.x - a.x) * 180 / Math.PI
            color: lantern.hasKerosene ? Theme.sea : Theme.brass
            opacity: lantern.hasKerosene ? 0.9 : 0.5
        }
    }

    Rollover {
        id: wickBurner
        position: lantern.wickSpot
        radius: 16
        questId: "f10.wick"
        score: 0
        marked: false
        soundName: "tick"
    }

    Item {
        x: lantern.wickSpot.x
        y: lantern.wickSpot.y
        z: Theme.zArt + 1

        Rectangle {
            x: -17
            y: -17
            width: 34
            height: 34
            radius: 17
            color: Qt.rgba(Theme.warn.r, Theme.warn.g, Theme.warn.b, lantern.hasWick ? 0.35 : 0.12)
            border.color: Theme.brass
            border.width: 2
        }

        Rectangle {
            x: -10
            y: -3
            width: 20
            height: 6
            radius: 3
            color: lantern.hasWick ? Theme.warn : "transparent"
            border.color: Theme.warn
            border.width: 1
        }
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
                x: -2.5
                y: -2.5
                width: wickSegment.span + 5
                height: 5
                radius: 2.5
                color: Theme.brass
                opacity: 0.5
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

    Item {
        x: lantern.lampSpot.x
        y: lantern.lampSpot.y
        z: Theme.zArt + 1

        Repeater {
            model: [26, 32]

            Rectangle {
                required property real modelData
                x: -modelData
                y: -modelData
                width: modelData * 2
                height: modelData * 2
                radius: modelData
                color: "transparent"
                border.color: lantern.lit ? Theme.amber : Theme.brass
                border.width: 2
                opacity: lantern.lit ? 0.9 : 0.6
            }
        }

        Repeater {
            model: 12

            Rectangle {
                required property int index
                readonly property real turn: index * Math.PI / 6
                x: Math.cos(turn) * 29 - width / 2
                y: Math.sin(turn) * 29 - height / 2
                width: 6
                height: 2
                rotation: turn * 180 / Math.PI
                color: lantern.lit ? Theme.amber : Theme.brass
                opacity: lantern.lit ? 0.9 : 0.6
            }
        }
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

    Item {
        x: lantern.lampSpot.x
        y: lantern.lampSpot.y
        z: Theme.zElements + 1

        Item {
            x: -19
            y: -19
            width: 38
            height: lantern.hasKerosene ? 13 : 0
            clip: true

            Behavior on height { NumberAnimation { duration: 900; easing.type: Easing.OutQuad } }

            Rectangle {
                width: 38
                height: 38
                radius: 19
                color: Theme.sea
            }
        }

        Rectangle {
            visible: lantern.hasWick
            x: -2.5
            y: -9
            width: 5
            height: 18
            radius: 2
            color: Theme.warn
        }

        Rectangle {
            visible: lantern.hasWick && lantern.lit
            x: -4
            y: 7
            width: 8
            height: 10
            radius: 4
            color: Theme.amber
        }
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
        radius: 16
        score: 10
    }

    Repeater {
        model: [Qt.vector2d(-152, 248), Qt.vector2d(-24, 248), Qt.vector2d(-152, 220), Qt.vector2d(-24, 220)]

        Body {
            required property vector2d modelData
            type: Body.Static
            position: modelData
            fixtures: [
                Fixture {
                    restitution: 0.4
                    shape: CircleShape {
                        radius: 9
                        fillColor: Theme.clear
                        strokeColor: Theme.clear
                    }
                }
            ]

            Rectangle {
                x: -15
                y: -15
                width: 30
                height: 30
                radius: 15
                color: "transparent"
                border.color: Theme.paint
                border.width: 2
                opacity: 0.35
            }

            Rectangle {
                x: -11
                y: -9
                width: 22
                height: 18
                radius: 6
                rotation: 25
                color: "#59606A"
            }

            Rectangle {
                x: -7
                y: -2
                width: 12
                height: 9
                radius: 4
                rotation: -15
                color: "#7D838C"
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
                x: -1
                y: 4
                width: 2
                height: 6
                color: buoy.passed ? Theme.amber : Theme.imprint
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
        along: 0.5
        tint: Theme.amber
        wanted: lantern.shipLit
    }

    Loader {
        id: shipLoader
        active: !lantern.sailingAway
        sourceComponent: Mover {
            from: Qt.vector2d(lantern.shipPath.x - 12, lantern.shipPath.y)
            to: Qt.vector2d(lantern.shipPath.x + 12, lantern.shipPath.y)
            speed: lantern.lit ? 70 : 35
            bodyWidth: 34
            bodyHeight: 16
            symbol: "ship"
            symbolSize: 40
            symbolColor: lantern.shipLit ? Theme.amber : Theme.imprint
            soundName: "wood_knock"
            onStruck: lantern.shipStruck(false)

            LightPool {
                z: -1
                visible: lantern.shipLit
                x: -radius
                y: symbolClearance + symbolSize / 2 - radius
                radius: 36
                color: Theme.amber
                strength: 0.7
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

    SequentialAnimation {
        id: shake
        NumberAnimation { target: shipLoader.item; property: "tilt"; to: -10; duration: 50 }
        NumberAnimation { target: shipLoader.item; property: "tilt"; to: 8; duration: 70 }
        NumberAnimation { target: shipLoader.item; property: "tilt"; to: -4; duration: 60 }
        NumberAnimation { target: shipLoader.item; property: "tilt"; to: 0; duration: 50 }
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
                size: 40
                cx: 0
                cy: 0
                color: Theme.amber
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

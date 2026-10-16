import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: lantern

    index: 10
    lampPosition: Qt.point(0, 130)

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
    readonly property bool lampReady: {
        Quest.revision
        return hasKerosene && hasWick && Quest.has("item.matches")
    }
    readonly property bool finaleReady: lit && !calmNight && !sailingAway && shipHits < shipNeeded
    readonly property vector2d multiballPoint: Qt.vector2d(lampPosition.x, lampPosition.y)
    readonly property int multiballSaveMs: telegraph ? 40000 : 20000
    readonly property int lockRepeatMs: 20000
    readonly property bool shipLit: lit && !sailingAway && shipLoader.item !== null
                                    && beam.covers(shipLoader.item.position)
    readonly property bool guiding: lit && !calmNight && !sailingAway && shipLoader.item !== null
    readonly property real shipAngle: shipLoader.item
        ? Math.atan2(shipLoader.item.position.y - lampPosition.y, shipLoader.item.position.x - lampPosition.x)
        : Math.PI / 2
    readonly property var smallFlipper: ({ name: "small", side: 1, pivot: Qt.vector2d(-205, 30), length: 58,
                                           lower: -0.5, upper: 0.5 })
    readonly property var extraFlippers: [smallFlipper]
    property bool igniting: false
    property bool sailingAway: false
    property bool shipForced: false
    property vector2d sailFrom: Qt.vector2d(0, 320)
    property int jackpot: 5000
    property var lockSaid: ({})

    signal finaleRequested()
    signal rescued()

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

    function ignite() {
        Quest.lightFloor(10)
        points(10000, multiballPoint)
        igniting = true
        ignition.restart()
        finaleRequested()
    }

    function shipStruck(simulated) {
        shipForced = simulated
        reportHit("f10.ship")
        shipForced = false
    }

    function shipPosition() {
        return shipLoader.item ? shipLoader.item.position : multiballPoint
    }

    function rescue() {
        sailFrom = shipPosition()
        sailingAway = true
        beat("finale.ship")
        rescueShow.restart()
        rescued()
    }

    onQuestHit: function(questId) {
        if (questId === "f10.tank") {
            if (hasKerosene)
                return
            if (Quest.has("item.kerosene")) {
                Quest.set("f10.kerosene")
                Quest.use("kerosene")
                sound("splash")
            } else {
                sayLock("f10.lock.tank")
            }
        } else if (questId === "f10.wick") {
            if (hasWick)
                return
            if (Quest.has("item.wick")) {
                Quest.set("f10.wick")
                Quest.use("wick")
                sound("item_get")
            } else {
                sayLock("f10.lock.wick")
            }
        } else if (questId === "f10.lamp") {
            if (lit)
                return
            if (lampReady)
                ignite()
            else
                sayLock("f10.lock.lamp")
        } else if (questId === "f10.ship") {
            if (!lit || sailingAway)
                return
            if (calmNight || shipHits >= shipNeeded) {
                points(1000, shipPosition())
                return
            }
            if (!shipForced && !shipLit)
                return
            points(jackpot, shipPosition())
            jackpot += 2500
            haptic("item_get")
            sound("bell_ding")
            if (Quest.add("f10.ship", 1, shipNeeded) >= shipNeeded)
                rescue()
        }
    }

    Component.onCompleted: register("f10.ship", shipProxy)

    QtObject {
        id: shipProxy

        function simulateHit() { lantern.shipStruck(true) }
    }

    Insert {
        id: lensInsert
        symbol: "fresnel_lens"
        size: 120
        cx: lantern.lampPosition.x
        cy: lantern.lampPosition.y
        insertState: lantern.lit ? "lit" : (lantern.lampReady ? "ready" : "off")
    }

    Beam {
        id: beam
        origin: Qt.vector2d(lantern.lampPosition.x, lantern.lampPosition.y)
        length: 560
        width: 0.6
        angularSpeed: lantern.guiding ? 0.7 : 0.9
        sweepFrom: lantern.guiding ? lantern.shipAngle - 0.5 : 0
        sweepTo: lantern.guiding ? lantern.shipAngle + 0.5 : 0
        rotating: lantern.lit
        visible: lantern.lit && !lantern.igniting
    }

    Insert {
        id: tankInsert
        symbol: "kerosene"
        size: 44
        cx: -130
        cy: 160
        insertState: lantern.hasKerosene ? "done" : (Quest.revision >= 0 && Quest.has("item.kerosene") ? "ready" : "off")
    }

    Insert {
        id: wickInsert
        symbol: "wick"
        size: 44
        cx: 130
        cy: 160
        insertState: lantern.hasWick ? "done" : (Quest.revision >= 0 && Quest.has("item.wick") ? "ready" : "off")
    }

    Repeater {
        id: shipLamps
        model: lantern.shipNeeded

        Rectangle {
            required property int index
            readonly property bool on: lantern.shipHits > index || lantern.calmNight
            x: (index < 3 ? -110 + index * 30 : 50 + (index - 3) * 30) - width / 2
            y: 232 - height / 2
            width: 12
            height: 12
            radius: 6
            color: on ? Theme.amber : Theme.imprint
            opacity: on ? 0.9 : 0.3
        }
    }

    KickoutHole {
        position: Qt.vector2d(-130, 110)
        radius: 20
        questId: "f10.tank"
        holdWhile: Narrator.blocking
        ejectVelocity: Qt.vector2d(180, -250)
    }

    KickoutHole {
        position: Qt.vector2d(130, 110)
        radius: 20
        questId: "f10.wick"
        holdWhile: Narrator.blocking
        ejectVelocity: Qt.vector2d(-180, -250)
    }

    KickoutHole {
        position: Qt.vector2d(lantern.lampPosition.x, lantern.lampPosition.y)
        radius: 18
        questId: "f10.lamp"
        score: 1000
        holdWhile: Narrator.blocking || lantern.igniting
        ejectVelocity: Qt.vector2d(220, 300)
    }

    Repeater {
        model: [Qt.vector2d(110, -10), Qt.vector2d(40, -40), Qt.vector2d(90, -80)]

        Bumper {
            required property vector2d modelData
            position: modelData
            radius: 22
        }
    }

    Repeater {
        model: [Qt.vector2d(200, 150), Qt.vector2d(200, 185), Qt.vector2d(200, 220)]

        StandupTarget {
            required property vector2d modelData
            position: modelData
            angle: Math.PI / 2
            targetWidth: 30
            soundName: "wood_knock"
        }
    }

    Repeater {
        model: [-30, 0, 30]

        Rollover {
            required property real modelData
            position: Qt.vector2d(modelData, 405)
            latch: false
        }
    }

    Spinner {
        pivotPosition: Qt.vector2d(-185, 210)
        length: 40
    }

    Flipper {
        side: lantern.smallFlipper.side
        pivotPosition: lantern.smallFlipper.pivot
        flipperLength: lantern.smallFlipper.length
        flipperHeight: 12
        lowerAngle: lantern.smallFlipper.lower
        upperAngle: lantern.smallFlipper.upper
        motorSpeed: lantern.frame.leftActive ? 30 : -15
    }

    Wall {
        positionA: Qt.vector2d(-220, 75)
        positionB: Qt.vector2d(-200, 44)
    }

    Repeater {
        model: [Qt.vector2d(-168, 285), Qt.vector2d(168, 285), Qt.vector2d(-60, 372), Qt.vector2d(60, 372)]

        Body {
            required property vector2d modelData
            type: Body.Static
            position: modelData
            fixtures: [
                Fixture {
                    restitution: 0.4
                    shape: CircleShape {
                        radius: 13
                        fillColor: Theme.iron
                        strokeColor: Theme.paint
                        strokeWidth: 1
                    }
                }
            ]
        }
    }

    Loader {
        id: shipLoader
        active: !lantern.sailingAway
        sourceComponent: Mover {
            from: Qt.vector2d(-88, 320)
            to: Qt.vector2d(88, 320)
            speed: lantern.lit ? 70 : 35
            bodyWidth: 64
            bodyHeight: 22
            symbol: "ship"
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

    Timer {
        id: answer
        property bool on: false
        interval: 450
        repeat: true
        running: lantern.telegraph && lantern.lit && !lantern.calmNight
        onTriggered: on = !on
    }

    Item {
        id: sailing
        visible: lantern.sailingAway
        x: lantern.sailFrom.x
        y: lantern.sailFrom.y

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
            cy: 0
            color: Theme.imprint
        }
    }

    LightWave {
        id: wave
        origin: Qt.vector2d(lantern.lampPosition.x, lantern.lampPosition.y)
        targets: [lensInsert, tankInsert, wickInsert]
    }

    Rectangle {
        id: blackout
        x: -220
        y: -440
        width: 440
        height: 880
        color: Theme.night
        opacity: 0
    }

    Rectangle {
        id: flare
        x: -220
        y: -440
        width: 440
        height: 880
        color: Theme.amber
        opacity: 0
    }

    SequentialAnimation {
        id: ignition

        ScriptAction {
            script: {
                lantern.sound("match_strike")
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
                lantern.sound("light_on")
                lantern.igniting = false
            }
        }
    }

    SequentialAnimation {
        id: rescueShow

        ScriptAction {
            script: {
                lantern.sound("ship_horn")
                GameHaptics.pattern(["hit", "launch", "item_get", "light_on", "finale"], 220)
                wave.play()
            }
        }
        ParallelAnimation {
            NumberAnimation { target: sailing; property: "y"; to: 480; duration: 4000; easing.type: Easing.InQuad }
            SequentialAnimation {
                loops: 3
                NumberAnimation { target: flare; property: "opacity"; to: 0.5; duration: 160 }
                NumberAnimation { target: flare; property: "opacity"; to: 0; duration: 500 }
                ScriptAction { script: lantern.sound("chime_chord") }
            }
        }
    }
}

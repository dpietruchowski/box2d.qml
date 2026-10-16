import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: clock

    index: 8
    lampPosition: Qt.point(-140, 215)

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
    readonly property int lockRepeatMs: 20000
    property var lockSaid: ({})
    property double bellSaid: 0
    readonly property alias catSpot: cat

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

    function addWeight(pos) {
        if (!oiled || weightsFull)
            return
        const now = Quest.add("f8.weights", 1, weightsNeeded)
        Narrator.meter(qsTr("CIĘŻARKI"), now, weightsNeeded)
        points(250, pos)
        if (now >= weightsNeeded) {
            sound("chime_up")
            haptic("item_get")
        }
    }

    onQuestHit: function(questId) {
        if (questId === "f8.lamp") {
            if (lit || !hasMatches)
                return
            Quest.lightFloor(8)
            sound("match_strike")
            sound("light_on")
            haptic("light_on")
            points(2000, Qt.vector2d(lampPosition.x, lampPosition.y))
        } else if (questId === "f8.oil") {
            if (oiled)
                return
            if (hasOilcan) {
                Quest.set("f8.oiled")
                Quest.use("oilcan")
                sound("splash")
                haptic("item_get")
            } else {
                sound("gear_clank")
                sayLock("f8.lock.oil")
            }
        } else if (questId === "f8.crank") {
            if (oiled)
                addWeight(crank.pivotPosition)
            else
                sayLock("f8.lock.oil")
        } else if (questId === "f8.brake") {
            if (running || !weightsFull)
                return
            Quest.set("f8.mechanism")
            sound("gear_clank")
            sound("clock_ring")
            haptic("item_get")
            points(5000, brake.position)
            say("f8.mechanism")
        } else if (questId === "f8.pendulum") {
            const now = Date.now()
            if (now - bellSaid > 4000) {
                bellSaid = now
                say("f8.bell")
            }
            haptic("hit")
            points(500, pendulum.position)
            addWeight(pendulum.position)
        }
    }

    Item {
        x: -20
        y: 290

        Decal {
            id: wheel
            symbol: "gear"
            size: 170
            cx: 0
            cy: 0
            color: Theme.brass
            opacity: clock.lit ? 0.3 : 0.15

            NumberAnimation on rotation {
                from: 0
                to: 360
                duration: 12000
                loops: Animation.Infinite
                running: clock.running
            }
        }
    }

    StandupTarget {
        id: lampTarget
        position: Qt.vector2d(-140, 160)
        angle: 0.4
        questId: "f8.lamp"
        symbol: "lamp"
        insertSize: 46
        insertState: clock.lit ? "lit" : (clock.hasMatches ? "ready" : "off")
    }

    KickoutHole {
        position: Qt.vector2d(-150, 55)
        radius: 18
        questId: "f8.oil"
        symbol: "oil_drop"
        insertSize: 50
        insertState: clock.oiled ? "done" : (clock.hasOilcan ? "ready" : "off")
        holdWhile: Narrator.blocking
        ejectVelocity: Qt.vector2d(220, -260)
    }

    Spinner {
        id: crank
        pivotPosition: Qt.vector2d(10, 100)
        length: 46
        questId: "f8.crank"
        soundName: clock.oiled ? "wood_creak" : "gear_clank"
        score: clock.oiled ? 50 : 10
    }

    Insert {
        symbol: "crank"
        size: 46
        cx: 10
        cy: 148
        insertState: clock.weightsFull ? "done" : (clock.oiled ? "ready" : "off")
    }

    StandupTarget {
        id: brake
        position: Qt.vector2d(60, 185)
        angle: -0.3
        questId: "f8.brake"
        symbol: "lever"
        insertSize: 46
        insertState: clock.running ? "done" : (clock.weightsFull ? "ready" : "off")
        soundName: "metal_ding"
    }

    Repeater {
        model: clock.weightsNeeded

        Insert {
            required property int index
            symbol: "lamp"
            size: 18
            cx: -90 + index * 20
            cy: 400
            insertState: clock.weights > index ? "lit" : "off"
        }
    }

    CaptiveBall {
        id: pendulum
        position: Qt.vector2d(-20, 215)
        angle: Math.PI / 2
        channelLength: 110
        released: true
        startX: 14
        rearmMs: 500
        questId: "f8.pendulum"
    }

    Repeater {
        model: [-10.5, 10.5]

        Body {
            required property real modelData
            type: Body.Static
            position: Qt.vector2d(-20 + modelData, 215)
            fixtures: [
                Fixture {
                    restitution: 0.2
                    shape: CircleShape {
                        radius: 3.5
                        fillColor: Theme.brass
                        strokeColor: Theme.brass
                        strokeWidth: 0
                    }
                }
            ]
        }
    }

    Insert {
        symbol: "pendulum"
        size: 44
        cx: -64
        cy: 270
        insertState: clock.oiled && !clock.weightsFull ? "ready" : "off"
    }

    Decal {
        symbol: "bell"
        size: 40
        cx: -20
        cy: 352
        color: Theme.imprint
        opacity: 0.4
    }

    Bumper {
        position: Qt.vector2d(-60, -5)
        radius: 22
        soundName: "metal_ding"
    }

    Bumper {
        position: Qt.vector2d(45, -25)
        radius: 22
        soundName: "metal_ding"
    }

    Gear {
        position: Qt.vector2d(70, 345)
        radius: 22
        toothDepth: 8
        angularSpeed: 1.1
        running: clock.running
        onTouched: if (clock.running) clock.sound("gear_clank", 0.5)
    }

    Gear {
        position: Qt.vector2d(105, 255)
        radius: 22
        toothDepth: 8
        angularSpeed: -1.1
        running: clock.running
        onTouched: if (clock.running) clock.sound("gear_clank", 0.5)
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(-190, 280)
    }
}

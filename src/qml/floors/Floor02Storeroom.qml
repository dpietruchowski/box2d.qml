import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."
import "../kit/kit.js" as Kit

Floor {
    id: storeroom

    index: 2
    lampPosition: Qt.point(140, 90)

    readonly property bool hasKerosene: {
        Quest.revision
        return Quest.has("item.kerosene")
    }
    readonly property bool hasRope: {
        Quest.revision
        return Quest.has("item.rope")
    }
    readonly property int letterCount: {
        Quest.revision
        return Quest.count("f2.kerosene")
    }
    readonly property var letters: ["N", "A", "F", "T", "A"]
    readonly property color lampColor: Theme.amber
    readonly property color shelfColor: Theme.spark
    readonly property color ringColor: Theme.sea
    readonly property vector2d ringCentre: Qt.vector2d(-95, 15)
    readonly property vector2d lampSpot: Qt.vector2d(140, 90)
    readonly property vector2d mouseCentre: Qt.vector2d(52, 112)

    function ringPoint(radius, degrees) {
        const a = degrees * Math.PI / 180
        return Qt.vector2d(ringCentre.x + radius * Math.cos(a), ringCentre.y + radius * Math.sin(a))
    }

    function lampHit() {
        if (lit)
            return
        if (!lampGoal.ready) {
            lampGoal.sayLock()
            return
        }
        Quest.lightFloor(2)
        sound("match_strike")
        sound("flame_whoosh")
        sound("chime_chord")
        sound("light_on")
        haptic("light_on")
        lampWave.play()
        points(500, lampSpot)
        say("f2.lamp.lit")
    }

    function shelfHit() {
        if (!lit || letterCount >= letters.length)
            return
        const now = Quest.add("f2.kerosene", 1, letters.length)
        sound("chime_1")
        points(20, Qt.vector2d(0, 268))
        if (now < letters.length) {
            say("f2.letters." + now)
            return
        }
        Quest.give("kerosene")
        sound("item_get")
        haptic("item_get")
        points(500, Qt.vector2d(0, 200))
        say("f2.kerosene")
    }

    function ropeDone() {
        if (hasRope)
            return
        Quest.add("f2.ropes", ropeLoop.needed, ropeLoop.needed)
        Quest.give("rope")
        sound("item_get")
        haptic("item_get")
        points(500, ringCentre)
        say("f2.rope.done")
    }

    function mouseHit() {
        points(5, mouseCentre)
        sayLock("f2.mouse")
    }

    onQuestHit: function(questId) {
        if (questId === "f2.lamp")
            lampHit()
        else if (questId.startsWith("f2.shelf."))
            shelfHit()
        else if (questId === "f2.mouse")
            mouseHit()
    }

    StandupTarget {
        id: lampPlate
        position: storeroom.lampSpot
        angle: Math.PI / 2
        targetWidth: 54
        targetHeight: 12
        questId: "f2.lamp"
        lightColor: storeroom.lampColor
        soundName: "wood_knock"
    }

    Objective {
        id: lampGoal
        step: "f2.lamp"
        symbol: "hook_lamp"
        size: 46
        at: Qt.vector2d(storeroom.lampSpot.x + 20, storeroom.lampSpot.y)
        owners: [lampPlate]
        color: storeroom.lampColor
        arrowSide: 1
        aim: Qt.vector2d(storeroom.lampSpot.x - 6, storeroom.lampSpot.y)
        along: 0.76
        lockText: "f2.lamp.dark"
    }

    Wall {
        positionA: Qt.vector2d(storeroom.lampSpot.x, storeroom.lampSpot.y + 27)
        positionB: Qt.vector2d(200, storeroom.lampSpot.y + 58)
    }

    LightWave {
        id: lampWave
        origin: storeroom.lampSpot
        durationMs: 900
        targets: [lampGoal.insert]
    }

    Item {
        id: shelfDividers

        Repeater {
            model: [-54, -18, 18, 54]

            Item {
                id: divider

                required property real modelData

                Wall {
                    positionA: Qt.vector2d(divider.modelData, 270)
                    positionB: Qt.vector2d(divider.modelData, 284)
                }

                RubberPost {
                    position: Qt.vector2d(divider.modelData, 286)
                }
            }
        }
    }

    Rollover {
        id: shelf0
        position: Qt.vector2d(-36, 268)
        questId: "f2.shelf.0"
        soundName: "chime_1"
    }

    Rollover {
        id: shelf1
        position: Qt.vector2d(0, 268)
        questId: "f2.shelf.1"
        soundName: "chime_1"
    }

    Rollover {
        id: shelf2
        position: Qt.vector2d(36, 268)
        questId: "f2.shelf.2"
        soundName: "chime_1"
    }

    Objective {
        step: "f2.shelf"
        symbol: "shelf"
        size: 70
        at: Qt.vector2d(0, 238)
        owners: [shelf0, shelf1, shelf2, shelfDividers]
        color: storeroom.shelfColor
        arrowSide: -1
        aim: Qt.vector2d(0, 254.9)
        along: 0.6
    }

    Repeater {
        model: storeroom.letters.length

        Insert {
            required property int index
            symbol: "letter_" + storeroom.letters[index]
            size: 14
            cx: (index - 2) * 15
            cy: 148
            paintColor: storeroom.shelfColor
            lightColor: storeroom.shelfColor
            insertState: index < storeroom.letterCount ? "done" : "off"
        }
    }

    Repeater {
        model: [Qt.vector2d(-75, 168), Qt.vector2d(75, 168)]

        Bumper {
            required property vector2d modelData
            position: modelData
            radius: 17
            soft: true
            score: 0
            color: Theme.paint
            soundName: "wood_creak"
        }
    }

    Repeater {
        model: 24

        Wall {
            required property int index
            positionA: storeroom.ringPoint(58, -20 + index * 280 / 24)
            positionB: storeroom.ringPoint(58, -20 + (index + 1) * 280 / 24)
            fillColor: storeroom.ringColor
        }
    }

    LoopLane {
        id: ropeLoop
        entry: storeroom.ringPoint(36, 170)
        exit: storeroom.ringPoint(36, 180)
        sensorRadius: 16
        windowMs: 0
        needed: 3
        active: storeroom.lit && !storeroom.hasRope
        questId: "f2.loop"
        score: 10
        onCompleted: storeroom.ropeDone()
    }

    Objective {
        step: "f2.loop"
        symbol: "rope"
        size: 42
        at: storeroom.ringCentre
        owners: [ropeLoop]
        color: storeroom.ringColor
        arrowSide: -1
        aim: storeroom.ringPoint(58, -90)
        along: 0.7
    }

    ProgressDots {
        n: ropeLoop.needed
        count: storeroom.hasRope ? ropeLoop.needed : Math.min(ropeLoop.passes, ropeLoop.needed)
        color: storeroom.ringColor
        x: storeroom.ringCentre.x - width / 2
        y: storeroom.ringCentre.y - 30 - height / 2
    }

    Mover {
        from: Qt.vector2d(20, 112)
        to: Qt.vector2d(85, 112)
        bodyWidth: 36
        bodyHeight: 16
        symbol: "mouse_hole"
        symbolSize: 30
        symbolColor: Theme.paint
        questId: "f2.mouse"
        soundName: "chime_2"
    }
}

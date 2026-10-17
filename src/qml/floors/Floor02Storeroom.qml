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
    lampPosition: Qt.point(84, 182)

    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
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
    readonly property vector2d ringCentre: Qt.vector2d(-110, -60)
    readonly property vector2d lampSpot: Qt.vector2d(84, 182)
    readonly property int lockRepeatMs: 20000
    property var lockSaid: ({})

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

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

    function ringPoint(radius, degrees) {
        const a = degrees * Math.PI / 180
        return Qt.vector2d(ringCentre.x + radius * Math.cos(a), ringCentre.y + radius * Math.sin(a))
    }

    function lampHit() {
        if (lit)
            return
        if (!hasMatches) {
            sayLock("f2.lamp.dark")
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
        points(20, Qt.vector2d(-6, 408))
        if (now < letters.length) {
            say("f2.letters." + now)
            return
        }
        Quest.give("kerosene")
        sound("item_get")
        haptic("item_get")
        points(500, Qt.vector2d(-6, 370))
        say("f2.kerosene")
    }

    function ropeDone() {
        if (hasRope)
            return
        Quest.give("rope")
        sound("item_get")
        haptic("item_get")
        points(500, ringCentre)
        say("f2.rope.done")
    }

    function mouseHit() {
        points(5, Qt.vector2d(62, 258))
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

    Connections {
        target: Quest

        function onStairsOpened(floor) {
            if (floor === storeroom.index) {
                storeroom.points(150, Qt.vector2d(80, 410))
                storeroom.say("f2.stairs.open")
            }
        }
    }

    StandupTarget {
        position: Qt.vector2d(121, 177)
        angle: Math.PI / 2
        targetWidth: 54
        targetHeight: 12
        questId: "f2.lamp"
        lightColor: storeroom.lampColor
        soundName: "wood_knock"
    }

    Insert {
        id: lampInsert
        symbol: "hook_lamp"
        size: 58
        cx: 84
        cy: 182
        paintColor: storeroom.lampColor
        lightColor: storeroom.lampColor
        insertState: storeroom.lit ? "lit" : (storeroom.hasMatches ? "ready" : "off")
    }

    ShotArrow {
        flipperSide: 1
        to: storeroom.lampSpot
        along: 0.76
        tint: storeroom.lampColor
        wanted: storeroom.hasMatches && !storeroom.lit
    }

    ShotArrow {
        id: stairsArrow
        flipperSide: 1
        to: Qt.vector2d(153, -45)
        along: 0.82
        tint: storeroom.lampColor
        wanted: storeroom.lit && storeroom.hasKerosene && !storeroom.stairsOpen
    }

    ChaseLights {
        start: Qt.vector2d(112.7, -134.3)
        end: Qt.vector2d(129.1, -97.9)
        count: 3
        color: storeroom.lampColor
        running: storeroom.lit && storeroom.hasKerosene && !storeroom.stairsOpen
        opacity: running ? 1 : 0.25
    }

    LightWave {
        id: lampWave
        origin: storeroom.lampSpot
        durationMs: 900
        targets: [lampInsert, stairsArrow]
    }

    Decal {
        symbol: "hatch"
        size: 38
        cx: -6
        cy: 462
        color: Theme.imprint
        opacity: 0.5
    }

    Repeater {
        model: [-60, -24, 12, 48]

        Item {
            id: divider

            required property real modelData

            Wall {
                positionA: Qt.vector2d(divider.modelData, 410)
                positionB: Qt.vector2d(divider.modelData, 424)
            }

            RubberPost {
                position: Qt.vector2d(divider.modelData, 426)
            }
        }
    }

    Repeater {
        model: 3

        Rollover {
            required property int index
            position: Qt.vector2d(-42 + index * 36, 408)
            questId: "f2.shelf." + index
            soundName: "chime_1"
        }
    }

    Insert {
        symbol: "shelf"
        size: 70
        cx: -6
        cy: 370
        paintColor: storeroom.shelfColor
        lightColor: storeroom.shelfColor
        insertState: storeroom.letterCount >= storeroom.letters.length ? "done" : (storeroom.lit ? "ready" : "off")
    }

    Repeater {
        model: storeroom.letters.length

        Insert {
            required property int index
            symbol: "letter_" + storeroom.letters[index]
            size: 12
            cx: -6 + (index - 2) * 12
            cy: 370
            paintColor: storeroom.shelfColor
            lightColor: storeroom.shelfColor
            insertState: index < storeroom.letterCount ? "done" : "off"
        }
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(-6, 392)
        along: 0.6
        tint: storeroom.shelfColor
        wanted: storeroom.lit && storeroom.letterCount < storeroom.letters.length
    }

    Repeater {
        model: [Qt.vector2d(-72, 314), Qt.vector2d(58, 312)]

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

    Wall {
        positionA: Qt.vector2d(-172, -20)
        positionB: Qt.vector2d(-139, -8)
        fillColor: storeroom.ringColor
    }

    LoopLane {
        id: ropeLoop
        entry: storeroom.ringPoint(36, 170)
        exit: storeroom.ringPoint(36, 180)
        sensorRadius: 16
        windowMs: 6000
        needed: 3
        active: storeroom.lit && !storeroom.hasRope
        questId: "f2.loop"
        symbol: "rope"
        symbolPosition: storeroom.ringCentre
        symbolSize: 42
        insertState: storeroom.hasRope ? "done" : (storeroom.lit ? "ready" : "off")
        score: 10
        onCompleted: storeroom.ropeDone()
    }

    ProgressDots {
        n: ropeLoop.needed
        count: storeroom.hasRope ? ropeLoop.needed : Math.min(ropeLoop.passes, ropeLoop.needed)
        color: storeroom.ringColor
        x: storeroom.ringCentre.x - width / 2
        y: 16 - height / 2
    }

    ShotArrow {
        flipperSide: -1
        to: storeroom.ringPoint(58, -60)
        along: 0.7
        tint: storeroom.ringColor
        wanted: storeroom.lit && !storeroom.hasRope
    }

    Mover {
        from: Qt.vector2d(30, 258)
        to: Qt.vector2d(95, 258)
        bodyWidth: 36
        bodyHeight: 16
        symbol: "mouse_hole"
        symbolSize: 30
        symbolColor: Theme.paint
        questId: "f2.mouse"
        soundName: "chime_2"
    }
}

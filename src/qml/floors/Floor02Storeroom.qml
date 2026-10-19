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
    lampPosition: Qt.point(140, 114)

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
    readonly property vector2d ringCentre: Qt.vector2d(-112, 15)
    readonly property vector2d hookPivot: Qt.vector2d(140, 180)
    readonly property real hookLength: 66
    readonly property real swingHalf: 0.4
    readonly property vector2d lampSpot: Qt.vector2d(140, 114)
    readonly property vector2d mouseCentre: Qt.vector2d(145, 30)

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

    Mover {
        id: lampSwing
        arc: true
        center: storeroom.hookPivot
        arcRadius: storeroom.hookLength
        arcFrom: -Math.PI / 2 + storeroom.swingHalf
        arcTo: -Math.PI / 2 - storeroom.swingHalf
        speed: 50
        bodyWidth: 30
        bodyHeight: 34
        questId: "f2.lamp"
        soundName: "wood_knock"
    }

    Rectangle {
        readonly property vector2d hang: Qt.vector2d(lampSwing.position.x, lampSwing.position.y + 20)
        readonly property real dx: hang.x - storeroom.hookPivot.x
        readonly property real dy: hang.y - storeroom.hookPivot.y

        x: storeroom.hookPivot.x
        y: storeroom.hookPivot.y - 1
        width: Math.sqrt(dx * dx + dy * dy)
        height: 2
        color: Theme.iron
        transformOrigin: Item.Left
        rotation: Math.atan2(dy, dx) * 180 / Math.PI
    }

    Rectangle {
        x: storeroom.hookPivot.x - 4
        y: storeroom.hookPivot.y - 4
        width: 8
        height: 8
        radius: 4
        color: Theme.iron
    }

    Objective {
        id: lampGoal
        step: "f2.lamp"
        symbol: "hook_lamp"
        size: 46
        at: storeroom.lampSpot
        owners: [lampSwing]
        color: storeroom.lampColor
        arrowSide: 1
        aim: storeroom.lampSpot
        along: 0.76
        lockText: "f2.lamp.dark"
    }

    LightWave {
        id: lampWave
        origin: storeroom.lampSpot
        durationMs: 900
        targets: [lampGoal.insert]
    }

    Repeater {
        model: [
            { "x": -64, "letters": "NA", "key": "l", "tilt": -0.12, "glyphs": ["flour_sack", "pot"] },
            { "x": 100, "letters": "FTA", "key": "r", "tilt": 0.12, "glyphs": ["oilcan", "crate", "lockbox"] }
        ]

        Item {
            id: shelf

            required property var modelData
            readonly property vector2d centre: Qt.vector2d(modelData.x, 258)
            readonly property real span: (modelData.letters.length - 1) * 50 + 40

            Rectangle {
                x: shelf.centre.x + Math.sin(shelf.modelData.tilt) * 20 - width / 2
                y: shelf.centre.y - Math.cos(shelf.modelData.tilt) * 20 - height / 2
                width: shelf.span + 16
                height: 7
                radius: 2
                color: Theme.wood
                border.color: storeroom.shelfColor
                border.width: 1
                rotation: shelf.modelData.tilt * 180 / Math.PI
            }

            TargetBank {
                position: shelf.centre
                angle: shelf.modelData.tilt
                spacing: 50
                letters: shelf.modelData.letters
                glyphs: shelf.modelData.glyphs
                glyphSize: 22
                questPrefix: "f2.shelf." + shelf.modelData.key
                persistPrefix: "f2.shelf." + shelf.modelData.key
                targetWidth: 24
                targetHeight: 22
                symbolSize: 20
                symbolOffset: 38
                score: 20
                active: storeroom.lit && !storeroom.hasKerosene
                paintColor: storeroom.shelfColor
                soundName: "wood_knock"
            }
        }
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(100, 240)
        along: 0.6
        tint: storeroom.shelfColor
        wanted: storeroom.lit && !storeroom.hasKerosene
    }

    ShotArrow {
        flipperSide: 1
        to: Qt.vector2d(-64, 240)
        along: 0.6
        tint: storeroom.shelfColor
        wanted: storeroom.lit && !storeroom.hasKerosene
    }

    Bumper {
        position: Qt.vector2d(-150, 185)
        radius: 17
        soft: true
        score: 0
        soundName: "wood_creak"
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
        from: Qt.vector2d(156, 30)
        to: Qt.vector2d(118, 30)
        bodyWidth: 36
        bodyHeight: 16
        symbol: "mouse_hole"
        symbolSize: 30
        symbolColor: Theme.paint
        questId: "f2.mouse"
        soundName: "chime_2"
    }
}

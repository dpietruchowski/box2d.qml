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
    readonly property int canCount: {
        Quest.revision
        return Quest.count("f2.kerosene")
    }
    readonly property int canTotal: 5
    readonly property color lampColor: Theme.amber
    readonly property color shelfColor: Theme.spark
    readonly property color ringColor: Theme.ochre
    readonly property vector2d ringCentre: Qt.vector2d(-112, 15)
    readonly property vector2d hookPivot: Qt.vector2d(140, 158)
    readonly property real hookLength: 44
    readonly property real swingHalf: 0.4
    readonly property vector2d lampSpot: Qt.vector2d(140, 114)
    readonly property vector2d hookSymbolSpot: Qt.vector2d(140, 200)
    readonly property vector2d gaugeSpot: Qt.vector2d(4, 192)
    readonly property vector2d spoolSpot: Qt.vector2d(-112, 125)
    readonly property vector2d mouseCentre: Qt.vector2d(119, -4)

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
        if (!lit || canCount >= canTotal)
            return
        const now = Quest.add("f2.kerosene", 1, canTotal)
        sound("chime_1")
        Narrator.meter(qsTr("NAFTA"), now, canTotal)
        if (now < canTotal) {
            say("f2.cans." + now)
            return
        }
        Quest.give("kerosene")
        sound("item_get")
        haptic("item_get")
        points(500, gaugeSpot)
        say("f2.kerosene")
    }

    function ropeDone() {
        if (hasRope)
            return
        Quest.add("f2.ropes", ropeLoop.needed, ropeLoop.needed)
        Quest.give("rope")
        sound("item_get")
        haptic("item_get")
        points(500, spoolSpot)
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

    readonly property var canIds: ["f2.shelf.l.0", "f2.shelf.l.1", "f2.shelf.r.0", "f2.shelf.r.1", "f2.shelf.r.2"]

    Component.onCompleted: register("f2.shelf", shelfProxy)

    QtObject {
        id: shelfProxy

        function simulateHit() {
            const next = storeroom.canIds.find(id => !Quest.has(id))
            if (next)
                storeroom.simulate(next)
        }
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
        drawBody: false
        questId: "f2.lamp"
        soundName: "wood_knock"
    }

    Item {
        z: 1

        Decal {
            symbol: storeroom.lit ? "storm_lantern" : "lantern_dark"
            size: 26
            owners: [lampSwing]
            cx: lampSwing.position.x
            cy: lampSwing.position.y
            color: storeroom.lit ? storeroom.lampColor : Theme.paint
        }
    }

    Rectangle {
        readonly property vector2d hang: Qt.vector2d(lampSwing.position.x, lampSwing.position.y + 16)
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
        symbol: "lamp"
        size: 48
        at: storeroom.hookSymbolSpot
        color: storeroom.lampColor
        arrowSide: 1
        aim: storeroom.lampSpot
        along: 0.74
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
            { "x": -64, "cans": ["can", "can"], "key": "l", "tilt": -0.12 },
            { "x": 100, "cans": ["can", "can", "can"], "key": "r", "tilt": 0.12 }
        ]

        Item {
            id: shelf

            required property var modelData
            readonly property vector2d centre: Qt.vector2d(modelData.x, 258)
            readonly property real span: (modelData.cans.length - 1) * 50 + 40

            Rectangle {
                x: shelf.centre.x + Math.sin(shelf.modelData.tilt) * 15 - width / 2
                y: shelf.centre.y - Math.cos(shelf.modelData.tilt) * 15 - height / 2
                width: shelf.span + 16
                height: 6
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
                symbols: shelf.modelData.cans
                inserts: false
                glyphs: ["kerosene"]
                glyphSize: 20
                glyphColor: storeroom.lit ? storeroom.shelfColor : Theme.imprint
                questPrefix: "f2.shelf." + shelf.modelData.key
                persistPrefix: "f2.shelf." + shelf.modelData.key
                targetWidth: 24
                targetHeight: 22
                symbolOffset: 38
                score: 20
                active: storeroom.lit && !storeroom.hasKerosene
                announceBlocked: !storeroom.lit
                soundName: "wood_knock"
                onBlocked: storeroom.sayLock("f2.shelf.dark")
            }
        }
    }

    LevelSymbol {
        symbol: "kerosene_gauge"
        size: 48
        at: storeroom.gaugeSpot
        color: storeroom.shelfColor
        steps: storeroom.canTotal
        count: storeroom.canCount
        region: Qt.rect(10, 22, 40, 34)
        insertState: storeroom.hasKerosene ? "lit" : (storeroom.lit ? "ready" : "off")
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
        id: sack
        position: Qt.vector2d(-150, 185)
        radius: 17
        soft: true
        score: 0
        capped: false
        color: "transparent"
        rimColor: "transparent"
        soundName: "wood_creak"
    }

    Repeater {
        model: 24

        RopeWall {
            required property int index
            positionA: storeroom.ringPoint(58, -20 + index * 280 / 24)
            positionB: storeroom.ringPoint(58, -20 + (index + 1) * 280 / 24)
        }
    }

    LoopLane {
        id: ropeLoop
        entry: storeroom.ringPoint(36, 170)
        exit: storeroom.ringPoint(36, 180)
        sensorRadius: 16
        windowMs: 0
        needed: 3
        showDots: false
        showMarks: false
        active: storeroom.lit && !storeroom.hasRope
        questId: "f2.loop"
        score: 10
        onCompleted: storeroom.ropeDone()
    }

    Item {
        z: Theme.zArt + 1

        Rectangle {
            x: storeroom.ringPoint(58, 90).x - 3.5
            y: storeroom.ringPoint(58, 90).y - 3.5
            width: 7
            height: storeroom.spoolSpot.y - 26 -storeroom.ringPoint(58, 90).y
            color: Theme.ochre
            border.width: 1
            border.color: Theme.wood
        }

        Repeater {
            model: 5

            Rectangle {
                required property int index

                x: storeroom.ringPoint(58, 90).x - 3.5
                y: storeroom.ringPoint(58, 90).y + 2 + index * 5
                width: 7
                height: 1.5
                rotation: 40
                color: Theme.wood
            }
        }
    }

    LevelSymbol {
        symbol: "spool_core"
        size: 48
        at: storeroom.spoolSpot
        color: storeroom.ringColor
        steps: ropeLoop.needed
        count: storeroom.hasRope ? ropeLoop.needed : Math.min(ropeLoop.passes, ropeLoop.needed)
        region: Qt.rect(11, 18, 42, 28)
        grow: true
        insertState: storeroom.hasRope ? "lit" : (storeroom.lit ? "ready" : "off")
    }

    ShotArrow {
        flipperSide: -1
        to: storeroom.ringPoint(58, -90)
        along: 0.7
        tint: storeroom.ringColor
        wanted: storeroom.lit && !storeroom.hasRope
    }

    Mover {
        id: mouse
        from: Qt.vector2d(131, -4)
        to: Qt.vector2d(101, -4)
        bodyWidth: 34
        bodyHeight: 18
        drawBody: false
        questId: "f2.mouse"
        soundName: "chime_2"
    }

    Item {
        z: 1
        x: mouse.position.x
        y: mouse.position.y
        transform: Scale { xScale: -mouse.heading }

        Decal {
            symbol: "mouse"
            size: 22
            owners: [mouse]
            cx: 0
            cy: 0
            color: Theme.paint
        }
    }

    Item {
        z: 1

        Decal {
            symbol: "flour_sack"
            size: 30
            owners: [sack]
            cx: -150
            cy: 185
            color: Theme.paint
            opacity: 0.8
        }
    }
}

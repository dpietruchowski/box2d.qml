import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: kitchen

    index: 3
    lampPosition: Qt.point(-70, -40)

    readonly property int woodNeeded: 12
    readonly property int wood: {
        Quest.revision
        return Quest.count("f3.firewood")
    }
    readonly property bool woodFull: wood >= woodNeeded
    readonly property bool mugSeen: {
        Quest.revision
        return Quest.has("f3.mug")
    }
    readonly property bool catFound: {
        Quest.revision
        return Quest.has("f3.cat")
    }
    readonly property bool kettleBlown: {
        Quest.revision
        return Quest.has("f3.kettle")
    }
    readonly property color potColor: Theme.ochre
    readonly property color stoveColor: Theme.warn
    readonly property color mugColor: Theme.amber
    readonly property color kettleColor: Qt.lighter(Theme.sea, 1.7)
    readonly property color catColor: Theme.paint
    readonly property var potSpecs: [Qt.vector2d(-70, 190), Qt.vector2d(-15, 235), Qt.vector2d(135, 190)]
    readonly property vector2d potCentre: Qt.vector2d(-15, 205)
    readonly property vector2d stoveCentre: Qt.vector2d(-70, -40)
    readonly property vector2d woodSpot: Qt.vector2d(-72, 57)
    readonly property real woodSize: 13
    readonly property real woodStep: 14
    readonly property real woodRise: 12.5
    readonly property vector2d mugSpot: Qt.vector2d(-148, 110)
    readonly property vector2d catCentre: Qt.vector2d(20, 100)
    readonly property vector2d kettleCentre: Qt.vector2d(160, 60)
    readonly property vector2d kettleSpot: Qt.vector2d(160, 126)
    readonly property int kettleBoil: 3
    property int kettleTurns: 0

    function addWood() {
        if (woodFull)
            return
        const now = Quest.add("f3.firewood", 1, woodNeeded)
        Narrator.meter(qsTr("DREWNO"), now, woodNeeded)
        if (now < woodNeeded)
            return
        sound("chime_chord")
        haptic("item_get")
        points(200, potCentre)
        say("f3.wood.full")
    }

    function stoveHit() {
        if (lit)
            return
        if (!stoveGoal.ready) {
            stoveGoal.sayLock()
            return
        }
        Quest.lightFloor(3)
        sound("chime_chord")
        haptic("light_on")
        points(500, stoveCentre)
        stoveWave.play()
        say("f3.stove.lit")
    }

    function mugHit() {
        if (mugSeen)
            return
        if (!kettleBlown) {
            sayLock("f3.mug.cold")
            return
        }
        Quest.set("f3.mug")
        sound("chime_chord")
        haptic("item_get")
        mugWave.play()
        say("f3.mug")
    }

    function kettleHit() {
        if (!lit)
            return
        kettleTurns += 1
        if (kettleTurns % kettleBoil !== 0)
            return
        frame.chargeKickback()
        haptic("item_get")
        if (kettleBlown)
            return
        Quest.set("f3.kettle")
        points(200, kettleCentre)
        kettleWave.play()
        say("f3.kettle")
    }

    function catHit() {
        if (catFound)
            return
        Quest.set("f3.cat")
        haptic("hit")
        points(150, catCentre)
        say("f3.cat")
    }

    onQuestHit: function(questId) {
        if (questId === "f3.pots")
            addWood()
        else if (questId === "f3.stove")
            stoveHit()
        else if (questId === "f3.mug")
            mugHit()
        else if (questId === "f3.kettle")
            kettleHit()
        else if (questId === "f3.cat" && lit)
            catHit()
    }

    Repeater {
        model: 3

        Bumper {
            required property int index

            position: kitchen.potSpecs[index]
            radius: 17
            soft: true
            capped: false
            score: 10
            color: Theme.ochre
            questId: "f3.pots"
            soundName: "bump"
        }
    }

    Repeater {
        model: 3

        Item {
            required property int index

            z: 1

            Rectangle {
                x: kitchen.potSpecs[index].x - 12
                y: kitchen.potSpecs[index].y - 12
                width: 24
                height: 24
                radius: 12
                color: "transparent"
                border.width: 2
                border.color: Theme.wood
            }

            Rectangle {
                x: kitchen.potSpecs[index].x - 6
                y: kitchen.potSpecs[index].y - 6
                width: 12
                height: 12
                radius: 6
                color: "transparent"
                border.width: 1.5
                border.color: Theme.wood
            }
        }
    }

    LightPool {
        radius: 48
        x: kitchen.woodSpot.x - radius
        y: kitchen.woodSpot.y + kitchen.woodRise - radius
        color: kitchen.potColor
        strength: 0.5
        visible: kitchen.woodFull
    }

    Item {
        z: Theme.zArt + 1

        Repeater {
            model: kitchen.woodNeeded

            Rectangle {
                required property int index
                readonly property int row: index < 5 ? 0 : (index < 9 ? 1 : 2)
                readonly property int rowStart: [0, 5, 9][row]
                readonly property int rowCount: [5, 4, 3][row]
                readonly property bool filled: index < kitchen.wood

                width: kitchen.woodSize
                height: width
                radius: width / 2
                x: kitchen.woodSpot.x + (index - rowStart - (rowCount - 1) / 2) * kitchen.woodStep - width / 2
                y: kitchen.woodSpot.y + row * kitchen.woodRise - height / 2
                color: filled ? kitchen.potColor : "transparent"
                opacity: filled ? 0.95 : 0.5
                border.width: 1.5
                border.color: kitchen.potColor

                Behavior on opacity { NumberAnimation { duration: 250 } }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.72
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 1.2
                    border.color: filled ? Theme.wood : kitchen.potColor
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.34
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: filled ? Theme.wood : kitchen.potColor
                }
            }
        }
    }

    ShotArrow {
        flipperSide: 1
        to: kitchen.potSpecs[1]
        along: 0.76
        tint: kitchen.potColor
        wanted: !kitchen.woodFull
    }

    KickoutHole {
        id: stoveHole
        position: kitchen.stoveCentre
        radius: 22
        questId: "f3.stove"
        score: 0
        ejectVelocity: Qt.vector2d(38, -250)
    }

    Objective {
        id: stoveGoal
        step: "f3.stove"
        symbol: "stove"
        size: 48
        at: kitchen.stoveCentre
        owners: [stoveHole]
        color: kitchen.stoveColor
        arrowSide: -1
        aim: kitchen.stoveCentre
        along: 0.722
        lockText: kitchen.woodFull ? "f3.stove.dark" : "f3.hint.pots"
    }

    LightWave {
        id: stoveWave
        origin: kitchen.stoveCentre
        durationMs: 900
        targets: [stoveGoal.insert, kettleGauge.insert, catGoal.insert]
    }

    StandupTarget {
        id: mugTarget
        position: Qt.vector2d(kitchen.mugSpot.x - 3.4, kitchen.mugSpot.y - 6.8)
        targetWidth: 38
        targetHeight: 45
        ridged: false
        bodyColor: Theme.clear
        edgeColor: Theme.clear
        questId: "f3.mug"
        score: 150
        lightColor: kitchen.mugColor
        soundName: "wood_knock"
    }

    Insert {
        id: mugIcon
        symbol: kitchen.mugSeen ? "mug_full" : "mug"
        size: 48
        cx: kitchen.mugSpot.x
        cy: kitchen.mugSpot.y
        owners: [mugTarget]
        insertState: kitchen.mugSeen ? "lit" : (kitchen.kettleBlown ? "ready" : "off")
        paintColor: kitchen.mugColor
        lightColor: kitchen.mugColor
    }

    LightWave {
        id: kettleWave
        origin: kitchen.kettleSpot
        durationMs: 700
        targets: [mugIcon]
    }

    Item {
        id: stairsFlare

        readonly property string symbol: "stairs"
        readonly property real size: 36
        readonly property color lightColor: Theme.stairs

        x: kitchen.frame.stairsIcon.x
        y: kitchen.frame.stairsIcon.y
    }

    LightWave {
        id: mugWave
        origin: kitchen.mugSpot
        durationMs: 900
        targets: [stairsFlare]
    }

    Repeater {
        model: [
            { "x": -195.5, "charged": kitchen.frame.leftKickbackCharged },
            { "x": 195.5, "charged": kitchen.frame.rightKickbackCharged }
        ]

        Insert {
            required property var modelData

            visible: kitchen.kettleBlown
            symbol: "kettle"
            size: 20
            cx: modelData.x
            cy: -290
            insertState: modelData.charged ? "lit" : "off"
            paintColor: kitchen.kettleColor
            lightColor: kitchen.kettleColor
        }
    }

    ShotArrow {
        flipperSide: 1
        to: kitchen.mugSpot
        along: 0.85
        tint: kitchen.mugColor
        wanted: kitchen.kettleBlown && !kitchen.mugSeen
    }

    Spinner {
        id: kettleSpinner
        pivotPosition: kitchen.kettleCentre
        length: 40
        thickness: 6
        angularDamping: 0.2
        turnAngle: Math.PI
        score: 0
        soundName: "kettle_whistle"
        questId: "f3.kettle"
    }

    LevelSymbol {
        id: kettleGauge
        symbol: "kettle"
        size: 48
        at: kitchen.kettleSpot
        color: kitchen.kettleColor
        steps: kitchen.kettleBoil
        count: kitchen.kettleBlown ? kitchen.kettleBoil : kitchen.kettleTurns % kitchen.kettleBoil
        region: Qt.rect(14, 30, 36, 24)
        insertState: kitchen.kettleBlown ? "lit" : (kitchen.lit ? "ready" : "off")
    }

    ShotArrow {
        flipperSide: 1
        to: kitchen.kettleCentre
        along: 0.692
        tint: kitchen.kettleColor
        wanted: kitchen.lit && !kitchen.kettleBlown
    }

    Rollover {
        id: catPad
        position: kitchen.catCentre
        radius: 18
        questId: "f3.cat"
        latch: false
        marked: false
        soundName: kitchen.lit ? "chime_up" : ""
        score: 0
    }

    Objective {
        id: catGoal
        step: "f3.cat"
        symbol: kitchen.lit ? "cat_sit" : "cat"
        size: 48
        at: kitchen.catCentre
        owners: [catPad]
        color: kitchen.catColor
        arrowSide: -1
        aim: kitchen.catCentre
        along: 0.88
    }
}

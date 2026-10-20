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
    readonly property color woodColor: Theme.ochre
    readonly property color stoveColor: Theme.warn
    readonly property color mugColor: Theme.amber
    readonly property color kettleColor: "#E0953A"
    readonly property color catColor: Theme.paint
    readonly property var basketSpots: [Qt.vector2d(-100, 182), Qt.vector2d(-15, 244), Qt.vector2d(135, 190)]
    readonly property vector2d basketCentre: Qt.vector2d(-10, 215)
    readonly property vector2d stoveCentre: Qt.vector2d(-70, -40)
    readonly property vector2d stoveMouth: stove.mouthPosition
    readonly property vector2d woodSpot: Qt.vector2d(-72, 62)
    readonly property real woodSize: 16
    readonly property real woodStep: 17
    readonly property real woodRise: 15
    readonly property vector2d mugSpot: Qt.vector2d(-140, 110)
    readonly property vector2d catCentre: Qt.vector2d(50, 100)
    readonly property vector2d kettleCentre: Qt.vector2d(160, 60)
    readonly property vector2d kettleSpot: Qt.vector2d(160, 126)
    readonly property int kettleBoil: 3
    property int kettleTurns: 0

    function woodAdded(count, at) {
        points(10, at)
        Narrator.meter(qsTr("DREWNO"), count, woodNeeded)
        if (count < woodNeeded)
            return
        sound("chime_chord")
        haptic("item_get")
        points(200, basketCentre)
        say("f3.wood.full")
    }

    function stoveHit() {
        if (lit || !stoveGoal.ready)
            return
        Quest.lightFloor(3)
        sound("chime_chord")
        haptic("light_on")
        points(500, stoveCentre)
        stoveWave.play()
        say("f3.stove.lit")
    }

    function mugHit() {
        if (mugSeen || !kettleBlown)
            return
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
        if (questId === "f3.kettle")
            kettleHit()
        else if (questId === "f3.cat" && lit)
            catHit()
    }

    PropArt {
        z: Theme.zArt
        position: Qt.vector2d(0, -150)
        artWidth: 250
        artHeight: 156
        image: "f3_inlay"
        opacity: 0.42
    }

    Repeater {
        model: 3

        TableProp {
            required property int index

            position: kitchen.basketSpots[index]
            artWidth: 80
            artHeight: 80
            art: ["f3_woodbasket", "f3_woodbasket_1", "f3_woodbasket_2", "f3_woodbasket_3"]
            stageAt: [4, 8, kitchen.woodNeeded]
            parts: [{ points: [[-16, -38], [16, -38], [38, -16], [38, 16], [16, 38], [-16, 38], [-38, 16], [-38, -16]] }]
            kickSpeed: 500
            breaks: false
            showLamps: false
            questId: "f3.pots"
            counter: "f3.firewood"
            needed: kitchen.woodNeeded
            lightColor: kitchen.woodColor
            onStruck: (count, at) => kitchen.woodAdded(count, at)
        }
    }

    LightPool {
        radius: 58
        x: kitchen.woodSpot.x - radius
        y: kitchen.woodSpot.y + kitchen.woodRise - radius
        color: kitchen.woodColor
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
                color: filled ? kitchen.woodColor : "transparent"
                opacity: filled ? 0.95 : 0.5
                border.width: 1.5
                border.color: kitchen.woodColor

                Behavior on opacity { NumberAnimation { duration: 250 } }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.72
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 1.2
                    border.color: filled ? Theme.wood : kitchen.woodColor
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.34
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: filled ? Theme.wood : kitchen.woodColor
                }
            }
        }
    }

    ShotArrow {
        flipperSide: 1
        to: kitchen.basketSpots[1]
        along: 0.83
        tint: kitchen.woodColor
        wanted: !kitchen.woodFull
    }

    PropInlet {
        id: stove
        position: kitchen.stoveCentre
        artWidth: 103
        artHeight: 115
        art: kitchen.lit ? ["f3_stove_lit"] : (stoveGoal.ready ? ["f3_stove_open"] : ["f3_stove_closed"])
        parts: [
            { points: [[-49, -58], [-29, -58], [-29, 35], [-50, 35]] },
            { points: [[29, -58], [49, -58], [50, 35], [29, 35]] },
            { points: [[-29, -12], [29, -12], [29, 35], [-29, 35]] }
        ]
        closedParts: [{ points: [[-29, -58], [29, -58], [29, -12], [-29, -12]] }]
        mouth: Qt.vector2d(0, -36)
        mouthRadius: 24
        active: stoveGoal.ready
        ejectVelocity: Qt.vector2d(38, -250)
        showLamps: false
        lightColor: kitchen.stoveColor
        questId: "f3.stove"
        onEntered: kitchen.stoveHit()
        onBlocked: stoveGoal.sayLock()
    }

    Objective {
        id: stoveGoal
        step: "f3.stove"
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
        targets: [kettleArt, catArt]
    }

    TableProp {
        id: mug
        position: kitchen.mugSpot
        artWidth: 68
        artHeight: 68
        art: ["f3_mug_empty", "f3_mug_full"]
        stageAt: [1]
        parts: [{ points: [[-20, -29], [20, -29], [31, -17], [31, 17], [20, 29], [-20, 29], [-31, 17], [-31, -17]] }]
        breaks: false
        needed: 1
        external: kitchen.mugSeen ? 1 : 0
        active: kitchen.kettleBlown
        showLamps: false
        kickSpeed: 250
        lightColor: kitchen.mugColor
        questId: "f3.mug"
        onStruck: kitchen.mugHit()
        onBlocked: kitchen.sayLock("f3.mug.cold")
    }

    LightWave {
        id: kettleWave
        origin: kitchen.kettleSpot
        durationMs: 700
        targets: [mug]
    }

    LightWave {
        id: mugWave
        origin: kitchen.mugSpot
        durationMs: 900
        targets: [kitchen.frame.stairsArt]
    }

    ShotArrow {
        flipperSide: 1
        to: kitchen.mugSpot
        along: 0.88
        tint: kitchen.mugColor
        wanted: kitchen.kettleBlown && !kitchen.mugSeen
    }

    Spinner {
        id: kettleSpinner
        pivotPosition: kitchen.kettleCentre
        color: "#C48A3C"
        length: 50
        thickness: 7
        angularDamping: 0.2
        turnAngle: Math.PI
        score: 0
        soundName: "kettle_whistle"
        questId: "f3.kettle"
    }

    PropArt {
        id: kettleArt
        position: kitchen.kettleSpot
        artWidth: 72
        artHeight: 75
        image: "f3_kettle_" + (kitchen.kettleBlown ? kitchen.kettleBoil : kitchen.kettleTurns % kitchen.kettleBoil)
        lightColor: kitchen.kettleColor
    }

    ShotArrow {
        flipperSide: 1
        to: kitchen.kettleCentre
        along: 0.9
        tint: kitchen.kettleColor
        wanted: kitchen.lit && !kitchen.kettleBlown
    }

    Rollover {
        id: catPad
        position: kitchen.catCentre
        radius: 28
        questId: "f3.cat"
        latch: false
        marked: false
        soundName: kitchen.lit ? "chime_up" : ""
        score: 0
    }

    PropArt {
        id: catArt
        position: kitchen.catCentre
        artWidth: 72
        artHeight: 68
        image: kitchen.catFound ? "f3_cat_found" : (kitchen.lit ? "f3_cat_sit" : "f3_cat_sleep")
        lightColor: kitchen.catColor
    }

    Objective {
        id: catGoal
        step: "f3.cat"
        color: kitchen.catColor
        arrowSide: -1
        aim: kitchen.catCentre
        along: 0.88
    }
}

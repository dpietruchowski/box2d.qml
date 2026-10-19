import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: kitchen

    index: 3
    lampPosition: Qt.point(-83, -40)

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
    readonly property vector2d stoveCentre: Qt.vector2d(-83, -40)
    readonly property vector2d woodSpot: Qt.vector2d(-83, 95)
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
        kickbackFlash.restart()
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
        else if (questId === "f3.cat")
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

    Insert {
        symbol: "firewood"
        size: 48
        cx: kitchen.woodSpot.x
        cy: kitchen.woodSpot.y
        insertState: kitchen.woodFull ? "lit" : "off"
        paintColor: kitchen.potColor
        lightColor: kitchen.potColor
    }

    Item {
        z: Theme.zArt + 1

        Repeater {
            model: kitchen.woodNeeded

            Rectangle {
                required property int index
                readonly property real unit: 48 * Theme.symbolScale / 64
                readonly property bool filled: index < kitchen.wood

                width: 7.5 * unit
                height: width
                radius: width / 2
                x: kitchen.woodSpot.x - 24 * Theme.symbolScale + (20 + (index % 4) * 8) * unit - width / 2
                y: kitchen.woodSpot.y - 24 * Theme.symbolScale + (64 - (50 - Math.floor(index / 4) * 10)) * unit - height / 2
                color: filled ? kitchen.potColor : "transparent"
                opacity: filled ? 0.85 : 0.4
                border.width: 1.5
                border.color: kitchen.potColor

                Behavior on opacity { NumberAnimation { duration: 250 } }
            }
        }
    }

    ShotArrow {
        flipperSide: 1
        to: kitchen.potSpecs[1]
        along: 0.897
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
        position: kitchen.mugSpot
        targetWidth: 30
        targetHeight: 40
        bodyColor: "transparent"
        edgeColor: kitchen.mugSeen ? kitchen.mugColor : Qt.alpha(kitchen.mugColor, 0.4)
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
        id: kickbackFlash

        function restart() { flash.restart() }

        z: Theme.zArt + 1
        opacity: 0

        Repeater {
            model: [-195.5, 195.5]

            LightPool {
                required property real modelData

                radius: 40
                x: modelData - radius
                y: -318 - radius
                color: kitchen.kettleColor
                strength: 0.6
            }
        }

        SequentialAnimation {
            id: flash
            NumberAnimation { target: kickbackFlash; property: "opacity"; to: 1; duration: 150 }
            PauseAnimation { duration: 500 }
            NumberAnimation { target: kickbackFlash; property: "opacity"; to: 0; duration: 700 }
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

    KickoutHole {
        id: catHole
        position: kitchen.catCentre
        radius: 18
        questId: "f3.cat"
        active: kitchen.lit && !kitchen.catFound
        soundName: "chime_up"
        score: 0
        ejectVelocity: Qt.vector2d(35, -300)
    }

    Objective {
        id: catGoal
        step: "f3.cat"
        symbol: kitchen.lit ? "cat_sit" : "cat"
        size: 48
        at: kitchen.catCentre
        owners: [catHole]
        color: kitchen.catColor
        arrowSide: -1
        aim: kitchen.catCentre
        along: 0.88
    }
}

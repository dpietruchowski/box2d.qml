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
    readonly property color potColor: Theme.spark
    readonly property color stoveColor: Theme.warn
    readonly property color mugColor: Theme.amber
    readonly property color kettleColor: Theme.sea
    readonly property color catColor: Theme.ochre
    readonly property var potSpecs: [Qt.vector2d(-70, 190), Qt.vector2d(-15, 235), Qt.vector2d(135, 190)]
    readonly property vector2d potCentre: Qt.vector2d(-15, 205)
    readonly property vector2d stoveCentre: Qt.vector2d(-83, -40)
    readonly property vector2d mugSpot: Qt.vector2d(-165, 110)
    readonly property vector2d catCentre: Qt.vector2d(20, 100)
    readonly property vector2d kettleCentre: Qt.vector2d(160, 60)
    readonly property int kettleBoil: 3
    property bool kettleBlown: false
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
        if (kettleBlown)
            return
        kettleBlown = true
        points(200, kettleCentre)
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

    Bumper {
        id: pot0
        position: kitchen.potSpecs[0]
        radius: 17
        soft: true
        score: 10
        color: Theme.iron
        questId: "f3.pots"
        soundName: "bump"
    }

    Bumper {
        id: pot1
        position: kitchen.potSpecs[1]
        radius: 17
        soft: true
        score: 10
        color: Theme.iron
        questId: "f3.pots"
        soundName: "bump"
    }

    Bumper {
        id: pot2
        position: kitchen.potSpecs[2]
        radius: 17
        soft: true
        score: 10
        color: Theme.iron
        questId: "f3.pots"
        soundName: "bump"
    }

    Repeater {
        model: [pot0, pot1, pot2]

        Objective {
            required property var modelData
            required property int index

            step: "f3.pots"
            symbol: "pot"
            size: 36
            at: kitchen.potSpecs[index]
            owners: [modelData]
            color: kitchen.potColor
            arrowSide: index === 1 ? 1 : 0
            aim: kitchen.potSpecs[index]
            along: 0.897
        }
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
        size: 64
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
        targets: [stoveGoal.insert, kettleInsert, catGoal.insert]
    }

    StandupTarget {
        id: mugTarget
        position: kitchen.mugSpot
        targetWidth: 12
        targetHeight: 54
        questId: "f3.mug"
        score: 150
        lit: kitchen.mugSeen
        lightColor: kitchen.mugColor
        soundName: "wood_knock"
    }

    Objective {
        step: "f3.mug"
        symbol: "mug"
        size: 40
        at: Qt.vector2d(kitchen.mugSpot.x + 18, kitchen.mugSpot.y)
        owners: [mugTarget]
        color: kitchen.mugColor
        arrowSide: 1
        aim: Qt.vector2d(kitchen.mugSpot.x + 6, kitchen.mugSpot.y)
        along: 0.85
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

    Insert {
        id: kettleInsert
        symbol: "kettle"
        size: 50
        cx: kitchen.kettleCentre.x
        cy: kitchen.kettleCentre.y
        owners: [kettleSpinner]
        insertState: kitchen.kettleBlown ? "lit" : (kitchen.lit ? "ready" : "off")
        paintColor: kitchen.kettleColor
        lightColor: kitchen.kettleColor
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
        symbol: "cat"
        size: 44
        at: kitchen.catCentre
        owners: [catHole]
        color: kitchen.catColor
        arrowSide: -1
        aim: kitchen.catCentre
        along: 0.88
    }
}

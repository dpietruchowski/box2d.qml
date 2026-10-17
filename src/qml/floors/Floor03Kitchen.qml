import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: kitchen

    index: 3
    lampPosition: Qt.point(-62, 90)

    readonly property int woodNeeded: 12
    readonly property int wood: {
        Quest.revision
        return Quest.count("f3.firewood")
    }
    readonly property bool woodFull: wood >= woodNeeded
    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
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
    readonly property var potSpecs: [Qt.vector2d(-46, 322), Qt.vector2d(34, 354), Qt.vector2d(80, 306)]
    readonly property vector2d potCentre: Qt.vector2d(23, 327)
    readonly property vector2d stoveCentre: Qt.vector2d(-62, 90)
    readonly property vector2d mugSpot: Qt.vector2d(-162, 205)
    readonly property vector2d mugCentre: Qt.vector2d(-146, 250)
    readonly property vector2d catCentre: Qt.vector2d(-24, 190)
    readonly property vector2d kettleCentre: Qt.vector2d(92, 30)
    readonly property vector2d stairsCentre: Qt.vector2d(-135, 425)
    readonly property int lockRepeatMs: 20000
    property var lockSaid: ({})
    property bool kettleBlown: false

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

    function arrowEnds(x, y, angleDeg, length) {
        const a = angleDeg * Math.PI / 180
        const dx = Math.cos(a) * length / 2
        const dy = Math.sin(a) * length / 2
        return { start: Qt.vector2d(x - dx, y - dy), end: Qt.vector2d(x + dx, y + dy) }
    }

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
        if (!woodFull) {
            sayLock("f3.hint.pots")
            return
        }
        if (!hasMatches) {
            sayLock("f3.stove.dark")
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
        say("f3.mug")
    }

    function kettleHit() {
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

    Connections {
        target: Quest

        function onStairsOpened(floor) {
            if (floor === kitchen.index) {
                kitchen.points(150, kitchen.stairsCentre)
                kitchen.say("f3.stairs.open")
            }
        }
    }

    Repeater {
        model: kitchen.potSpecs

        Bumper {
            required property vector2d modelData

            position: modelData
            radius: 17
            soft: true
            score: 10
            color: Theme.iron
            symbol: "pot"
            insertSize: 40
            insertState: kitchen.woodFull ? "done" : "ready"
            questId: "f3.pots"
            soundName: "bump"
        }
    }

    ShotArrow {
        flipperSide: 1
        to: Qt.vector2d(34, 354)
        along: 0.897
        tint: kitchen.potColor
        wanted: !kitchen.woodFull
    }

    KickoutHole {
        position: kitchen.stoveCentre
        radius: 22
        questId: "f3.stove"
        score: 0
        ejectVelocity: Qt.vector2d(-220, -280)
    }

    Insert {
        id: stoveInsert
        symbol: "stove"
        size: 64
        cx: kitchen.stoveCentre.x
        cy: kitchen.stoveCentre.y
        insertState: kitchen.lit ? "lit" : (kitchen.woodFull ? "ready" : "off")
        paintColor: kitchen.stoveColor
        lightColor: kitchen.stoveColor
    }

    ShotArrow {
        flipperSide: -1
        to: kitchen.stoveCentre
        along: 0.722
        tint: kitchen.stoveColor
        wanted: kitchen.woodFull && !kitchen.lit
    }

    LightWave {
        id: stoveWave
        origin: kitchen.stoveCentre
        durationMs: 900
        targets: [stoveInsert, kettleInsert, catInsert, stairsInsert]
    }

    StandupTarget {
        position: kitchen.mugSpot
        targetWidth: 12
        targetHeight: 54
        questId: "f3.mug"
        score: 150
        lit: kitchen.mugSeen
        lightColor: kitchen.mugColor
        soundName: "wood_knock"
    }

    Insert {
        symbol: "mug"
        size: 40
        cx: kitchen.mugCentre.x
        cy: kitchen.mugCentre.y
        insertState: kitchen.mugSeen ? "lit" : "off"
        paintColor: kitchen.mugColor
        lightColor: kitchen.mugColor
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(-156, 205)
        along: 0.658
        tint: kitchen.mugColor
        wanted: !kitchen.mugSeen
    }

    KickoutHole {
        position: kitchen.kettleCentre
        radius: 16
        questId: "f3.kettle"
        active: kitchen.lit
        soundName: "kettle_whistle"
        score: 0
        ejectVelocity: Qt.vector2d(-240, -220)
    }

    Insert {
        id: kettleInsert
        symbol: "kettle"
        size: 42
        cx: kitchen.kettleCentre.x
        cy: kitchen.kettleCentre.y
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
        position: kitchen.catCentre
        radius: 18
        questId: "f3.cat"
        active: kitchen.lit && !kitchen.catFound
        soundName: "chime_up"
        score: 0
        ejectVelocity: Qt.vector2d(160, -300)
    }

    Insert {
        id: catInsert
        symbol: "cat"
        size: 44
        cx: kitchen.catCentre.x
        cy: kitchen.catCentre.y
        insertState: kitchen.catFound ? "done" : (kitchen.lit ? "ready" : "off")
        paintColor: kitchen.catColor
        lightColor: kitchen.catColor
    }

    ShotArrow {
        flipperSide: -1
        to: kitchen.catCentre
        along: 0.929
        tint: kitchen.catColor
        wanted: kitchen.lit && !kitchen.catFound
    }

    Insert {
        id: stairsInsert
        symbol: "stairs"
        size: 42
        cx: kitchen.stairsCentre.x
        cy: kitchen.stairsCentre.y
        insertState: kitchen.stairsOpen ? "lit" : "off"
        lightColor: Theme.stairs
    }

    ChaseLights {
        readonly property var ends: kitchen.arrowEnds(-155.3, -113.3, 118.9, 24)

        start: ends.start
        end: ends.end
        count: 3
        color: Theme.stairs
        running: kitchen.lit && !kitchen.stairsOpen
        opacity: running ? 1 : 0.25
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(-161, -103)
        along: 0.97
        tint: Theme.stairs
        wanted: kitchen.lit && !kitchen.stairsOpen
    }

    Insert {
        symbol: "hatch"
        size: 38
        cx: -6
        cy: 462
        insertState: "off"
    }
}

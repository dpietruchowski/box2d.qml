import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: bedroom

    index: 4
    lampPosition: Qt.point(100, 100)

    readonly property bool hasKey: {
        Quest.revision
        return Quest.has("item.key")
    }
    readonly property bool hasLogbook: {
        Quest.revision
        return Quest.has("item.logbook")
    }
    readonly property bool boxOpen: {
        Quest.revision
        return Quest.has("f4.box")
    }
    readonly property color lampColor: Theme.amber
    readonly property color chestColor: Theme.brass
    readonly property color photoColor: Theme.sea
    readonly property vector2d lampSpot: Qt.vector2d(100, 100)
    readonly property vector2d cordEntry: Qt.vector2d(100, -8)
    readonly property vector2d cordExit: Qt.vector2d(100, 58)
    readonly property real cordHalf: 30
    readonly property vector2d chestSpot: Qt.vector2d(10, 100)
    readonly property var photoOrder: [2, 0, 3, 1]
    readonly property var photoSpots: [Qt.vector2d(-66, 312), Qt.vector2d(-98, 256),
                                       Qt.vector2d(-131, 312), Qt.vector2d(-160, 256)]
    readonly property vector2d photoCentre: Qt.vector2d(-115, 284)
    readonly property vector2d cordTop: Qt.vector2d(100, 74)
    readonly property vector2d cordBottom: Qt.vector2d(100, -2)

    function photosCount() {
        let n = 0
        for (let i = 1; i <= 4; ++i)
            if (Quest.has("f4.photo" + i))
                n += 1
        return n
    }

    function lampHit() {
        if (lit)
            return
        if (!lampGoal.ready) {
            lampGoal.sayLock()
            return
        }
        Quest.lightFloor(4)
        sound("match_strike")
        sound("chime_chord")
        sound("light_on")
        haptic("light_on")
        lampWave.play()
        points(500, lampSpot)
        say("f4.lamp.lit")
    }

    function chestHit() {
        if (boxOpen)
            return
        if (!chestGoal.ready) {
            chestGoal.sayLock()
            return
        }
        Quest.use("key")
        Quest.give("logbook")
        Quest.set("f4.box")
        sound("item_get")
        haptic("item_get")
        points(500, chestSpot)
        say("f4.box.open")
    }

    function photoStep(step) {
        const questId = "f4.photo" + step
        if (Quest.has(questId))
            return
        Quest.set(questId)
        sound("bell_small")
        haptic("hit")
        points(50, photoCentre)
        say(questId)
        if (photosCount() >= 4) {
            sound("chime_chord")
            haptic("item_get")
            points(500, photoCentre)
            say("f4.photos.all")
        }
    }

    function photoWrong() {
        sound("bump")
        haptic("hit")
        say("f4.photo.wrong")
    }

    onQuestHit: function(questId) {
        if (questId === "f4.lamp")
            lampHit()
        else if (questId === "f4.box")
            chestHit()
    }

    Component.onCompleted: {
        if (photosCount() >= 4)
            photoSequence.progress = photoOrder.length
    }

    Repeater {
        model: [-1, 1]

        Wall {
            required property int modelData
            positionA: Qt.vector2d(bedroom.cordEntry.x + modelData * bedroom.cordHalf, bedroom.cordEntry.y - 10)
            positionB: Qt.vector2d(bedroom.cordEntry.x + modelData * bedroom.cordHalf, bedroom.cordExit.y + 8)
            fillColor: Theme.iron
        }
    }

    Wall {
        positionA: Qt.vector2d(bedroom.cordEntry.x - bedroom.cordHalf, bedroom.cordEntry.y - 10)
        positionB: Qt.vector2d(bedroom.cordEntry.x - bedroom.cordHalf - 28, bedroom.cordEntry.y - 22)
        fillColor: Theme.iron
    }

    LoopLane {
        id: lampCord
        entry: bedroom.cordEntry
        exit: bedroom.cordExit
        sensorRadius: 20
        passMs: 1500
        windowMs: 0
        needed: 1
        questId: "f4.lamp"
        soundName: "wood_creak"
        score: 0
        showMarks: false
    }

    Item {
        z: Theme.zArt + 1

        Rectangle {
            x: bedroom.cordTop.x - 2
            y: bedroom.cordBottom.y
            width: 4
            height: bedroom.cordTop.y - bedroom.cordBottom.y
            color: Theme.ochre
        }

        Rectangle {
            x: bedroom.cordBottom.x - 6
            y: bedroom.cordBottom.y - 10
            width: 12
            height: 12
            radius: 6
            color: Theme.brass
            border.width: 2
            border.color: Theme.wood
        }
    }

    Objective {
        id: lampGoal
        step: "f4.lamp"
        symbol: "bedside_lamp"
        size: 48
        at: bedroom.lampSpot
        owners: [lampCord]
        color: bedroom.lampColor
        arrowSide: -1
        aim: Qt.vector2d(bedroom.cordEntry.x, bedroom.cordEntry.y + 16)
        along: 0.7
        lockText: "f4.lamp.dark"
    }

    LightWave {
        id: lampWave
        origin: bedroom.lampSpot
        durationMs: 900
        targets: [lampGoal.insert, chestGoal.insert]
    }

    KickoutHole {
        id: chestHole
        position: bedroom.chestSpot
        radius: 18
        score: 0
        questId: "f4.box"
        ejectVelocity: Qt.vector2d(-88, -260)
    }

    Objective {
        id: chestGoal
        step: "f4.box"
        symbol: "lockbox"
        size: 48
        at: bedroom.chestSpot
        owners: [chestHole]
        color: bedroom.chestColor
        arrowSide: 1
        aim: bedroom.chestSpot
        along: 0.9
        lockText: bedroom.hasKey ? "" : "f4.lock.key"
    }

    SequenceTargets {
        id: photoSequence
        positions: bedroom.photoSpots
        symbols: ["photo_ice", "photo_keeper", "photo_kitten", "photo_cutter"]
        pattern: bedroom.photoOrder
        questIds: [0, 1, 2, 3].map(plate => "f4.photo" + (bedroom.photoOrder.indexOf(plate) + 1))
        followNext: true
        symbolOnTarget: true
        bodyColor: "transparent"
        edgeColor: "transparent"
        targetWidth: 36
        targetHeight: 36
        ridged: true
        symbolSize: 48
        lightColor: bedroom.photoColor
        soundName: "bell_small"
        score: 20
        onStepped: function(index, step) { bedroom.photoStep(step) }
        onWrongHit: bedroom.photoWrong()
    }

    ShotArrow {
        flipperSide: -1
        to: bedroom.photoSpots[bedroom.photoOrder[Math.min(photoSequence.progress, 3)]]
        along: 0.76
        tint: bedroom.photoColor
        wanted: !photoSequence.complete
    }

    Bumper {
        position: Qt.vector2d(-8, 215)
        radius: 17
        soft: true
        score: 10
        soundName: "wood_creak"
    }

    Bumper {
        position: Qt.vector2d(88, 215)
        radius: 17
        soft: true
        score: 10
        soundName: "wood_creak"
    }

    Decal {
        symbol: "bed"
        size: 44
        cx: 40
        cy: 215
        color: Theme.imprint
        opacity: 0.35
    }
}

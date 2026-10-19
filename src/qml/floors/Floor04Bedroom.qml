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
    readonly property var photoOrder: [0, 1, 2, 3]
    readonly property real photoTilt: -0.05
    readonly property var photoSpots: [Qt.vector2d(-159, 272.5), Qt.vector2d(-114, 270.2),
                                       Qt.vector2d(-69, 267.9), Qt.vector2d(-24, 265.7)]
    readonly property vector2d rewardSpot: Qt.vector2d(51, 270)
    readonly property vector2d photoCentre: Qt.vector2d(-91, 270)
    readonly property bool photosDone: {
        Quest.revision
        return photosCount() >= 4
    }
    readonly property vector2d cordTop: Qt.vector2d(118, 98)
    readonly property vector2d cordBottom: Qt.vector2d(105, 6)
    readonly property real cordLength: Math.hypot(cordBottom.x - cordTop.x, cordBottom.y - cordTop.y)
    readonly property real cordAngle: Math.atan2(cordBottom.y - cordTop.y, cordBottom.x - cordTop.x) * 180 / Math.PI
    property real cordTug: 0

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
            rewardWave.play()
            say("f4.photos.all")
        }
    }

    function photoWrong() {
        sound("bump")
        haptic("hit")
        say("f4.photo.wrong")
    }

    onQuestHit: function(questId) {
        if (questId === "f4.lamp") {
            cordTugAnimation.restart()
            lampHit()
        } else if (questId === "f4.box")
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
            x: bedroom.cordTop.x
            y: bedroom.cordTop.y - 0.75
            width: bedroom.cordLength + bedroom.cordTug
            height: 1.5
            color: Theme.imprint
            transformOrigin: Item.Left
            rotation: bedroom.cordAngle
        }

        Rectangle {
            x: bedroom.cordBottom.x - 5 + bedroom.cordTug * Math.cos(bedroom.cordAngle * Math.PI / 180)
            y: bedroom.cordBottom.y - 5 + bedroom.cordTug * Math.sin(bedroom.cordAngle * Math.PI / 180) - 4
            width: 10
            height: 10
            radius: 5
            color: Theme.brass
            border.width: 2
            border.color: Theme.wood
        }

        Rectangle {
            x: bedroom.cordBottom.x - 2 + bedroom.cordTug * Math.cos(bedroom.cordAngle * Math.PI / 180)
            y: bedroom.cordBottom.y - 13 + bedroom.cordTug * Math.sin(bedroom.cordAngle * Math.PI / 180)
            width: 4
            height: 6
            radius: 2
            color: Theme.brass
        }
    }

    SequentialAnimation {
        id: cordTugAnimation
        NumberAnimation { target: bedroom; property: "cordTug"; to: 9; duration: 120; easing.type: Easing.OutQuad }
        NumberAnimation { target: bedroom; property: "cordTug"; to: 0; duration: 380; easing.type: Easing.OutBounce }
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
        symbol: bedroom.boxOpen ? "lockbox_open" : "lockbox"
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
        symbols: ["photo_kitten", "photo_ice", "photo_cutter", "photo_keeper"]
        pattern: bedroom.photoOrder
        questIds: [0, 1, 2, 3].map(plate => "f4.photo" + (bedroom.photoOrder.indexOf(plate) + 1))
        followNext: true
        symbolOnTarget: true
        bodyColor: "transparent"
        edgeColor: "transparent"
        angle: bedroom.photoTilt
        targetWidth: 46
        targetHeight: 34
        ridged: false
        symbolSize: 30
        readyLow: 0.5
        readyHigh: 1
        lightColor: bedroom.photoColor
        soundName: "bell_small"
        score: 20
        onStepped: function(index, step) { bedroom.photoStep(step) }
        onWrongHit: bedroom.photoWrong()
    }

    Insert {
        id: rewardFrame
        symbol: "photo_empty"
        size: 30
        cx: bedroom.rewardSpot.x
        cy: bedroom.rewardSpot.y
        insertState: bedroom.photosDone ? "lit" : "off"
        lightColor: bedroom.photoColor
        paintOpacity: 0.55
    }

    LightWave {
        id: rewardWave
        origin: bedroom.photoCentre
        durationMs: 900
        targets: [rewardFrame]
    }

    ShotArrow {
        flipperSide: bedroom.photoSpots[bedroom.photoOrder[Math.min(photoSequence.progress, 3)]].x < -40 ? 1 : -1
        to: bedroom.photoSpots[bedroom.photoOrder[Math.min(photoSequence.progress, 3)]]
        along: 0.88
        tint: bedroom.photoColor
        wanted: !photoSequence.complete
    }

    Bumper {
        position: Qt.vector2d(48, 215)
        radius: 17
        soft: true
        score: 10
        soundName: "wood_creak"
    }

    Bumper {
        position: Qt.vector2d(144, 215)
        radius: 17
        soft: true
        score: 10
        soundName: "wood_creak"
    }

    Decal {
        symbol: "bed"
        size: 44
        cx: 96
        cy: 215
        color: Theme.imprint
        opacity: 0.35
    }
}

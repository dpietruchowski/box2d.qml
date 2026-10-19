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
    readonly property real photoTilt: -0.2
    readonly property var photoOrder: [2, 0, 3, 1]
    readonly property real alarmFastSpeed: 30
    readonly property real alarmRearmSpeed: 10
    property bool alarmArmed: true
    readonly property real photoRow: -107
    readonly property var photoSpots: [-155, -123, -91, -59].map(
        x => Qt.vector2d(x, 265 +(x - photoRow) * Math.tan(photoTilt)))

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
        points(50, Qt.vector2d(-107, 220))
        say(questId)
        if (photosCount() >= 4) {
            sound("chime_chord")
            points(200, Qt.vector2d(-107, 220))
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
        positionB: Qt.vector2d(bedroom.cordEntry.x - bedroom.cordHalf - 28, bedroom.cordEntry.y - 28)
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
    }

    Objective {
        id: lampGoal
        step: "f4.lamp"
        symbol: "bedside_lamp"
        size: 56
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
        size: 52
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
        symbols: ["frame", "frame", "frame", "frame"]
        pattern: bedroom.photoOrder
        questIds: [0, 1, 2, 3].map(plate => "f4.photo" + (bedroom.photoOrder.indexOf(plate) + 1))
        angle: bedroom.photoTilt
        targetWidth: 28
        targetHeight: 12
        ridged: false
        symbolSize: 26
        symbolOffset: 24
        lightColor: bedroom.photoColor
        soundName: "bell_small"
        score: 20
        onStepped: function(index, step) { bedroom.photoStep(step) }
        onWrongHit: bedroom.photoWrong()
    }

    ShotArrow {
        flipperSide: -1
        to: bedroom.photoSpots[2]
        along: 0.76
        tint: bedroom.photoColor
        wanted: bedroom.photosCount() < 4
    }

    Bumper {
        position: Qt.vector2d(-8, 215)
        radius: 17
        soft: true
        score: 0
        soundName: "wood_creak"
    }

    Bumper {
        position: Qt.vector2d(88, 215)
        radius: 17
        soft: true
        score: 0
        soundName: "wood_creak"
    }

    Decal {
        symbol: "bed"
        size: 52
        cx: 40
        cy: 215
        color: Theme.imprint
        opacity: 0.6
    }

    Spinner {
        id: alarm
        pivotPosition: Qt.vector2d(60, 150)
        length: 32
        thickness: 6
        score: 0
        questId: "f4.alarm"
        onAngleChanged: {
            if (Math.abs(alarm.angularVelocity) < alarmRearmSpeed)
                alarmArmed = true
        }
        onSpun: {
            if (alarmArmed && Math.abs(alarm.angularVelocity) >= alarmFastSpeed) {
                alarmArmed = false
                sound("chime")
                points(5, alarm.position)
            }
        }
    }

    Decal {
        symbol: "alarm_clock"
        size: 30
        cx: 104
        cy: 150
        color: Theme.imprint
        opacity: 0.6
    }
}

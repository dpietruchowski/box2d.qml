import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: bedroom

    index: 4
    lampPosition: Qt.point(-140, -10)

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
    readonly property vector2d lampSpot: Qt.vector2d(-140, -10)
    readonly property vector2d chestSpot: Qt.vector2d(92, 28)
    readonly property real photoTilt: -0.2
    readonly property real alarmFastSpeed: 30
    readonly property real alarmRearmSpeed: 10
    property bool alarmArmed: true
    readonly property real photoRow: -107
    readonly property var photoSpots: [-155, -123, -91, -59].map(
        x => Qt.vector2d(x, 205 + (x - photoRow) * Math.tan(photoTilt)))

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

    function photoHit(questId) {
        if (Quest.has(questId))
            return
        Quest.set(questId)
        sound("bell_small")
        haptic("hit")
        points(50, Qt.vector2d(0, -35.3))
        say(questId)
        if (photosCount() >= 4) {
            sound("chime_chord")
            points(200, Qt.vector2d(0, -35.3))
            say("f4.photos.all")
        }
    }

    onQuestHit: function(questId) {
        if (questId === "f4.lamp")
            lampHit()
        else if (questId === "f4.box")
            chestHit()
        else if (questId.startsWith("f4.photo"))
            photoHit(questId)
    }

    KickoutHole {
        id: lampHole
        position: bedroom.lampSpot
        radius: 18
        score: 0
        questId: "f4.lamp"
        ejectVelocity: Qt.vector2d(200, -240)
    }

    Objective {
        id: lampGoal
        step: "f4.lamp"
        symbol: "bedside_lamp"
        size: 52
        at: Qt.vector2d(bedroom.lampSpot.x, bedroom.lampSpot.y + 52)
        color: bedroom.lampColor
        arrowSide: -1
        aim: bedroom.lampSpot
        along: 0.7
        lockText: "f4.lamp.dark"
    }

    LightWave {
        id: lampWave
        origin: bedroom.lampSpot
        durationMs: 900
        targets: [lampGoal.insert, frameInsert, chestGoal.insert]
    }

    KickoutHole {
        id: chestHole
        position: bedroom.chestSpot
        radius: 18
        score: 0
        questId: "f4.box"
        ejectVelocity: Qt.vector2d(-200, -260)
    }

    Objective {
        id: chestGoal
        step: "f4.box"
        symbol: "lockbox"
        size: 52
        at: Qt.vector2d(bedroom.chestSpot.x, bedroom.chestSpot.y + 50)
        color: bedroom.chestColor
        arrowSide: 1
        aim: bedroom.chestSpot
        along: 0.9
        lockText: bedroom.hasKey ? "" : "f4.lock.key"
    }

    Repeater {
        model: bedroom.photoSpots

        StandupTarget {
            required property int index
            required property vector2d modelData
            position: modelData
            angle: bedroom.photoTilt
            targetWidth: 32
            targetHeight: 12
            ridged: false
            questId: "f4.photo" + (index + 1)
            lightColor: bedroom.photoColor
            latchLight: true
            lit: Quest.revision && Quest.has(questId)
            soundName: "bell_small"
        }
    }

    Insert {
        id: frameInsert
        symbol: "frame"
        size: 46
        cx: bedroom.photoRow
        cy: 81.8
        paintColor: bedroom.photoColor
        lightColor: bedroom.photoColor
        insertState: bedroom.photosCount() >= 4 ? "done" : "ready"
    }

    ShotArrow {
        flipperSide: -1
        to: bedroom.photoSpots[2]
        along: 0.76
        tint: bedroom.photoColor
        wanted: bedroom.photosCount() < 4
    }

    Bumper {
        position: Qt.vector2d(-60, 163.5)
        radius: 17
        soft: true
        score: 0
        color: Theme.paint
        soundName: "wood_creak"
    }

    Bumper {
        position: Qt.vector2d(48, 163.5)
        radius: 17
        soft: true
        score: 0
        color: Theme.paint
        soundName: "wood_creak"
    }

    Decal {
        symbol: "bed"
        size: 52
        cx: -8
        cy: 146.4
        color: Theme.imprint
        opacity: 0.6
    }

    Wall {
        positionA: Qt.vector2d(12, 92.6)
        positionB: Qt.vector2d(12, 128.1)
    }

    Wall {
        positionA: Qt.vector2d(96, 92.6)
        positionB: Qt.vector2d(96, 128.1)
    }

    Spinner {
        id: alarm
        pivotPosition: Qt.vector2d(60, 110.3)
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
        cx: 116
        cy: 110.3
        color: Theme.imprint
        opacity: 0.6
    }
}

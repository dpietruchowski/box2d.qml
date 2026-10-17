import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: bedroom

    index: 4
    lampPosition: Qt.point(-175, 100)

    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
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
    readonly property vector2d lampSpot: Qt.vector2d(-175, 100)
    readonly property vector2d chestSpot: Qt.vector2d(92, 160)
    readonly property vector2d stairsSpot: Qt.vector2d(150, 470)
    readonly property real photoTilt: -0.2
    readonly property real alarmFastSpeed: 30
    readonly property real alarmRearmSpeed: 10
    property bool alarmArmed: true
    readonly property var photoSpots: [-167, -135, -103, -71].map(
        x => Qt.vector2d(x, 205 + (x + 119) * Math.tan(photoTilt)))
    readonly property int lockRepeatMs: 20000
    property var lockSaid: ({})

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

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
        if (!hasMatches) {
            sayLock("f4.lamp.dark")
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
        if (!hasKey) {
            sayLock("f4.lock.key")
            return
        }
        if (!lit)
            return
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
        points(50, Qt.vector2d(0, 60))
        say(questId)
        if (photosCount() >= 4) {
            sound("chime_chord")
            points(200, Qt.vector2d(0, 60))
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

    Connections {
        target: Quest

        function onStairsOpened(floor) {
            if (floor === bedroom.index) {
                bedroom.points(150, bedroom.stairsSpot)
                bedroom.say("f4.stairs.open")
            }
        }
    }

    KickoutHole {
        id: lampHole
        position: bedroom.lampSpot
        radius: 18
        score: 0
        questId: "f4.lamp"
        symbol: "bedside_lamp"
        insertSize: 58
        insertState: bedroom.lit ? "lit" : (bedroom.hasMatches ? "ready" : "off")
        ejectVelocity: Qt.vector2d(200, -240)
    }

    ShotArrow {
        flipperSide: -1
        to: bedroom.lampSpot
        along: 0.7
        tint: bedroom.lampColor
        wanted: bedroom.hasMatches && !bedroom.lit
    }

    LightWave {
        id: lampWave
        origin: bedroom.lampSpot
        durationMs: 900
        targets: [frameInsert, chestArrow]
    }

    KickoutHole {
        id: chestHole
        position: bedroom.chestSpot
        radius: 18
        score: 0
        questId: "f4.box"
        symbol: "lockbox"
        insertSize: 56
        insertState: bedroom.boxOpen ? "done" : (bedroom.hasKey ? "ready" : "off")
        ejectVelocity: Qt.vector2d(-200, -260)
    }

    ShotArrow {
        id: chestArrow
        flipperSide: 1
        to: bedroom.chestSpot
        along: 0.9
        tint: bedroom.chestColor
        wanted: bedroom.lit && !bedroom.boxOpen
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
        cx: -119
        cy: 245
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
        position: Qt.vector2d(-60, 374)
        radius: 17
        soft: true
        score: 0
        color: Theme.paint
        soundName: "wood_creak"
    }

    Bumper {
        position: Qt.vector2d(48, 374)
        radius: 17
        soft: true
        score: 0
        color: Theme.paint
        soundName: "wood_creak"
    }

    Decal {
        symbol: "bed"
        size: 52
        cx: -6
        cy: 340
        color: Theme.imprint
        opacity: 0.6
    }

    Wall {
        positionA: Qt.vector2d(12, 262)
        positionB: Qt.vector2d(12, 318)
    }

    Wall {
        positionA: Qt.vector2d(96, 262)
        positionB: Qt.vector2d(96, 318)
    }

    Spinner {
        id: alarm
        pivotPosition: Qt.vector2d(60, 290)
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
        cy: 290
        color: Theme.imprint
        opacity: 0.6
    }

    Decal {
        symbol: "hatch"
        size: 38
        cx: -6
        cy: 462
        color: Theme.imprint
        opacity: 0.5
    }

    ChaseLights {
        start: Qt.vector2d(112.5, -125)
        end: Qt.vector2d(129, -89)
        count: 3
        color: Theme.stairs
        running: bedroom.lit && !bedroom.stairsOpen
        opacity: running ? 1 : 0.25
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(129, -89)
        along: 0.95
        tint: Theme.stairs
        wanted: bedroom.lit && !bedroom.stairsOpen
    }
}

import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: maps

    index: 7
    lampPosition: Qt.point(-60, 120)

    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
    readonly property bool hasLogbook: {
        Quest.revision
        return Quest.has("item.logbook")
    }
    readonly property bool pageDone: {
        Quest.revision
        return Quest.has("f7.page")
    }
    readonly property int trackCount: {
        Quest.revision
        return Quest.count("f7.compass")
    }
    readonly property bool compassDone: trackCount >= 4
    readonly property var releaseAngles: [Math.PI / 2, 0, -Math.PI / 2, Math.PI]
    readonly property var letters: ["letter_N", "letter_E", "letter_S", "letter_W"]
    readonly property int lockRepeatMs: 20000
    readonly property var smallFlipper: ({ name: "small", side: -1, pivot: Qt.vector2d(205, 30), length: 55,
                                           lower: -0.5, upper: 0.5 })
    readonly property var extraFlippers: [smallFlipper]
    readonly property alias catSpot: cat
    readonly property var trackPositions: [Qt.vector2d(-40, 300), Qt.vector2d(30, 275),
                                           Qt.vector2d(90, 320), Qt.vector2d(40, 360)]
    property var lockSaid: ({})

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

    function strikeTrack(index) {
        if (!lit)
            return
        if (compassDone || index !== trackCount) {
            sayLock("f7.hint.compass")
            return
        }
        Quest.add("f7.compass", 1, 4)
        sound("metal_ding")
        haptic("hit")
        points(800 + index * 200, trackPositions[index])
        reportHit("f7.compass")
    }

    function takePage() {
        Quest.set("f7.page")
        Quest.use("logbook")
        haptic("item_get")
        Narrator.cutscene("page", "f7.page")
    }

    onQuestHit: function(questId) {
        if (questId === "f7.lamp") {
            if (lit)
                return
            if (hasMatches) {
                Quest.lightFloor(7)
                sound("match_strike")
                sound("light_on")
                haptic("light_on")
                points(2000, Qt.vector2d(lampPosition.x, lampPosition.y))
            } else {
                sayLock("f7.lock.lamp")
            }
        } else if (questId.startsWith("f7.track.")) {
            strikeTrack(Number(questId.slice("f7.track.".length)) - 1)
        } else if (questId === "f7.page") {
            if (pageDone)
                return
            if (!hasLogbook) {
                sayLock("f7.lock.page")
                return
            }
            takePage()
        }
    }

    Component.onCompleted: {
        register("f7.compass", compassProxy)
    }

    QtObject {
        id: compassProxy

        function simulateHit() {
            for (let i = maps.trackCount; i < 4; ++i)
                maps.strikeTrack(i)
        }
    }

    Decal {
        symbol: "fresnel_lens"
        size: 120
        cx: maps.lampPosition.x
        cy: maps.lampPosition.y
        color: maps.lit ? Theme.amber : Theme.imprint
        opacity: maps.lit ? 0.45 : 0.3
    }

    Decal {
        symbol: "globe"
        size: 50
        cx: -190
        cy: 180
        color: Theme.imprint
        opacity: 0.3
    }

    Decal {
        symbol: maps.compassDone ? "compass" : maps.letters[Math.min(maps.trackCount, 3)]
        size: 40
        cx: 0
        cy: 240
        color: maps.lit && !maps.compassDone ? Theme.amber : Theme.imprint
        opacity: maps.lit ? 0.6 : 0.3
    }

    StandupTarget {
        position: Qt.vector2d(-120, 230)
        angle: 0.4
        questId: "f7.lamp"
        symbol: "pendant_lamp"
        insertSize: 46
        insertState: maps.lit ? "lit" : (maps.hasMatches ? "ready" : "off")
    }

    Magnet {
        position: Qt.vector2d(0, 150)
        range: 60
        holdMs: 1000
        active: maps.lit && !maps.compassDone
        releaseAngle: maps.releaseAngles[Math.min(maps.trackCount, 3)]
    }

    Repeater {
        model: 4

        StandupTarget {
            required property int index
            position: maps.trackPositions[index]
            questId: "f7.track." + (index + 1)
            symbol: "compass_needle"
            insertSize: 40
            active: maps.lit && maps.trackCount === index && !maps.compassDone
            insertState: maps.trackCount > index ? "done" : (maps.lit ? "ready" : "off")
        }
    }

    KickoutHole {
        position: Qt.vector2d(-130, 40)
        radius: 18
        questId: "f7.page"
        symbol: "torn_page"
        insertSize: 50
        active: maps.hasLogbook && !maps.pageDone
        insertState: maps.pageDone ? "done" : (maps.hasLogbook ? "ready" : "off")
        holdWhile: Narrator.blocking
        ejectVelocity: Qt.vector2d(-190, -240)
    }

    Bumper {
        position: Qt.vector2d(-80, 135)
        radius: 22
        soundName: "wood_knock"
    }

    Bumper {
        position: Qt.vector2d(70, 130)
        radius: 22
        soundName: "wood_knock"
    }

    Flipper {
        side: maps.smallFlipper.side
        pivotPosition: maps.smallFlipper.pivot
        flipperLength: maps.smallFlipper.length
        flipperHeight: 12
        lowerAngle: maps.smallFlipper.lower
        upperAngle: maps.smallFlipper.upper
        motorSpeed: maps.frame.rightActive ? -30 : 15
    }

    Wall {
        positionA: Qt.vector2d(220, 75)
        positionB: Qt.vector2d(200, 44)
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(-190, 300)
    }
}

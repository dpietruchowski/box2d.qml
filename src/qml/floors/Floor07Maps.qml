import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: maps

    index: 7
    lampPosition: Qt.point(-142, -16.3)

    readonly property bool pageDone: {
        Quest.revision
        return Quest.has("f7.page")
    }
    readonly property int trackCount: {
        Quest.revision
        return Quest.count("f7.compass")
    }
    readonly property bool compassDone: trackCount >= 4
    readonly property color lampColor: Theme.amber
    readonly property color compassColor: Theme.sea
    readonly property color pageColor: Theme.warn
    readonly property vector2d lampSpot: Qt.vector2d(-142, -16.3)
    readonly property vector2d compassCentre: Qt.vector2d(50, 116.7)
    readonly property vector2d compassIcon: Qt.vector2d(-46, 48.3)
    readonly property vector2d pageSpot: Qt.vector2d(82, 43.8)
    readonly property vector2d telescopeSpot: Qt.vector2d(88, -48)
    readonly property vector2d globeSpot: Qt.vector2d(-106, 81.8)
    readonly property var trackSpots: [Qt.vector2d(50, 90.1), Qt.vector2d(8, 116.7), Qt.vector2d(50, 143.3), Qt.vector2d(92, 116.7)]
    readonly property var trackLetters: ["S", "W", "N", "E"]
    readonly property var stepTexts: ["f7.step.south", "f7.step.west", "f7.step.north"]
    readonly property var releaseAngles: [-Math.PI / 2, Math.PI, Math.PI / 2, 0]

    function lampHit() {
        if (lit)
            return
        if (!lampGoal.ready) {
            lampGoal.sayLock()
            return
        }
        Quest.lightFloor(7)
        sound("match_strike")
        sound("chime_chord")
        haptic("light_on")
        lampWave.play()
        points(500, lampSpot)
        say("f7.lamp.lit")
    }

    function strikeTrack(index) {
        if (!lit || compassDone)
            return
        if (index !== trackCount) {
            sound("bump")
            sayLock("f7.track.wrong")
            return
        }
        const now = Quest.add("f7.compass", 1, 4)
        haptic("hit")
        if (now < 4) {
            sound("chime_up")
            points(20, trackSpots[index])
            say(stepTexts[index])
            return
        }
        sound("chime_chord")
        haptic("item_get")
        points(200, compassCentre)
        say("f7.compass.done")
    }

    function pageHit() {
        if (pageDone)
            return
        if (!pageGoal.ready) {
            pageGoal.sayLock()
            return
        }
        Quest.set("f7.page")
        sound("page_turn")
        sound("chime_chord")
        haptic("item_get")
        points(300, pageSpot)
        say("f7.page")
    }

    onQuestHit: function(questId) {
        if (questId === "f7.lamp")
            lampHit()
        else if (questId.startsWith("f7.compass."))
            strikeTrack(Number(questId.slice(-1)) - 1)
        else if (questId === "f7.page")
            pageHit()
        else if (questId === "f7.telescope")
            sayLock("f7.telescope")
    }

    StandupTarget {
        position: Qt.vector2d(-162, -16.3)
        targetWidth: 12
        targetHeight: 54
        questId: "f7.lamp"
        score: 0
        lit: maps.lit
        lightColor: maps.lampColor
        soundName: "wood_knock"
    }

    Objective {
        id: lampGoal
        step: "f7.lamp"
        symbol: "pendant_lamp"
        size: 44
        at: Qt.vector2d(-132, 15.3)
        color: maps.lampColor
        arrowSide: -1
        aim: Qt.vector2d(-156, -16.3)
        along: 0.502
        lockText: "f7.lock.lamp"
    }

    LightWave {
        id: lampWave
        origin: maps.lampSpot
        durationMs: 900
        targets: [lampGoal.insert, compassGoal.insert, needleInsert]
    }

    Repeater {
        model: 4

        Rollover {
            required property int index
            position: maps.trackSpots[index]
            radius: 14
            latch: false
            litMs: 700
            score: 0
            questId: "f7.compass." + (index + 1)
        }
    }

    Magnet {
        position: maps.compassCentre
        range: 12
        holdMs: 1000
        active: maps.lit && !maps.compassDone
        releaseAngle: maps.releaseAngles[Math.min(maps.trackCount, 3)]
    }

    Objective {
        id: compassGoal
        step: "f7.compass"
        symbol: "compass"
        size: 84
        at: maps.compassIcon
        color: maps.compassColor
        arrowSide: 1
        aim: maps.trackSpots[0]
        along: 0.532
    }

    Repeater {
        model: 4

        Insert {
            required property int index
            readonly property vector2d spot: maps.trackSpots[index]
            symbol: "letter_" + maps.trackLetters[index]
            size: 14
            cx: maps.compassCentre.x + (spot.x - maps.compassCentre.x) * 1.65
            cy: maps.compassCentre.y + (spot.y - maps.compassCentre.y) * 1.65
            paintColor: maps.compassColor
            lightColor: maps.compassColor
            insertState: index < maps.trackCount ? "done" : (index === maps.trackCount && maps.lit ? "ready" : "off")
        }
    }

    Insert {
        id: needleInsert
        symbol: "compass_needle"
        size: 30
        cx: maps.compassIcon.x
        cy: maps.compassIcon.y
        insertState: maps.compassDone ? "done" : (maps.lit ? "ready" : "off")
        paintColor: maps.compassColor
        lightColor: maps.compassColor
    }

    KickoutHole {
        position: maps.pageSpot
        radius: 18
        questId: "f7.page"
        active: !maps.pageDone
        soundName: "page_turn"
        score: 0
        ejectVelocity: Qt.vector2d(-190, -240)
    }

    Objective {
        id: pageGoal
        step: "f7.page"
        symbol: "torn_page"
        size: 46
        at: Qt.vector2d(maps.pageSpot.x - 44, maps.pageSpot.y)
        color: maps.pageColor
        arrowSide: 1
        aim: maps.pageSpot
        along: 0.689
        lockText: "f7.lock.page"
    }

    Spinner {
        pivotPosition: maps.globeSpot
        length: 34
        thickness: 6
        score: 0
        soundName: "wood_creak"
        questId: "f7.globe"
    }

    Insert {
        symbol: "globe"
        size: 34
        cx: maps.globeSpot.x
        cy: maps.globeSpot.y + 32
        insertState: "off"
        paintColor: Theme.imprint
        lightColor: Theme.imprint
    }

    KickoutHole {
        position: maps.telescopeSpot
        radius: 12
        questId: "f7.telescope"
        soundName: "wood_knock"
        score: 0
        ejectVelocity: Qt.vector2d(-120, -200)
    }

    Insert {
        symbol: "spyglass"
        size: 40
        cx: maps.telescopeSpot.x
        cy: maps.telescopeSpot.y + 38
        insertState: "ready"
    }

    Bumper {
        position: Qt.vector2d(8, 180)
        radius: 17
        soft: true
        score: 0
        color: Theme.iron
        soundName: "page_turn"
    }

    Bumper {
        position: Qt.vector2d(-70, 174.9)
        radius: 17
        soft: true
        score: 0
        color: Theme.iron
        soundName: "page_turn"
    }
}

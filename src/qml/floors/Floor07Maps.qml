import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: maps

    index: 7
    lampPosition: Qt.point(-142, 90)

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
    readonly property color lampColor: Theme.amber
    readonly property color compassColor: Theme.sea
    readonly property color pageColor: Theme.warn
    readonly property vector2d lampSpot: Qt.vector2d(-142, 90)
    readonly property vector2d compassCentre: Qt.vector2d(50, 300)
    readonly property vector2d pageSpot: Qt.vector2d(82, 185)
    readonly property vector2d telescopeSpot: Qt.vector2d(88, 40)
    readonly property vector2d globeSpot: Qt.vector2d(-106, 245)
    readonly property vector2d stairsCentre: Qt.vector2d(-135, 425)
    readonly property var trackSpots: [Qt.vector2d(50, 258), Qt.vector2d(8, 300), Qt.vector2d(50, 342), Qt.vector2d(92, 300)]
    readonly property var stepTexts: ["f7.step.south", "f7.step.west", "f7.step.north"]
    readonly property var releaseAngles: [-Math.PI / 2, Math.PI, Math.PI / 2, 0]
    readonly property int lockRepeatMs: 20000
    property var lockSaid: ({})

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

    function lampHit() {
        if (lit)
            return
        if (!hasMatches) {
            sayLock("f7.lock.lamp")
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
        if (!hasLogbook) {
            sayLock("f7.lock.page")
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

    Connections {
        target: Quest

        function onStairsOpened(floor) {
            if (floor === maps.index) {
                maps.points(150, maps.stairsCentre)
                maps.say("f7.stairs.open")
            }
        }
    }

    StandupTarget {
        position: Qt.vector2d(-162, 90)
        targetWidth: 12
        targetHeight: 54
        questId: "f7.lamp"
        score: 0
        lit: maps.lit
        lightColor: maps.lampColor
        soundName: "wood_knock"
    }

    Insert {
        id: lampInsert
        symbol: "pendant_lamp"
        size: 44
        cx: -138
        cy: 135
        insertState: maps.lit ? "lit" : (maps.hasMatches ? "ready" : "off")
        paintColor: maps.lampColor
        lightColor: maps.lampColor
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(-156, 90)
        along: 0.502
        tint: maps.lampColor
        wanted: maps.hasMatches && !maps.lit
    }

    LightWave {
        id: lampWave
        origin: maps.lampSpot
        durationMs: 900
        targets: [lampInsert, compassInsert, needleInsert, stairsInsert]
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

    Insert {
        id: compassInsert
        symbol: "compass"
        size: 84
        cx: maps.compassCentre.x
        cy: maps.compassCentre.y
        insertState: maps.compassDone ? "lit" : (maps.lit ? "ready" : "off")
        paintColor: maps.compassColor
        lightColor: maps.compassColor
    }

    Insert {
        id: needleInsert
        symbol: "compass_needle"
        size: 30
        cx: maps.compassCentre.x
        cy: maps.compassCentre.y
        insertState: maps.compassDone ? "done" : (maps.lit ? "ready" : "off")
        paintColor: maps.compassColor
        lightColor: maps.compassColor
    }

    ShotArrow {
        flipperSide: 1
        to: Qt.vector2d(50, 258)
        along: 0.532
        tint: maps.compassColor
        wanted: maps.lit && !maps.compassDone
    }

    KickoutHole {
        position: maps.pageSpot
        radius: 18
        questId: "f7.page"
        symbol: "torn_page"
        insertSize: 52
        active: !maps.pageDone
        insertState: maps.pageDone ? "done" : (maps.hasLogbook ? "ready" : "off")
        soundName: "page_turn"
        score: 0
        ejectVelocity: Qt.vector2d(-190, -240)
    }

    ShotArrow {
        flipperSide: 1
        to: maps.pageSpot
        along: 0.689
        tint: maps.pageColor
        wanted: maps.hasLogbook && !maps.pageDone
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
        cx: -56
        cy: 245
        insertState: "off"
        paintColor: Theme.imprint
        lightColor: Theme.imprint
    }

    KickoutHole {
        position: maps.telescopeSpot
        radius: 12
        questId: "f7.telescope"
        symbol: "spyglass"
        insertSize: 44
        insertState: "ready"
        soundName: "wood_knock"
        score: 0
        ejectVelocity: Qt.vector2d(-120, -200)
    }

    Bumper {
        position: Qt.vector2d(8, 400)
        radius: 17
        soft: true
        score: 0
        color: Theme.iron
        soundName: "page_turn"
    }

    Bumper {
        position: Qt.vector2d(-70, 392)
        radius: 17
        soft: true
        score: 0
        color: Theme.iron
        soundName: "page_turn"
    }

    Insert {
        id: stairsInsert
        symbol: "stairs"
        size: 42
        cx: maps.stairsCentre.x
        cy: maps.stairsCentre.y
        insertState: maps.stairsOpen ? "lit" : "off"
        lightColor: Theme.stairs
    }

    ChaseLights {
        readonly property var ends: maps.arrowEnds(-155.3, -113.3, 118.9, 24)

        start: ends.start
        end: ends.end
        count: 3
        color: Theme.stairs
        running: maps.lit && !maps.stairsOpen
        opacity: running ? 1 : 0.25
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(-161, -103)
        along: 0.97
        tint: Theme.stairs
        wanted: maps.lit && !maps.stairsOpen
    }

    Decal {
        symbol: "hatch"
        size: 38
        cx: -6
        cy: 462
        color: Theme.imprint
        opacity: 0.5
    }
}

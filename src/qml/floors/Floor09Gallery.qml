import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: gallery

    index: 9
    lampPosition: Qt.point(126, 255)

    readonly property bool roped: {
        Quest.revision
        return Quest.has("f9.rope")
    }
    readonly property bool hasRope: {
        Quest.revision
        return Quest.has("item.rope")
    }
    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
    readonly property bool lowDone: {
        Quest.revision
        return paneRangeDone(1, 3)
    }
    readonly property bool highDone: {
        Quest.revision
        return paneRangeDone(4, 6)
    }
    readonly property color lampColor: Theme.amber
    readonly property color ropeColor: Theme.sea
    readonly property color paneColor: Theme.warn
    readonly property color highPaneColor: Theme.spark
    readonly property vector2d ropeSpot: Qt.vector2d(-75, 70)
    readonly property vector2d lampSpot: Qt.vector2d(126, 255)
    readonly property vector2d stairsCentre: Qt.vector2d(-135, 425)
    readonly property var paneSpots: [
        Qt.vector2d(-33, 160), Qt.vector2d(10, 160), Qt.vector2d(53, 160),
        Qt.vector2d(-73, 335), Qt.vector2d(-30, 335), Qt.vector2d(13, 335)
    ]
    readonly property var railSpots: [Qt.vector2d(-20, 400), Qt.vector2d(45, 395), Qt.vector2d(-90, 405)]
    readonly property var smallFlipper: ({ name: "small", side: 1, pivot: Qt.vector2d(-159, 135), length: 52, lower: -0.384, upper: 0.489 })
    readonly property var launchFlippers: [smallFlipper]
    readonly property vector2d smallTip: Qt.vector2d(
        smallFlipper.pivot.x + smallFlipper.side * smallFlipper.length * Math.cos(smallFlipper.upper),
        smallFlipper.pivot.y + smallFlipper.side * smallFlipper.length * Math.sin(smallFlipper.upper))
    readonly property real paneAngle: -0.12
    readonly property var paneFillers: [
        Qt.vector2d(-11.5, 160), Qt.vector2d(31.5, 160),
        Qt.vector2d(-51.5, 335), Qt.vector2d(-8.5, 335)
    ]
    readonly property color highArrowColor: "#B57EDC"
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

    function paneClean(number) {
        Quest.revision
        return Quest.has("f9.pane" + number)
    }

    function countPanes() {
        let n = 0
        for (let i = 1; i <= 6; ++i)
            if (Quest.has("f9.pane" + i))
                n += 1
        return n
    }

    function paneRangeDone(first, last) {
        for (let i = first; i <= last; ++i)
            if (!Quest.has("f9.pane" + i))
                return false
        return true
    }

    function ropeHit() {
        if (roped)
            return
        if (!hasRope) {
            sayLock("f9.lock.rope")
            return
        }
        Quest.set("f9.rope")
        Quest.use("rope")
        sound("rope_creak")
        haptic("item_get")
        points(200, ropeSpot)
        say("f9.roped")
    }

    function lampHit() {
        if (!roped || lit)
            return
        if (!hasMatches) {
            sayLock("f9.lock.lamp")
            return
        }
        Quest.lightFloor(9)
        sound("match_strike")
        sound("chime_chord")
        haptic("light_on")
        lampWave.play()
        points(500, lampSpot)
        say("f9.lamp.lit")
    }

    function paneHit(number) {
        if (!roped || paneClean(number))
            return
        Quest.set("f9.pane" + number)
        sound("glass_wipe")
        haptic("hit")
        points(20, paneSpots[number - 1])
        const now = countPanes()
        Narrator.meter(qsTr("SZYBY"), now, 6)
        say("f9.pane." + now)
        if (now < 6)
            return
        sound("chime_chord")
        haptic("item_get")
        points(300, Qt.vector2d(0, 330))
        say("f9.panes")
    }

    onQuestHit: function(questId) {
        if (questId === "f9.rope")
            ropeHit()
        else if (questId === "f9.lamp")
            lampHit()
        else if (questId.startsWith("f9.pane"))
            paneHit(Number(questId.slice(-1)))
    }

    Connections {
        target: Quest

        function onStairsOpened(floor) {
            if (floor === gallery.index) {
                gallery.points(150, gallery.stairsCentre)
                gallery.say("f9.stairs.open")
            }
        }
    }

    StandupTarget {
        position: Qt.vector2d(126, 255)
        targetWidth: 12
        targetHeight: 54
        questId: "f9.lamp"
        angle: 0.12
        score: 0
        lit: gallery.lit
        lightColor: gallery.lampColor
        soundName: "wood_knock"
    }

    Insert {
        id: lampInsert
        symbol: "storm_lantern"
        size: 44
        cx: 80
        cy: 345
        insertState: gallery.lit ? "lit" : (gallery.roped && gallery.hasMatches ? "ready" : "off")
        paintColor: gallery.lampColor
        lightColor: gallery.lampColor
    }

    ShotArrow {
        flipperSide: 1
        to: Qt.vector2d(120, 255)
        along: 0.85
        tint: gallery.lampColor
        wanted: gallery.roped && !gallery.lit
    }

    LightWave {
        id: lampWave
        origin: Qt.vector2d(106, 255)
        durationMs: 900
        targets: [lampInsert, lowInsert, highInsert, stairsInsert]
    }

    KickoutHole {
        position: gallery.ropeSpot
        radius: 18
        questId: "f9.rope"
        symbol: "carabiner"
        insertSize: 52
        active: !gallery.roped
        insertState: gallery.roped ? "done" : (gallery.hasRope ? "ready" : "off")
        score: 0
        ejectVelocity: Qt.vector2d(150, -240)
    }

    ShotArrow {
        flipperSide: -1
        to: gallery.ropeSpot
        along: 0.902
        tint: gallery.ropeColor
        wanted: !gallery.roped
    }

    Repeater {
        model: 6

        StandupTarget {
            required property int index
            position: gallery.paneSpots[index]
            targetWidth: 34
            targetHeight: 10
            questId: "f9.pane" + (index + 1)
            angle: gallery.paneAngle
            score: 0
            lit: gallery.paneClean(index + 1)
            lightColor: index < 3 ? gallery.paneColor : gallery.highPaneColor
            soundName: "tick"
        }
    }

    Repeater {
        model: gallery.paneFillers

        Body {
            required property vector2d modelData

            type: Body.Static
            position: modelData
            angle: gallery.paneAngle

            fixtures: [
                Fixture {
                    friction: 0.2
                    restitution: 0.45
                    shape: BoxShape {
                        width: 13
                        height: 10
                        fillColor: Theme.brass
                        strokeColor: Theme.backdrop
                        strokeWidth: 3
                    }
                }
            ]
        }
    }

    Insert {
        id: lowInsert
        symbol: "pane"
        size: 40
        cx: -45
        cy: 125
        insertState: gallery.lowDone ? "done" : (gallery.roped ? "ready" : "off")
        paintColor: gallery.paneColor
        lightColor: gallery.paneColor
    }

    ShotArrow {
        flipperSide: 1
        to: Qt.vector2d(10, 155)
        along: 0.908
        tint: gallery.paneColor
        wanted: gallery.roped && !gallery.lowDone
    }

    Insert {
        id: highInsert
        symbol: "pane"
        size: 28
        cx: -135
        cy: 285
        insertState: gallery.highDone ? "done" : (gallery.roped ? "ready" : "off")
        paintColor: gallery.highPaneColor
        lightColor: gallery.highPaneColor
    }

    ShotArrow {
        flipperSide: gallery.smallFlipper.side
        origin: gallery.smallTip
        to: Qt.vector2d(-30, 335)
        along: 0.5
        tint: gallery.highArrowColor
        wanted: gallery.lowDone && !gallery.highDone
    }

    Flipper {
        side: gallery.smallFlipper.side
        pivotPosition: gallery.smallFlipper.pivot
        flipperLength: gallery.smallFlipper.length
        flipperHeight: 12
        lowerAngle: gallery.smallFlipper.lower
        upperAngle: gallery.smallFlipper.upper
        motorSpeed: gallery.frame.leftActive ? 30 : -15
    }

    Repeater {
        model: gallery.railSpots

        Bumper {
            required property vector2d modelData
            position: modelData
            radius: 16
            score: 0
            color: Theme.iron
            soundName: "rain_iron"
        }
    }

    WindGust {
        enabled: gallery.active
        minMs: 8000
        maxMs: 14000
        strength: gallery.roped ? 750 : 1300
        indicator: Qt.vector2d(-126, 215)
        indicatorSize: 44
        onWarning: gallery.sayLock("f9.gust")
    }

    LightningFlash {
        enabled: gallery.active
    }

    Darkness {
        lit: gallery.roped
        lamp: Qt.point(-75, 70)
        fullRadius: 700
    }

    Insert {
        id: stairsInsert
        symbol: "stairs"
        size: 42
        cx: gallery.stairsCentre.x
        cy: gallery.stairsCentre.y
        insertState: gallery.stairsOpen ? "lit" : "off"
        lightColor: Theme.stairs
    }

    ChaseLights {
        readonly property var ends: gallery.arrowEnds(-155.3, -113.3, 118.9, 24)

        start: ends.start
        end: ends.end
        count: 3
        color: Theme.stairs
        running: gallery.lit && !gallery.stairsOpen
        opacity: running ? 1 : 0.25
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(-161, -103)
        along: 0.97
        tint: Theme.stairs
        wanted: gallery.lit && !gallery.stairsOpen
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

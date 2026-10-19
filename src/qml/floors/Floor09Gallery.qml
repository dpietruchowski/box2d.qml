import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: gallery

    index: 9
    lampPosition: Qt.point(126, 88.2)

    readonly property bool roped: {
        Quest.revision
        return Quest.has("f9.rope")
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
    readonly property vector2d ropeSpot: Qt.vector2d(-75, -29)
    readonly property vector2d lampSpot: Qt.vector2d(126, 88.2)
    readonly property var paneSpots: [
        paneRow(-33, 10, 160), paneRow(10, 10, 160), paneRow(53, 10, 160),
        paneRow(-125, -82, 262), paneRow(-82, -82, 262), paneRow(-39, -82, 262)
    ]
    readonly property var railSpots: [Qt.vector2d(-20, 205), Qt.vector2d(45, 203), Qt.vector2d(105, 245)]
    readonly property var smallFlipper: ({ name: "small", side: 1, pivot: Qt.vector2d(-159, 23), length: 52, lower: -0.384, upper: 0.489 })
    readonly property var launchFlippers: [smallFlipper]
    readonly property vector2d smallTip: Qt.vector2d(
        smallFlipper.pivot.x + smallFlipper.side * smallFlipper.length * Math.cos(smallFlipper.upper),
        smallFlipper.pivot.y + smallFlipper.side * smallFlipper.length * Math.sin(smallFlipper.upper))
    readonly property real paneAngle: -0.12
    readonly property var paneFillers: [
        paneRow(-11.5, 10, 160), paneRow(31.5, 10, 160),
        paneRow(-103.5, -82, 262), paneRow(-60.5, -82, 262)
    ]

    function paneRow(x, middleX, middleY) {
        return Qt.vector2d(x, middleY + (x - middleX) * Math.tan(paneAngle))
    }
    readonly property color highArrowColor: "#B57EDC"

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
        if (!ropeGoal.ready) {
            ropeGoal.sayLock()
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
        if (!lampGoal.ready) {
            lampGoal.sayLock()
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
        points(300, Qt.vector2d(0, 135.7))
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

    StandupTarget {
        position: Qt.vector2d(126, 88.2)
        targetWidth: 12
        targetHeight: 54
        questId: "f9.lamp"
        angle: 0.12
        score: 0
        lit: gallery.lit
        lightColor: gallery.lampColor
        soundName: "wood_knock"
    }

    Objective {
        id: lampGoal
        step: "f9.lamp"
        symbol: "storm_lantern"
        size: 44
        at: Qt.vector2d(gallery.lampSpot.x - 48, gallery.lampSpot.y)
        color: gallery.lampColor
        arrowSide: 1
        aim: Qt.vector2d(120, 88.2)
        along: 0.85
        lockText: "f9.lock.lamp"
    }

    LightWave {
        id: lampWave
        origin: Qt.vector2d(106, 88.2)
        durationMs: 900
        targets: [lampGoal.insert, lowInsert, highInsert]
    }

    KickoutHole {
        id: ropeHole
        position: gallery.ropeSpot
        radius: 18
        questId: "f9.rope"
        active: !gallery.roped
        score: 0
        ejectVelocity: Qt.vector2d(150, -240)
    }

    Objective {
        id: ropeGoal
        step: "f9.rope"
        symbol: "carabiner"
        size: 46
        at: Qt.vector2d(gallery.ropeSpot.x + 50, gallery.ropeSpot.y)
        owners: [ropeHole]
        color: gallery.ropeColor
        arrowSide: -1
        aim: gallery.ropeSpot
        along: 0.902
        lockText: "f9.lock.rope"
    }

    Repeater {
        model: 6

        StandupTarget {
            required property int index
            position: gallery.paneSpots[index]
            targetWidth: 34
            targetHeight: 10
            ridged: false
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
        cx: gallery.paneSpots[0].x - 46
        cy: gallery.paneSpots[0].y
        insertState: gallery.lowDone ? "done" : (gallery.roped ? "ready" : "off")
        paintColor: gallery.paneColor
        lightColor: gallery.paneColor
    }

    ShotArrow {
        flipperSide: 1
        to: Qt.vector2d(10, 24.8)
        along: 0.72
        tint: gallery.paneColor
        wanted: gallery.roped && !gallery.lowDone
    }

    Insert {
        id: highInsert
        symbol: "pane"
        size: 34
        cx: gallery.paneSpots[3].x - 46
        cy: gallery.paneSpots[3].y
        insertState: gallery.highDone ? "done" : (gallery.roped ? "ready" : "off")
        paintColor: gallery.highPaneColor
        lightColor: gallery.highPaneColor
    }

    ShotArrow {
        flipperSide: gallery.smallFlipper.side
        origin: gallery.smallTip
        to: Qt.vector2d(-88, 225)
        along: 0.4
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
        indicator: Qt.vector2d(-150, 105)
        indicatorSize: 44
        onWarning: gallery.sayLock("f9.gust")
    }

    LightningFlash {
        enabled: gallery.active
    }

    Darkness {
        lit: gallery.roped
        lamp: Qt.point(-75, -29)
        fullRadius: 700
    }
}

import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: gallery

    index: 9
    lampPosition: Qt.point(154, 122)

    readonly property bool roped: {
        Quest.revision
        return Quest.has("f9.rope")
    }
    readonly property int cleanPanes: {
        Quest.revision
        return countPanes()
    }
    readonly property color lampColor: Theme.amber
    readonly property color ropeColor: Theme.sea
    readonly property color glassColor: Theme.spark
    readonly property vector2d ropeSpot: Qt.vector2d(-60, -70)
    readonly property vector2d lampSpot: Qt.vector2d(154, 122)
    readonly property var paneSpots: [
        Qt.vector2d(-130, 152), Qt.vector2d(-50, 88), Qt.vector2d(-127, 256),
        Qt.vector2d(-34, 268), Qt.vector2d(122, -33), Qt.vector2d(65, 112)
    ]
    readonly property real paneAngle: 0.14
    readonly property real feederAngle: 0.6
    readonly property color beamColor: Theme.brass
    readonly property color wireColor: Qt.hsla(0.6, 0.06, 0.75, 1)
    readonly property var railSpots: [Qt.vector2d(-20, 205), Qt.vector2d(45, 203), Qt.vector2d(105, 245)]
    readonly property vector2d ropeStart: Qt.vector2d(ropeSpot.x, ropeSpot.y + 18)
    readonly property int ropeSteps: 22
    readonly property real ropeBend: wind.blowing ? wind.direction * 34 : (wind.warned ? wind.direction * 12 : 0)
    property real ropeSway: ropeBend
    Behavior on ropeSway { NumberAnimation { duration: 350; easing.type: Easing.OutQuad } }
    readonly property var smallFlipper: ({ name: "small", side: 1, pivot: Qt.vector2d(-159, 23), length: 52, lower: -0.384, upper: 0.489 })
    readonly property var launchFlippers: [smallFlipper]
    readonly property vector2d smallTip: Qt.vector2d(
        smallFlipper.pivot.x + smallFlipper.side * smallFlipper.length * Math.cos(smallFlipper.upper),
        smallFlipper.pivot.y + smallFlipper.side * smallFlipper.length * Math.sin(smallFlipper.upper))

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

    function ropePoint(t, sway) {
        const end = Qt.vector2d(railSpots[0].x, railSpots[0].y - 9)
        const mid = ropeStart.plus(end).times(0.5)
        const bend = Qt.vector2d(mid.x + (roped ? 14 : 38) + sway, mid.y - 10)
        const u = 1 - t
        return ropeStart.times(u * u).plus(bend.times(2 * u * t)).plus(end.times(t * t))
    }

    function ropeSegment(index, sway) {
        const a = ropePoint(index / ropeSteps, sway)
        const b = ropePoint((index + 1) / ropeSteps, sway)
        const span = b.minus(a)
        return { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2, length: span.length(), angle: Math.atan2(span.y, span.x) }
    }

    function link(a, b) {
        const span = b.minus(a)
        return { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2, length: span.length(), angle: Math.atan2(span.y, span.x) }
    }

    function ropeHit() {
        if (roped || !ropeGoal.ready)
            return
        Quest.set("f9.rope")
        Quest.use("rope")
        sound("rope_creak")
        haptic("item_get")
        points(200, ropeSpot)
        say("f9.roped")
    }

    function lampHit() {
        if (lit)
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
        points(300, lampSpot)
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

    Item {
        x: gallery.lampSpot.x
        y: gallery.lampSpot.y
        z: Theme.zElements + 1

        LightPool {
            visible: gallery.lit
            x: -radius
            y: -radius
            radius: 44
            color: gallery.lampColor
            strength: 0.5
        }
    }

    PropArt {
        z: Theme.zArt
        position: Qt.vector2d(55, -155)
        artWidth: 200
        artHeight: 125
        image: "f9_inlay"
        opacity: 0.3
    }

    Wall {
        positionA: Qt.vector2d(95, 32)
        positionB: Qt.vector2d(203, 56)
        fillColor: gallery.beamColor
        strokeColor: Qt.darker(gallery.beamColor, 1.6)
    }

    Wall {
        positionA: Qt.vector2d(203, 172)
        positionB: Qt.vector2d(120, 160)
        fillColor: gallery.beamColor
        strokeColor: Qt.darker(gallery.beamColor, 1.6)
    }

    TableProp {
        id: lantern
        position: gallery.lampSpot
        artWidth: 60
        artHeight: 88
        art: ["f9_lantern_dark", "f9_lantern_lit"]
        stageAt: [7]
        parts: [{ points: [[-20, -34], [20, -34], [20, 32], [-20, 32]] }]
        needed: 7
        breaks: false
        external: gallery.lit ? 7 : gallery.cleanPanes
        lamps: ["", "", "", "", "", ""]
        lampLayout: "row"
        lampCentre: Qt.vector2d(0, -52)
        lampSize: 10
        lampSpacing: 13
        active: lampGoal.ready
        lightColor: gallery.lampColor
        onBlocked: lampGoal.sayLock()
    }

    Objective {
        id: lampGoal
        step: "f9.lamp"
        at: Qt.vector2d(112, 122)
        color: gallery.lampColor
        lockText: gallery.cleanPanes < 6 ? "f9.lock.salt" : "f9.lock.lamp"
    }

    ShotArrow {
        flipperSide: gallery.smallFlipper.side
        origin: gallery.smallTip
        to: Qt.vector2d(gallery.lampSpot.x - 24, gallery.lampSpot.y - 28)
        along: 0.5
        tint: gallery.lampColor
        wanted: lampGoal.wanted
    }

    LightWave {
        id: lampWave
        origin: gallery.lampSpot
        durationMs: 900
        targets: [lantern]
    }

    Rollover {
        id: lampGate
        position: Qt.vector2d(110, 100)
        latch: false
        score: 0
        questId: "f9.lamp"
    }

    PropInlet {
        id: carabiner
        position: gallery.ropeSpot
        artWidth: 78
        artHeight: 78
        art: ["f9_anchor", "f9_anchor_roped"]
        stageAt: [1]
        questId: "f9.rope"
        counter: "f9.rope"
        needed: 1
        showLamps: false
        lightColor: gallery.ropeColor
        mouth: Qt.vector2d(0, -24)
        mouthRadius: 21
        parts: [
            { points: [[-39, -39], [-26, -39], [-26, 29], [-39, 29]] },
            { points: [[26, -39], [39, -39], [39, 29], [26, 29]] },
            { points: [[-26, 19.5], [26, 19.5], [26, 29], [-26, 29]] },
            { points: [[-39, 29], [39, 29], [28.6, 36.4], [0, 40.3], [-28.6, 36.4]] }
        ]
        closedParts: [
            { points: [[-26, -39], [26, -39], [26, -29], [-26, -29]] }
        ]
        active: ropeGoal.ready
        ejectVelocity: Qt.vector2d(150, -240)
        onBlocked: {
            if (!gallery.roped)
                ropeGoal.sayLock()
        }
    }

    Objective {
        id: ropeGoal
        step: "f9.rope"
        color: gallery.ropeColor
        arrowSide: -1
        aim: gallery.ropeSpot
        along: 0.85
        lockText: "f9.lock.rope"
    }

    Repeater {
        model: gallery.ropeSteps

        Rectangle {
            required property int index
            readonly property var segment: gallery.ropeSegment(index, gallery.ropeSway)
            x: segment.x - width / 2
            y: segment.y - height / 2
            z: Theme.zArt + 1
            width: segment.length + 1
            height: gallery.roped ? 5 : 4
            radius: height / 2
            rotation: segment.angle * 180 / Math.PI
            color: Theme.ochre
            border.width: 0.8
            border.color: Qt.darker(Theme.wood, 1.4)
            opacity: gallery.roped ? 1 : 0.72

            Rectangle {
                x: parent.width / 2 - 1
                y: 0
                width: 1.5
                height: parent.height
                rotation: 40
                color: Qt.darker(Theme.wood, 1.3)
            }
        }
    }

    Repeater {
        model: [gallery.link(gallery.railSpots[0], gallery.railSpots[1]), gallery.link(gallery.railSpots[1], gallery.railSpots[2])]

        Item {
            required property var modelData
            x: modelData.x - width / 2
            y: modelData.y - height / 2
            z: Theme.zArt + 1
            width: modelData.length
            height: 12
            rotation: modelData.angle * 180 / Math.PI

            Rectangle {
                y: 0
                width: parent.width
                height: 3
                radius: 1.5
                color: gallery.wireColor
            }

            Rectangle {
                y: 8
                width: parent.width
                height: 2
                color: gallery.wireColor
            }
        }
    }

    Rectangle {
        x: gallery.railSpots[0].x - 5
        y: gallery.railSpots[0].y - 14
        z: Theme.zArt + 2
        width: 10
        height: 10
        radius: 5
        color: "transparent"
        border.color: gallery.wireColor
        border.width: 2
    }

    Repeater {
        model: 6

        TableProp {
            required property int index
            position: gallery.paneSpots[index]
            artWidth: 62
            artHeight: 46
            art: ["f9_pane_salty", "f9_pane_clean"]
            stageAt: [1]
            parts: [{ points: [[-31, -23], [31, -23], [31, 23], [-31, 23]] }]
            angle: index === 5 ? gallery.feederAngle : gallery.paneAngle
            questId: "f9.pane" + (index + 1)
            counter: "f9.pane" + (index + 1)
            needed: 1
            showLamps: false
            breaks: false
            active: gallery.roped
            lightColor: gallery.glassColor
            onBlocked: gallery.sayLock("f9.lock.rope")
        }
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

        StandupTarget {
            required property vector2d modelData
            position: modelData
            targetWidth: 7
            targetHeight: 20
            ridged: false
            score: 0
            bodyColor: gallery.wireColor
            edgeColor: Theme.backdrop
            lightColor: "transparent"
            soundName: "rain_iron"
        }
    }

    WindGust {
        id: wind
        enabled: gallery.active
        side: 1
        minMs: gallery.roped ? 8000 : 12000
        maxMs: gallery.roped ? 14000 : 18000
        strength: gallery.roped ? 350 : 1300
        indicator: Qt.vector2d(30, -60)
        indicatorSize: 48
        onWarning: gallery.sayLock("f9.gust")
    }

    Item {
        id: rain
        property real drift: 0
        z: Theme.zElements + 2
        opacity: wind.blowing ? 0.7 : (wind.warned ? 0.35 : 0)
        visible: opacity > 0

        Behavior on opacity { NumberAnimation { duration: 250 } }

        NumberAnimation on drift {
            running: rain.visible
            from: 0
            to: 1
            duration: 450
            loops: Animation.Infinite
        }

        Repeater {
            model: 30

            Rectangle {
                required property int index
                readonly property real baseX: -220 + (index % 6) * 80 + ((index * 37) % 29)
                readonly property real baseY: -180 + Math.floor(index / 6) * 105 + ((index * 53) % 41)
                x: baseX + wind.direction * rain.drift * 60
                y: baseY - rain.drift * 45
                width: 2
                height: 26
                rotation: wind.direction * 50
                color: Theme.spark
            }
        }
    }

    LightningFlash {
        enabled: gallery.active
    }

    Darkness {
        lit: gallery.lit
        lamp: Qt.point(gallery.lampSpot.x, gallery.lampSpot.y)
        fullRadius: 700
        darkOpacity: gallery.roped ? 0.35 : 0.6
    }
}

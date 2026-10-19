import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: gallery

    index: 9
    lampPosition: Qt.point(176, 122)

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
    readonly property color saltyGlass: "#7D838C"
    readonly property color frameColor: Theme.paint
    readonly property vector2d ropeSpot: Qt.vector2d(-75, -29)
    readonly property vector2d lampSpot: Qt.vector2d(176, 122)
    readonly property var paneSpots: [
        Qt.vector2d(-148, 150), Qt.vector2d(-75, 105), Qt.vector2d(-118, 245),
        Qt.vector2d(-40, 262), Qt.vector2d(125, -10), Qt.vector2d(10, 130)
    ]
    readonly property var paneAngles: [0.45, -0.35, 0.2, 0.2, 0.35, 0.3]
    readonly property var saltSpots: [
        Qt.point(-11, 6), Qt.point(-4, -7), Qt.point(7, 5), Qt.point(12, -6), Qt.point(-12, -5), Qt.point(3, 8)
    ]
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

    function waveTargets() {
        return [lampGoal.insert]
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

    function ropePoint(t, sway) {
        const end = railSpots[0]
        const mid = ropeStart.plus(end).times(0.5)
        const bend = Qt.vector2d(mid.x + 14 + sway, mid.y - 10)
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
        if (lit)
            return
        if (!roped) {
            sayLock("f9.lock.rope")
            return
        }
        if (!lampGoal.ready) {
            lampGoal.sayLock()
            return
        }
        Quest.lightFloor(9)
        sound("match_strike")
        sound("chime_chord")
        haptic("light_on")
        lampWave.targets = waveTargets()
        lampWave.play()
        points(500, lampSpot)
        say("f9.lamp.lit")
    }

    function paneHit(number) {
        if (!roped) {
            sayLock("f9.lock.rope")
            return
        }
        if (paneClean(number))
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

    StandupTarget {
        position: gallery.lampSpot
        targetWidth: 30
        targetHeight: 52
        ridged: false
        questId: "f9.lamp"
        score: 0
        lit: gallery.lit
        lightColor: gallery.lampColor
        bodyColor: Theme.night
        edgeColor: Theme.brass
        soundName: "glass_wipe"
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

        Rectangle {
            x: -16
            y: -28
            width: 32
            height: 5
            radius: 2
            color: Theme.brass
        }

        Rectangle {
            x: -11
            y: 20
            width: 22
            height: 6
            radius: 2
            color: Theme.brass
        }

        Rectangle {
            x: -5
            y: 26
            width: 10
            height: 7
            radius: 3.5
            color: "transparent"
            border.color: Theme.brass
            border.width: 2
        }

        Repeater {
            model: 6

            Rectangle {
                required property int index
                readonly property bool clean: gallery.paneClean(index + 1)
                x: index % 2 === 0 ? -11 : 1
                y: 8 - Math.floor(index / 2) * 13
                width: 10
                height: 11
                radius: 1
                color: gallery.lit ? gallery.lampColor : (clean ? Qt.rgba(0.62, 0.84, 1, 0.35) : gallery.saltyGlass)
                border.color: Theme.brass
                border.width: 1

                Rectangle {
                    visible: !parent.clean
                    x: 2
                    y: 4
                    width: 3
                    height: 3
                    radius: 1.5
                    color: Theme.paint
                }
            }
        }
    }

    Wall {
        positionA: Qt.vector2d(95, 32)
        positionB: Qt.vector2d(203, 56)
        fillColor: Theme.iron
    }

    Wall {
        positionA: Qt.vector2d(203, 172)
        positionB: Qt.vector2d(120, 160)
        fillColor: Theme.iron
    }

    Objective {
        id: lampGoal
        step: "f9.lamp"
        symbol: "storm_lantern"
        size: 48
        at: Qt.vector2d(150, 212)
        color: gallery.lampColor
        lockText: gallery.cleanPanes < 6 ? "f9.lock.salt" : "f9.lock.lamp"
    }

    ShotArrow {
        flipperSide: gallery.smallFlipper.side
        origin: gallery.smallTip
        to: Qt.vector2d(gallery.lampSpot.x - 30, gallery.lampSpot.y - 6)
        along: 0.4
        tint: gallery.lampColor
        wanted: lampGoal.wanted
    }

    LightWave {
        id: lampWave
        origin: gallery.lampSpot
        durationMs: 900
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
        size: 48
        owners: [ropeHole]
        color: gallery.ropeColor
        arrowSide: -1
        aim: gallery.ropeSpot
        along: 0.902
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
            width: gallery.roped ? segment.length + 1 : segment.length * 0.5
            height: gallery.roped ? 5 : 3
            radius: height / 2
            rotation: segment.angle * 180 / Math.PI
            color: gallery.roped ? Theme.ochre : gallery.ropeColor
            opacity: gallery.roped ? 1 : 0.4

            Rectangle {
                visible: gallery.roped
                x: parent.width / 2 - 1
                y: 0
                width: 1.5
                height: parent.height
                rotation: 40
                color: Theme.wood
            }
        }
    }

    Repeater {
        model: [gallery.link(gallery.railSpots[0], gallery.railSpots[1]), gallery.link(gallery.railSpots[1], gallery.railSpots[2])]

        Rectangle {
            required property var modelData
            x: modelData.x - width / 2
            y: modelData.y - height / 2
            z: Theme.zArt + 1
            width: modelData.length
            height: 2
            rotation: modelData.angle * 180 / Math.PI
            color: Theme.iron
        }
    }

    Repeater {
        model: 6

        StandupTarget {
            required property int index
            position: gallery.paneSpots[index]
            targetWidth: 34
            targetHeight: 26
            ridged: false
            questId: "f9.pane" + (index + 1)
            angle: gallery.paneAngles[index]
            score: 0
            lit: gallery.paneClean(index + 1)
            lightColor: gallery.glassColor
            bodyColor: gallery.paneClean(index + 1) ? Qt.rgba(0.62, 0.84, 1, 0.18) : gallery.saltyGlass
            edgeColor: gallery.frameColor
            soundName: "tick"
        }
    }

    Repeater {
        model: 6

        Item {
            id: pane
            required property int index
            readonly property bool clean: gallery.paneClean(index + 1)
            x: gallery.paneSpots[index].x
            y: gallery.paneSpots[index].y
            z: Theme.zElements + 1
            rotation: gallery.paneAngles[index] * 180 / Math.PI

            Rectangle {
                x: -1
                y: -13
                width: 2
                height: 26
                color: gallery.frameColor
            }

            Rectangle {
                x: -17
                y: -1
                width: 34
                height: 2
                color: gallery.frameColor
            }

            Repeater {
                model: gallery.saltSpots

                Rectangle {
                    required property var modelData
                    visible: !pane.clean
                    x: modelData.x - width / 2
                    y: modelData.y - height / 2
                    width: 4
                    height: 4
                    radius: 2
                    color: Theme.paint
                    opacity: 0.85
                }
            }

            Rectangle {
                visible: pane.clean
                x: -6
                y: -11
                width: 3
                height: 22
                rotation: 30
                color: "white"
                opacity: 0.6
            }

            Rectangle {
                visible: pane.clean
                x: 4
                y: -9
                width: 2
                height: 14
                rotation: 30
                color: "white"
                opacity: 0.4
            }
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
            targetWidth: 18
            targetHeight: 18
            angle: Math.PI / 4
            ridged: false
            score: 10
            bodyColor: Theme.iron
            edgeColor: Theme.backdrop
            lightColor: Theme.paint
            soundName: "rain_iron"
        }
    }

    WindGust {
        id: wind
        enabled: gallery.active
        side: 1
        minMs: 8000
        maxMs: 14000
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
        lit: gallery.roped
        lamp: Qt.point(-75, -29)
        fullRadius: 700
    }
}

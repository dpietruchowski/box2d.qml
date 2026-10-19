import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: clock

    index: 8
    lampPosition: Qt.point(115, 60)

    readonly property int weightsNeeded: 10
    readonly property int weights: {
        Quest.revision
        return Quest.count("f8.weights")
    }
    readonly property bool oiled: {
        Quest.revision
        return Quest.has("f8.oiled")
    }
    readonly property bool running: {
        Quest.revision
        return Quest.has("f8.mechanism")
    }
    readonly property bool weightsFull: weights >= weightsNeeded
    readonly property color lampColor: Theme.amber
    readonly property color oilColor: Theme.olive
    readonly property color crankColor: Theme.ochre
    readonly property color leverColor: Theme.warn
    readonly property color leverTint: brakeGoal.ready || running ? leverColor : Theme.iron
    readonly property vector2d lampSpot: Qt.vector2d(115, 60)
    readonly property vector2d oilSpot: Qt.vector2d(-83, 95)
    readonly property vector2d crankSpot: Qt.vector2d(-11, 60)
    readonly property vector2d leverSpot: Qt.vector2d(-120, -20)
    readonly property vector2d leverFoot: Qt.vector2d(leverSpot.x - 20 * Math.cos(leverAngle), leverSpot.y - 20 * Math.sin(leverAngle))
    readonly property vector2d tubeEnd: Qt.vector2d(62, 171)
    readonly property vector2d drumSide: Qt.vector2d(crankSpot.x + drumRadius, crankSpot.y)
    readonly property vector2d shaftEnd: Qt.vector2d(-frame.mirror * 182, 300)
    readonly property real gearSpread: 32
    readonly property real lampTilt: -0.3
    readonly property real drumRadius: 13
    readonly property real leverAngle: 1.1
    readonly property alias catSpot: cat
    property double bellSaid: 0
    property real sink: 0
    property real shaftShown: 0

    NumberAnimation on sink {
        running: clock.running
        from: 0
        to: 1
        duration: 40000
    }

    NumberAnimation on shaftShown {
        running: clock.running
        from: 0
        to: 1
        duration: 1800
    }

    function addWeight(pos, score) {
        if (!oiled || weightsFull)
            return false
        const now = Quest.add("f8.weights", 1, weightsNeeded)
        Narrator.meter(qsTr("CIĘŻAREK"), now, weightsNeeded)
        points(score, pos)
        if (now >= weightsNeeded) {
            sound("chime_chord")
            haptic("item_get")
            points(200, pos)
            say("f8.weights.full")
        } else if (now === weightsNeeded - 1) {
            say("f8.weights.last")
        }
        return true
    }

    function lampHit() {
        if (lit)
            return
        if (!lampGoal.ready) {
            sound("hit")
            haptic("hit")
            lampGoal.sayLock()
            return
        }
        Quest.lightFloor(8)
        sound("match_strike")
        sound("chime_chord")
        sound("light_on")
        haptic("light_on")
        lampWave.play()
        points(500, lampSpot)
        say("f8.lamp.lit")
    }

    function oilHit() {
        if (oiled)
            return
        if (!oilGoal.ready) {
            sound("gear_grind")
            haptic("hit")
            oilGoal.sayLock()
            return
        }
        Quest.set("f8.oiled")
        Quest.use("oilcan")
        sound("chime_chord")
        haptic("item_get")
        points(200, oilSpot)
        say("f8.oil.done")
    }

    function crankHit() {
        if (!crankGoal.ready) {
            sound("gear_grind")
            haptic("hit")
            crankGoal.sayLock()
            return
        }
        addWeight(crankSpot, 5)
    }

    function brakeHit() {
        if (running)
            return
        if (!brakeGoal.ready) {
            sound("hit")
            haptic("hit")
            brakeGoal.sayLock()
            return
        }
        Quest.set("f8.mechanism")
        sound("chime_chord")
        haptic("light_on")
        points(300, leverSpot)
        say("f8.mechanism")
    }

    function bellHit(pos) {
        haptic("hit")
        bellRing.restart()
        const now = SimClock.now
        if (!oiled) {
            if (now - bellSaid > 4000) {
                bellSaid = now
                say("f8.lock.oil")
            }
            return
        }
        if (addWeight(pos, 10) && weights < weightsNeeded - 1 && now - bellSaid > 4000) {
            bellSaid = now
            say("f8.bell")
        }
    }

    function gearTouched(pos) {
        if (!running)
            return
        sound("gear_tick", 0.5)
        haptic("hit")
        points(5, pos)
    }

    onQuestHit: function(questId) {
        if (questId === "f8.lamp")
            lampHit()
        else if (questId === "f8.oil")
            oilHit()
        else if (questId === "f8.crank")
            crankHit()
        else if (questId === "f8.brake")
            brakeHit()
        else if (questId === "f8.pendulum")
            bellHit(pendulumBall.position)
    }

    Gear {
        id: gearLeft
        position: Qt.vector2d(clock.lampSpot.x - clock.gearSpread * Math.cos(clock.lampTilt), clock.lampSpot.y - clock.gearSpread * Math.sin(clock.lampTilt))
        radius: 18
        toothDepth: 6
        angularSpeed: clock.running ? 1.6 : 0.7
        onTouched: clock.gearTouched(position)
    }

    Gear {
        id: gearRight
        position: Qt.vector2d(clock.lampSpot.x + clock.gearSpread * Math.cos(clock.lampTilt), clock.lampSpot.y + clock.gearSpread * Math.sin(clock.lampTilt))
        radius: 18
        toothDepth: 6
        angularSpeed: clock.running ? -1.6 : -0.7
        onTouched: clock.gearTouched(position)
    }

    StandupTarget {
        id: lampTarget
        position: clock.lampSpot
        angle: clock.lampTilt
        targetWidth: 12
        targetHeight: 24
        ridged: false
        score: 0
        questId: "f8.lamp"
        bodyColor: clock.lit ? clock.lampColor : Theme.brass
        lit: clock.lit
        lightColor: clock.lampColor
        latchLight: true
    }

    Item {
        x: clock.lampSpot.x
        y: clock.lampSpot.y
        z: Theme.zElements + 1
        rotation: clock.lampTilt * 180 / Math.PI

        Rectangle {
            x: -8
            y: 10
            width: 16
            height: 4
            radius: 2
            color: Theme.brass
        }

        Rectangle {
            x: -4
            y: 14
            width: 8
            height: 7
            radius: 3.5
            color: Theme.clear
            border.width: 2
            border.color: Theme.brass
        }

        Rectangle {
            x: -8
            y: -14
            width: 16
            height: 4
            radius: 2
            color: Theme.brass
        }

        Rectangle {
            x: -3
            y: -6
            width: 6
            height: 12
            radius: 3
            color: clock.lit ? Theme.paint : Theme.night
        }
    }

    LightWave {
        id: lampWave
        origin: clock.lampSpot
        durationMs: 900
        targets: [lampGoal.insert, oilGoal.insert, crankGoal.insert, brakeGoal.insert]
    }

    Objective {
        id: lampGoal
        step: "f8.lamp"
        symbol: "lamp"
        size: 48
        at: Qt.vector2d(clock.lampSpot.x, clock.lampSpot.y + 64)
        owners: [lampTarget, gearLeft, gearRight]
        color: clock.lampColor
        arrowSide: -1
        aim: clock.lampSpot
        along: 0.6
        lockText: "f8.lamp.dark"
    }

    KickoutHole {
        id: oilHole
        position: clock.oilSpot
        radius: 18
        score: 0
        questId: "f8.oil"
        ejectVelocity: Qt.vector2d(150, -260)
    }

    Canvas {
        id: funnel
        x: clock.oilSpot.x - width / 2
        y: clock.oilSpot.y - height
        z: Theme.zArt + 1
        width: 58
        height: 44
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = clock.oilColor
            ctx.beginPath()
            ctx.moveTo(1, 44)
            ctx.lineTo(57, 44)
            ctx.lineTo(33, 12)
            ctx.lineTo(25, 12)
            ctx.closePath()
            ctx.fill()
            ctx.fillRect(26, 0, 6, 13)
            ctx.fillStyle = Theme.night
            ctx.globalAlpha = 0.35
            ctx.beginPath()
            ctx.moveTo(38, 42)
            ctx.lineTo(48, 42)
            ctx.lineTo(31, 14)
            ctx.lineTo(29, 14)
            ctx.closePath()
            ctx.fill()
        }
    }

    Objective {
        id: oilGoal
        step: "f8.oiled"
        symbol: "oil_drop"
        size: 48
        owners: [oilHole]
        color: clock.oilColor
        arrowSide: -1
        aim: clock.oilSpot
        along: 0.68
        lockText: "f8.lock.oil"
    }

    Spinner {
        id: crank
        pivotPosition: clock.crankSpot
        length: 34
        thickness: 6
        score: 0
        questId: "f8.crank"
        soundName: "gear_tick"
        color: weightShaft.tint

        Rectangle {
            x: crank.length / 2 + 9
            y: crank.thickness / 2 - 4
            width: 8
            height: 8
            radius: 4
            color: weightShaft.tint
            border.width: 2
            border.color: Theme.paint
        }
    }

    Objective {
        id: crankGoal
        step: "f8.crank"
        symbol: "crank"
        size: 48
        at: Qt.vector2d(clock.crankSpot.x + 5, clock.crankSpot.y + 48)
        owners: [crank]
        color: clock.crankColor
        arrowSide: 1
        aim: Qt.vector2d(clock.crankSpot.x, clock.crankSpot.y - 19)
        along: 0.66
        lockText: "f8.crank.lock"
    }

    Item {
        id: weightShaft

        readonly property color tint: clock.oiled ? clock.crankColor : Theme.iron
        readonly property real cordX: clock.crankSpot.x - clock.drumRadius
        readonly property real highY: clock.crankSpot.y - clock.drumRadius - 14
        readonly property real lowY: clock.crankSpot.y - 75
        readonly property real weightY: clock.running ? highY - (highY - lowY) * 0.8 * clock.sink : lowY + (highY - lowY) * Math.min(clock.weights, clock.weightsNeeded) / clock.weightsNeeded

        z: Theme.zArt + 1

        Rectangle {
            readonly property vector2d span: clock.drumSide.minus(clock.tubeEnd)
            x: clock.tubeEnd.x
            y: clock.tubeEnd.y - 1
            width: span.length()
            height: 2
            transformOrigin: Item.Left
            rotation: Math.atan2(span.y, span.x) * 180 / Math.PI
            color: clock.oiled ? weightShaft.tint : Theme.brass
            opacity: clock.oiled ? 1 : 0.6
        }

        Rectangle {
            x: clock.crankSpot.x - width / 2
            y: clock.crankSpot.y - height / 2
            width: clock.drumRadius * 2
            height: width
            radius: width / 2
            color: Theme.night
            border.width: 3
            border.color: weightShaft.tint
        }

        Rectangle {
            x: weightShaft.cordX - 1
            y: weightShaft.weightY
            width: 2
            height: clock.crankSpot.y - weightShaft.weightY
            color: weightShaft.tint
        }

        LightPool {
            visible: clock.weightsFull && !clock.running
            x: weightShaft.cordX - radius
            y: weightShaft.highY + 12 - radius
            radius: 14
            color: clock.leverColor
            strength: 0.8
        }

        Rectangle {
            readonly property vector2d span: Qt.vector2d(weightShaft.cordX - 9, weightShaft.highY + 12).minus(clock.leverFoot)
            x: clock.leverFoot.x
            y: clock.leverFoot.y - 1
            width: span.length()
            height: 2
            transformOrigin: Item.Left
            rotation: Math.atan2(span.y, span.x) * 180 / Math.PI
            color: clock.leverTint
        }

        Item {
            readonly property color tint: clock.running ? clock.leverColor : clock.weightsFull ? Qt.lighter(clock.leverColor, 1.3) : Theme.iron
            x: weightShaft.cordX - 9
            y: weightShaft.highY + 4

            Rectangle {
                y: 6
                width: 18
                height: 4
                radius: 2
                color: parent.tint
            }

            Rectangle {
                x: 14
                width: 4
                height: 8
                radius: 1
                color: parent.tint
            }
        }

        Rectangle {
            x: weightShaft.cordX - width / 2
            y: weightShaft.weightY - height
            width: 14
            height: 20
            radius: 3
            color: weightShaft.tint
            border.width: 1
            border.color: Theme.night

            Behavior on y {
                enabled: !clock.running
                NumberAnimation { duration: 400; easing.type: Easing.OutBack }
            }

            Rectangle {
                x: 2
                y: 6
                width: parent.width - 4
                height: 2
                color: Theme.night
                opacity: 0.6
            }
        }
    }

    StandupTarget {
        id: brake
        position: clock.leverSpot
        angle: clock.leverAngle
        targetWidth: 40
        targetHeight: 7
        ridged: false
        score: 0
        questId: "f8.brake"
        bodyColor: clock.leverTint
        lit: clock.running
        lightColor: clock.leverColor
    }

    Rectangle {
        readonly property vector2d tip: Qt.vector2d(clock.leverSpot.x + 20 * Math.cos(clock.leverAngle), clock.leverSpot.y + 20 * Math.sin(clock.leverAngle))
        x: tip.x - width / 2
        y: tip.y - height / 2
        z: Theme.zElements + 1
        width: 12
        height: 12
        radius: 6
        color: clock.leverTint
        border.width: 2
        border.color: Theme.paint
    }

    Rectangle {
        x: clock.leverFoot.x - width / 2
        y: clock.leverFoot.y - height / 2
        z: Theme.zElements + 1
        width: 10
        height: 10
        radius: 5
        color: Theme.brass
    }

    Objective {
        id: brakeGoal
        step: "f8.brake"
        symbol: "lever"
        size: 48
        at: Qt.vector2d(clock.leverSpot.x - 14, clock.leverSpot.y + 54)
        owners: [brake]
        color: clock.leverColor
        arrowSide: 1
        aim: clock.leverSpot
        along: 0.93
        lockText: "f8.brake.lock"
    }

    CaptiveBall {
        id: pendulumBall
        position: Qt.vector2d(62, 175)
        angle: Math.PI / 2
        channelLength: 58
        channelWidth: 28
        ballRadius: 12
        startX: 8
        released: true
        rearmMs: 500
        questId: "f8.pendulum"
    }

    RubberPost {
        id: pendulumMouthLeft
        position: Qt.vector2d(48, 175)
        radius: 4
    }

    RubberPost {
        id: pendulumMouthRight
        position: Qt.vector2d(76, 175)
        radius: 4
    }

    Bumper {
        id: bellBumper
        position: Qt.vector2d(62, 235)
        radius: 12
        capped: false
        color: Theme.brass
        score: 0
        soundName: "bong"
        onHit: clock.bellHit(position)
    }

    Canvas {
        id: bell
        property real glow: 0
        x: bellBumper.position.x - width / 2
        y: bellBumper.position.y - 16
        z: Theme.zElements + 1
        width: 32
        height: 32
        antialiasing: true
        onGlowChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.beginPath()
            ctx.moveTo(1, 4)
            ctx.lineTo(31, 4)
            ctx.quadraticCurveTo(25, 8, 24, 17)
            ctx.quadraticCurveTo(23, 28, 16, 28)
            ctx.quadraticCurveTo(9, 28, 8, 17)
            ctx.quadraticCurveTo(7, 8, 1, 4)
            ctx.closePath()
            ctx.fillStyle = Theme.brass
            ctx.fill()
            ctx.globalAlpha = glow
            ctx.fillStyle = Theme.amber
            ctx.fill()
            ctx.globalAlpha = 1
            ctx.lineWidth = 1.5
            ctx.strokeStyle = Theme.paint
            ctx.stroke()
            ctx.fillStyle = Theme.brass
            ctx.fillRect(13, 28, 6, 4)
        }

        NumberAnimation on glow {
            id: bellRing
            running: false
            from: 1
            to: 0
            duration: 350
        }
    }

    Insert {
        symbol: "bell"
        size: 48
        cx: 62
        cy: 282
        owners: [pendulumBall, pendulumMouthLeft, pendulumMouthRight, bellBumper]
        paintColor: clock.crankColor
        lightColor: clock.crankColor
        insertState: crankGoal.insertState
    }

    Repeater {
        id: shaft

        readonly property vector2d span: clock.shaftEnd.minus(gearRight.position)
        readonly property real angle: Math.atan2(span.y, span.x)

        model: clock.running ? Math.floor((span.length() - 30) / 15) : 0

        Rectangle {
            required property int index
            readonly property real reach: 30 + index * 15
            x: gearRight.position.x + reach * Math.cos(shaft.angle) - width / 2
            y: gearRight.position.y + reach * Math.sin(shaft.angle) - height / 2
            z: Theme.zArt + 1
            width: 8
            height: 3
            radius: 1.5
            rotation: shaft.angle * 180 / Math.PI
            color: clock.crankColor
            opacity: index < clock.shaftShown * shaft.count ? 0.9 : 0
        }
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(-90, 205)
        iconOffset: Qt.vector2d(0, 70)
    }
}

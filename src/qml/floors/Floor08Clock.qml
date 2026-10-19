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
    readonly property color crankTint: oiled ? crankColor : Theme.iron
    readonly property vector2d lampSpot: Qt.vector2d(115, 60)
    readonly property vector2d oilSpot: Qt.vector2d(-92, 95)
    readonly property vector2d crankSpot: Qt.vector2d(-11, 60)
    readonly property vector2d weightSpot: Qt.vector2d(-11, 18)
    readonly property vector2d leverSpot: Qt.vector2d(-120, -20)
    readonly property vector2d bellSpot: Qt.vector2d(40, 257)
    readonly property vector2d shaftEnd: Qt.vector2d(-frame.mirror * 182, 300)
    readonly property real gearSpread: 45
    readonly property real lampTilt: -0.3
    readonly property real leverAngle: 1.1
    readonly property alias catSpot: cat
    property double bellSaid: 0
    property real shaftShown: 0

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
        if (lit || !lampGoal.ready)
            return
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
        if (oiled || !oilGoal.ready)
            return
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
        if (running || !brakeGoal.ready)
            return
        Quest.set("f8.mechanism")
        sound("chime_chord")
        haptic("light_on")
        points(300, leverSpot)
        say("f8.mechanism")
    }

    function bellHit(pos) {
        haptic("hit")
        sound("bong")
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
        if (questId === "f8.crank")
            crankHit()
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

    TableProp {
        position: clock.lampSpot
        angle: clock.lampTilt
        artWidth: 36
        artHeight: 48
        art: ["f8_lamp_dark", "f8_lamp_lit"]
        stageAt: [1]
        parts: [{ points: [[-10, -24], [10, -24], [14, -12], [14, 12], [10, 24], [-10, 24], [-14, 12], [-14, -12]] }]
        breaks: false
        needed: 1
        external: clock.lit ? 1 : 0
        active: lampGoal.ready
        showLamps: false
        kickSpeed: 200
        lightColor: clock.lampColor
        questId: "f8.lamp"
        onStruck: clock.lampHit()
        onBlocked: {
            if (!clock.lit) {
                sound("hit")
                haptic("hit")
                lampGoal.sayLock()
            }
        }
    }

    LightWave {
        id: lampWave
        origin: clock.lampSpot
        durationMs: 900
        targets: [funnel, weightsArt, lever]
    }

    Objective {
        id: lampGoal
        step: "f8.lamp"
        color: clock.lampColor
        arrowSide: -1
        aim: clock.lampSpot
        along: 0.6
        lockText: "f8.lamp.dark"
    }

    PropInlet {
        id: funnel
        position: clock.oilSpot
        artWidth: 68
        artHeight: 68
        art: clock.oiled ? ["f8_funnel_oiled"] : ["f8_funnel"]
        parts: [
            { points: [[-32, -34], [-17, -34], [-7, 12], [-15, 12]] },
            { points: [[17, -34], [32, -34], [15, 12], [7, 12]] },
            { points: [[-10, 2], [10, 2], [10, 14], [-10, 14]] }
        ]
        closedParts: [{ points: [[-17, -34], [17, -34], [7, 2], [-7, 2]] }]
        mouth: Qt.vector2d(0, -17)
        mouthRadius: 13
        active: oilGoal.ready && !clock.oiled
        ejectVelocity: Qt.vector2d(150, -260)
        showLamps: false
        lightColor: clock.oilColor
        questId: "f8.oil"
        onEntered: clock.oilHit()
        onBlocked: {
            if (!clock.oiled) {
                sound("gear_grind")
                haptic("hit")
                oilGoal.sayLock()
            }
        }
    }

    Objective {
        id: oilGoal
        step: "f8.oiled"
        color: clock.oilColor
        arrowSide: -1
        aim: clock.oilSpot
        along: 0.68
        lockText: "f8.lock.oil"
    }

    Spinner {
        id: crank
        pivotPosition: clock.crankSpot
        length: 40
        thickness: 6
        score: 0
        questId: "f8.crank"
        soundName: "gear_tick"
        color: clock.crankTint

        Rectangle {
            x: crank.length / 2 + 9
            y: crank.thickness / 2 - 4
            width: 8
            height: 8
            radius: 4
            color: clock.crankTint
            border.width: 2
            border.color: Theme.paint
        }
    }

    Objective {
        id: crankGoal
        step: "f8.crank"
        color: clock.crankColor
        arrowSide: 1
        aim: Qt.vector2d(clock.crankSpot.x, clock.crankSpot.y - 22)
        along: 0.66
        lockText: "f8.crank.lock"
    }

    PropArt {
        id: weightsArt
        position: clock.weightSpot
        artWidth: 56
        artHeight: 122
        image: "f8_weights_" + Math.min(4, Math.floor(clock.weights / 2))
        lightColor: clock.crankColor
    }

    TableProp {
        id: lever
        position: clock.leverSpot
        angle: clock.leverAngle
        artWidth: 50
        artHeight: 38
        art: ["f8_lever_up", "f8_lever_down"]
        mode: "toggle"
        parts: [{ points: [[-23, -15], [23, -15], [25, -10], [25, 10], [23, 15], [-23, 15], [-25, 10], [-25, -10]] }]
        active: brakeGoal.ready && !clock.running
        showLamps: false
        kickSpeed: 150
        lightColor: clock.leverColor
        questId: "f8.brake"
        onToggled: isOn => {
            if (isOn)
                clock.brakeHit()
        }
        onBlocked: {
            if (!clock.running) {
                sound("hit")
                haptic("hit")
                brakeGoal.sayLock()
            }
        }
        Component.onCompleted: {
            if (clock.running)
                on = true
        }
    }

    Objective {
        id: brakeGoal
        step: "f8.brake"
        color: clock.leverColor
        arrowSide: 1
        aim: clock.leverSpot
        along: 0.93
        lockText: "f8.brake.lock"
    }

    CaptiveBall {
        id: pendulumBall
        position: Qt.vector2d(40, 175)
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
        position: Qt.vector2d(26, 175)
        radius: 4
    }

    RubberPost {
        id: pendulumMouthRight
        position: Qt.vector2d(54, 175)
        radius: 4
    }

    TableProp {
        position: clock.bellSpot
        artWidth: 58
        artHeight: 63
        art: ["f8_bell"]
        parts: [{ points: [[-24, -24], [24, -24], [17, 0], [10, 19], [-10, 19], [-17, 0]] }]
        breaks: false
        needed: clock.weightsNeeded
        external: clock.weights
        swing: 14
        pivot: Qt.vector2d(0, 31)
        showLamps: false
        kickSpeed: 450
        lightColor: clock.crankColor
        onStruck: (progress, at) => clock.bellHit(at)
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

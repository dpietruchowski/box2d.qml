import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: clock

    index: 8
    lampPosition: Qt.point(lampSpot.x, lampSpot.y)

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
    readonly property color handsColor: Theme.warn
    readonly property color crankTint: oiled ? crankColor : Theme.iron
    readonly property vector2d lampSpot: Qt.vector2d(0, 205)
    readonly property vector2d oilSpot: Qt.vector2d(-120, 125)
    readonly property vector2d crankSpot: Qt.vector2d(-38, 35)
    readonly property vector2d weightSpot: Qt.vector2d(-40, -10)
    readonly property vector2d shelfSpot: Qt.vector2d(-125, -26)
    readonly property real shelfAngle: 1.1
    readonly property real shelfLength: 84
    readonly property real shelfDepth: 50
    readonly property vector2d dialCentre: Qt.vector2d(0, -150)
    readonly property real handsRadius: 70
    readonly property var handsAngles: [Math.PI, 5 * Math.PI / 6, 2 * Math.PI / 3]
    readonly property var handsSpots: handsAngles.map(
        a => Qt.vector2d(dialCentre.x + handsRadius * Math.cos(a), dialCentre.y + handsRadius * Math.sin(a)))
    readonly property int handsSet: running ? handsAngles.length : hands.progress
    readonly property vector2d handsNext: handsSpots[Math.min(hands.progress, handsAngles.length - 1)]
    readonly property real flipperArrowY: -442.4
    readonly property real handsArrowY: -250
    property double handsSaid: 0
    readonly property vector2d pendulumSpot: Qt.vector2d(130, 175)
    readonly property real pendulumLength: 58
    readonly property vector2d bellSpot: Qt.vector2d(pendulumSpot.x, pendulumSpot.y + pendulumLength + 35)
    readonly property vector2d shaftEnd: Qt.vector2d(-frame.mirror * 182, 300)
    readonly property real gearSpread: 52
    readonly property real lampTilt: 0.3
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

    function handsLocked() {
        hands.reset()
        sound("gear_grind")
        haptic("hit")
        const now = SimClock.now
        if (now - handsSaid > 4000) {
            handsSaid = now
            handsGoal.sayLock()
        }
    }

    function handStepped(index) {
        if (running)
            return
        if (!handsGoal.ready) {
            handsLocked()
            return
        }
        points(50, handsSpots[index])
    }

    function handsWrong() {
        if (running)
            return
        if (!handsGoal.ready) {
            handsLocked()
            return
        }
        sound("gear_grind")
        haptic("hit")
        const now = SimClock.now
        if (now - handsSaid > 4000) {
            handsSaid = now
            say("f8.hands.wrong")
        }
    }

    function handsDone() {
        if (running)
            return
        if (!handsGoal.ready) {
            handsLocked()
            return
        }
        Quest.set("f8.mechanism")
        sound("chime_chord")
        haptic("light_on")
        points(300, dialCentre)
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

    PropArt {
        z: Theme.zArt
        position: Qt.vector2d(0, -150)
        artWidth: 250
        artHeight: 156
        image: "f8_inlay"
        opacity: 0.3
    }

    Gear {
        id: gearLeft
        position: Qt.vector2d(clock.lampSpot.x - clock.gearSpread * Math.cos(clock.lampTilt), clock.lampSpot.y - clock.gearSpread * Math.sin(clock.lampTilt))
        radius: 20
        toothDepth: 7
        angularSpeed: clock.running ? 1.6 : 0.7
        onTouched: clock.gearTouched(position)
    }

    Gear {
        id: gearRight
        position: Qt.vector2d(clock.lampSpot.x + clock.gearSpread * Math.cos(clock.lampTilt), clock.lampSpot.y + clock.gearSpread * Math.sin(clock.lampTilt))
        radius: 20
        toothDepth: 7
        angularSpeed: clock.running ? -1.6 : -0.7
        onTouched: clock.gearTouched(position)
    }

    TableProp {
        position: clock.lampSpot
        angle: clock.lampTilt
        artWidth: 54
        artHeight: 72
        art: ["f8_lamp_dark", "f8_lamp_lit"]
        stageAt: [1]
        parts: [{ points: [[-15, -36], [15, -36], [21, -18], [21, 18], [15, 36], [-15, 36], [-21, 18], [-21, -18]] }]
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
        targets: [funnel, weightsArt]
    }

    Objective {
        id: lampGoal
        step: "f8.lamp"
        color: clock.lampColor
        arrowSide: -1
        aim: clock.lampSpot
        along: 0.8
        lockText: "f8.lamp.dark"
    }

    PropInlet {
        id: funnel
        position: clock.oilSpot
        artWidth: 88
        artHeight: 88
        art: clock.oiled ? ["f8_funnel_oiled"] : ["f8_funnel"]
        parts: [
            { points: [[-41.6, -44.2], [-22.1, -44.2], [-9.1, 15.6], [-19.5, 15.6]] },
            { points: [[22.1, -44.2], [41.6, -44.2], [19.5, 15.6], [9.1, 15.6]] },
            { points: [[-13, 2.6], [13, 2.6], [13, 18.2], [-13, 18.2]] }
        ]
        closedParts: [{ points: [[-22.1, -44.2], [22.1, -44.2], [9.1, 2.6], [-9.1, 2.6]] }]
        mouth: Qt.vector2d(0, -24)
        mouthRadius: 21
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
        along: 0.88
        lockText: "f8.lock.oil"
    }

    Spinner {
        id: crank
        pivotPosition: clock.crankSpot
        length: 56
        thickness: 10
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
        arrowSide: -1
        aim: Qt.vector2d(clock.crankSpot.x + 24, clock.crankSpot.y)
        along: 0.83
        lockText: "f8.crank.lock"
    }

    PropArt {
        id: weightsArt
        position: clock.weightSpot
        artWidth: 64
        artHeight: 140
        image: "f8_weights_" + Math.min(4, Math.floor(clock.weights / 2))
        lightColor: clock.crankColor
    }

    SequenceTargets {
        id: hands

        readonly property vector2d position: clock.handsNext

        positions: clock.handsSpots
        pattern: [0, 1, 2]
        questId: "f8.hands"
        questPrefix: "f8.hands"
        followNext: true
        targetWidth: 40
        score: 0
        soundName: "gear_tick"
        lightColor: clock.handsColor
        onStepped: index => clock.handStepped(index)
        onWrongHit: clock.handsWrong()
        onCompleted: clock.handsDone()
        Component.onCompleted: {
            if (clock.running)
                progress = pattern.length
        }
    }

    Repeater {
        model: clock.handsAngles.length

        Rectangle {
            required property int index
            readonly property real reach: clock.handsRadius - 28
            readonly property bool set: index < clock.handsSet
            readonly property bool next: !set && index === clock.handsSet && handsGoal.ready
            x: clock.dialCentre.x + reach * Math.cos(clock.handsAngles[index]) - width / 2
            y: clock.dialCentre.y + reach * Math.sin(clock.handsAngles[index]) - height / 2
            z: Theme.zArt + 1
            width: 10
            height: 10
            radius: 5
            color: set || next ? clock.handsColor : Theme.iron
            border.width: 1.5
            border.color: Theme.backdrop
            opacity: set ? 0.95 : next ? (hands.blinkStep % 2 ? 0.95 : 0.35) : 0.5
        }
    }

    Rectangle {
        readonly property real handAngle: clock.handsSet > 0 ? clock.handsAngles[clock.handsSet - 1] : -Math.PI / 2
        x: clock.dialCentre.x
        y: clock.dialCentre.y - height / 2
        z: Theme.zArt + 1
        width: 40
        height: 4
        radius: 2
        transformOrigin: Item.Left
        rotation: handAngle * 180 / Math.PI
        visible: clock.handsSet > 0
        color: clock.handsColor
        Behavior on rotation {
            NumberAnimation { duration: 260; easing.type: Easing.OutBack }
        }
    }

    Objective {
        id: handsGoal
        step: "f8.hands"
        color: clock.handsColor
        arrowSide: clock.handsNext.x > 0 ? 1 : -1
        aim: clock.handsNext
        along: (clock.handsArrowY - clock.flipperArrowY) / (clock.handsNext.y - clock.flipperArrowY)
        lockText: "f8.hands.lock"
    }

    Wall {
        positionA: Qt.vector2d(clock.shelfSpot.x - clock.shelfLength / 2 * Math.cos(clock.shelfAngle),
                               clock.shelfSpot.y - clock.shelfLength / 2 * Math.sin(clock.shelfAngle))
        positionB: Qt.vector2d(clock.shelfSpot.x + clock.shelfLength / 2 * Math.cos(clock.shelfAngle),
                               clock.shelfSpot.y + clock.shelfLength / 2 * Math.sin(clock.shelfAngle))
        thickness: clock.shelfDepth
        painted: false
    }

    PropArt {
        position: clock.shelfSpot
        angle: clock.shelfAngle
        artWidth: clock.shelfLength
        artHeight: clock.shelfDepth
        image: "f8_shelf"
        lightColor: Theme.brass
    }

    CaptiveBall {
        id: pendulumBall
        position: clock.pendulumSpot
        angle: Math.PI / 2
        channelLength: clock.pendulumLength
        channelWidth: 28
        ballRadius: 12
        startX: 8
        released: true
        rearmMs: 500
        questId: "f8.pendulum"
    }

    RubberPost {
        id: pendulumMouthLeft
        position: Qt.vector2d(clock.pendulumSpot.x - 16, clock.pendulumSpot.y)
        radius: 5
    }

    RubberPost {
        id: pendulumMouthRight
        position: Qt.vector2d(clock.pendulumSpot.x + 16, clock.pendulumSpot.y)
        radius: 5
    }

    Repeater {
        model: [-1, 1]

        Wall {
            required property int modelData
            positionA: Qt.vector2d(clock.pendulumSpot.x + modelData * 21, clock.pendulumSpot.y - 6)
            positionB: Qt.vector2d(clock.pendulumSpot.x + modelData * 38, clock.pendulumSpot.y - 33)
            thickness: 6
            fillColor: Theme.iron
        }
    }

    TableProp {
        position: clock.bellSpot
        artWidth: 75
        artHeight: 82
        art: ["f8_bell"]
        parts: [{ points: [[-31, -31], [31, -31], [22, 0], [13, 25], [-13, 25], [-22, 0]] }]
        breaks: false
        needed: clock.weightsNeeded
        external: clock.weights
        swing: 14
        pivot: Qt.vector2d(0, 40)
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

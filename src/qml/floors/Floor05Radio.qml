import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: radio

    index: 5
    lampPosition: Qt.point(-158, 112)

    readonly property bool phonesDone: {
        Quest.revision
        return Quest.has("f5.headphones")
    }
    readonly property bool telegraphDone: {
        Quest.revision
        return Quest.has("f5.telegraph")
    }
    readonly property color lampColor: Theme.amber
    readonly property color knobColor: Theme.sea
    readonly property color phonesColor: Theme.warn
    readonly property color telegraphColor: Theme.spark
    readonly property var wirePath: [[-105, -14], [-123, 30], [-143, 72]]
    readonly property real wireSpeed: 700
    readonly property vector2d lampSpot: Qt.vector2d(-158, 112)
    readonly property vector2d knobSpot: Qt.vector2d(58, 90)
    readonly property vector2d phonesSpot: Qt.vector2d(86, 20)
    readonly property vector2d telegraphSpot: Qt.vector2d(-34, 145)
    readonly property real telegraphTilt: -0.15
    readonly property var cableSpecs: [Qt.vector2d(-90, 220), Qt.vector2d(50, 222), Qt.vector2d(84, 185)]
    readonly property int shipMin: 60
    readonly property int shipMax: 80
    readonly property int needleStep: 20
    readonly property bool inShipRange: needle >= shipMin && needle <= shipMax
    readonly property vector2d dialSpot: Qt.vector2d(104, 140)
    readonly property real waveAngle: Math.atan2(phonesSpot.y - dialSpot.y, phonesSpot.x - dialSpot.x)
    readonly property var waveRadii: [44, 58, 72]
    readonly property var waveSizes: [26, 28, 30]
    readonly property var keyOffsets: [-54, 0, 54]
    readonly property int wavesLeft: waveOn ? Math.max(0, 3 - Math.floor(waveElapsed / 10)) : 0
    property real needle: 0
    property bool waveOn: false
    property bool waveReady: true
    property int waveElapsed: 0
    property int keysDown: 0

    function keyAt(index) {
        const offset = keyOffsets[index]
        return Qt.vector2d(telegraphSpot.x + offset * Math.cos(telegraphTilt),
                           telegraphSpot.y + offset * Math.sin(telegraphTilt))
    }

    function lampHit() {
        if (lit)
            return
        if (!lampGoal.ready) {
            lampGoal.sayLock()
            return
        }
        Quest.lightFloor(5)
        sound("match_strike")
        sound("chime_chord")
        haptic("light_on")
        lampWave.targets = [dialArt, telegraphKeys.itemAt(0), telegraphKeys.itemAt(1), telegraphKeys.itemAt(2)]
        lampWave.play()
        points(500, lampSpot)
        say("f5.lamp.lit")
    }

    function turnKnob() {
        if (waveOn)
            return
        needle = Math.min(100, needle + needleStep)
        Narrator.meter(qsTr("STROJENIE"), Math.round(needle), 100)
        updateWave()
    }

    function updateWave() {
        if (!inShipRange) {
            waveReady = true
            if (waveOn)
                loseWave()
        } else if (waveReady && !waveOn && !phonesDone) {
            waveReady = false
            catchWave()
        }
    }

    function catchWave() {
        waveOn = true
        waveElapsed = 0
        waveTimer.restart()
        Quest.set("f5.wave")
        sound("chime_chord")
        haptic("item_get")
        points(200, dialSpot)
        dialWave.play()
        say("f5.wave.caught")
    }

    function loseWave() {
        waveOn = false
        waveTimer.stop()
        if (!phonesDone)
            Quest.clear("f5.wave")
        sound("wood_creak")
        say("f5.wave.lost")
    }

    function phonesHit() {
        if (!waveOn || phonesDone)
            return
        waveOn = false
        waveTimer.stop()
        Quest.set("f5.headphones")
        sound("chime_chord")
        haptic("item_get")
        points(300, phonesSpot)
        say("f5.headphones")
    }

    function keyToggled(isOn) {
        if (telegraphDone)
            return
        keysDown += isOn ? 1 : -1
        keyTap.restart()
        if (keysDown < 3) {
            sound(isOn ? "chime_up" : "tick")
            if (isOn)
                points(20, telegraphSpot)
            return
        }
        Quest.set("f5.telegraph")
        sound("chime_chord")
        haptic("item_get")
        points(300, telegraphSpot)
        say("f5.telegraph")
    }

    function testArm() {
        waveOn = true
    }

    Component.onCompleted: {
        register("f5.telegraph", telegraphProxy)
        if (!phonesDone)
            Quest.clear("f5.wave")
    }

    QtObject {
        id: telegraphProxy

        function simulateHit() {
            for (let i = 0; i < telegraphKeys.count; ++i) {
                const key = telegraphKeys.itemAt(i)
                if (!key.on) {
                    key.simulateHit()
                    return
                }
            }
        }
    }

    onQuestHit: function(questId) {
        if (questId === "f5.lamp")
            lampHit()
        else if (questId === "f5.knob") {
            if (lit)
                turnKnob()
        } else if (questId === "f5.headphones")
            phonesHit()
    }

    SimTimer {
        id: needleTimer
        interval: 250
        repeat: true
        running: radio.needle > 0 && !radio.waveOn
        onTriggered: {
            radio.needle = Math.max(0, radio.needle - 1.5)
            radio.updateWave()
        }
    }

    SimTimer {
        interval: 1000
        repeat: true
        running: radio.waveOn
        onTriggered: radio.waveElapsed += 1
    }

    SimTimer {
        id: waveTimer
        interval: 30000
        onTriggered: radio.loseWave()
    }

    Ramp {
        id: wireRamp
        path: radio.wirePath
        minSpeed: radio.wireSpeed
        laneWidth: 50
        questId: "f5.lamp"
        score: 0
        soundName: "chime_up"
    }

    Wall {
        positionA: Qt.vector2d(-76, -18)
        positionB: Qt.vector2d(-55, -50)
        fillColor: Theme.brass
    }

    PropArt {
        position: radio.lampSpot
        artWidth: 58
        artHeight: 72
        image: radio.lit ? "f5_desklamp_lit" : "f5_desklamp_dark"
        lightColor: radio.lampColor
    }

    Objective {
        id: lampGoal
        step: "f5.lamp"
        color: radio.lampColor
        arrowSide: -1
        aim: wireRamp.entry
        along: 0.7
        lockText: "f5.lock.lamp"
    }

    LightWave {
        id: lampWave
        origin: radio.lampSpot
        durationMs: 900
    }

    Spinner {
        id: knobSpinner
        pivotPosition: radio.knobSpot
        length: 34
        thickness: 6
        angularDamping: 0.2
        turnAngle: Math.PI
        score: 0
        soundName: "radio_static"
        questId: "f5.knob"
    }

    Item {
        x: radio.knobSpot.x
        y: radio.knobSpot.y
        z: Theme.zElements + 1

        Rectangle {
            x: -16
            y: -16
            width: 32
            height: 32
            radius: 16
            color: Theme.brass
            border.width: 2.5
            border.color: Theme.wood
        }

        Repeater {
            model: 12

            Item {
                required property int index

                rotation: index * 30

                Rectangle {
                    x: -1.25
                    y: -21
                    width: 2.5
                    height: 6
                    color: Theme.wood
                }
            }
        }

        Rectangle {
            x: -6
            y: -6
            width: 12
            height: 12
            radius: 6
            color: radio.knobColor
        }
    }

    PropArt {
        id: dialArt
        position: radio.dialSpot
        artWidth: 88
        artHeight: 58
        image: "f5_dial"
        lightColor: radio.knobColor
    }

    Objective {
        id: knobGoal
        step: "f5.knob"
        color: radio.knobColor
        arrowSide: -1
        aim: Qt.vector2d(radio.knobSpot.x, radio.knobSpot.y - 17)
        along: 0.928
    }

    Item {
        z: Theme.zArt + 1

        Rectangle {
            x: radio.dialSpot.x
            y: radio.dialSpot.y - 17 - height / 2
            width: 28
            height: 2.5
            radius: 1.25
            color: radio.inShipRange ? radio.knobColor : Theme.imprint
            transformOrigin: Item.Left
            rotation: 180 - radio.needle * 1.8
        }
    }

    Repeater {
        model: 3

        PropArt {
            required property int index

            position: Qt.vector2d(radio.dialSpot.x + radio.waveRadii[index] * Math.cos(radio.waveAngle),
                                  radio.dialSpot.y + radio.waveRadii[index] * Math.sin(radio.waveAngle))
            angle: radio.waveAngle
            artWidth: radio.waveSizes[index]
            artHeight: radio.waveSizes[index] * 22 / 26
            image: "f5_wavearc"
            visible: radio.phonesDone || 2 - index < radio.wavesLeft
            lightColor: radio.phonesColor
        }
    }

    LightWave {
        id: dialWave
        origin: radio.dialSpot
        durationMs: 700
        targets: [phones]
    }

    PropInlet {
        id: phones
        position: radio.phonesSpot
        artWidth: 78
        artHeight: 64
        art: radio.phonesDone ? ["f5_headphones_on"] : ["f5_headphones"]
        parts: [
            { points: [[-35, -27], [-18, -27], [-18, 5], [-35, 5]] },
            { points: [[18, -27], [35, -27], [35, 5], [18, 5]] },
            { points: [[-18, -2], [18, -2], [18, 12], [-18, 12]] }
        ]
        closedParts: [{ points: [[-18, -27], [18, -27], [18, -2], [-18, -2]] }]
        mouth: Qt.vector2d(0, -15)
        mouthRadius: 14
        active: radio.waveOn && !radio.phonesDone
        ejectVelocity: Qt.vector2d(-190, -260)
        showLamps: false
        lightColor: radio.phonesColor
        questId: "f5.headphones"
        onEntered: radio.phonesHit()
        onBlocked: {
            if (!radio.phonesDone)
                phonesGoal.sayLock()
        }
    }

    Objective {
        id: phonesGoal
        step: "f5.headphones"
        color: radio.phonesColor
        arrowSide: 1
        aim: radio.phonesSpot
        along: 0.7
        lockText: "f5.phones.miss"
    }

    Repeater {
        id: telegraphKeys

        model: 3

        TableProp {
            required property int index

            position: radio.keyAt(index)
            angle: radio.telegraphTilt
            artWidth: 52
            artHeight: 39
            art: ["f5_key_up", "f5_key_down"]
            mode: "toggle"
            parts: [{ points: [[-23, -18], [23, -18], [26, -13], [26, 13], [23, 18], [-23, 18], [-26, 13], [-26, -13]] }]
            active: radio.lit && !radio.telegraphDone
            showLamps: false
            kickSpeed: 200
            lightColor: radio.telegraphColor
            questId: "f5.tg" + (index + 1)
            onToggled: isOn => radio.keyToggled(isOn)
            Component.onCompleted: {
                if (radio.telegraphDone)
                    on = true
            }
        }
    }

    Objective {
        id: telegraphGoal
        step: "f5.telegraph"
        color: radio.telegraphColor
        arrowSide: -1
        aim: radio.telegraphSpot
        along: 0.723
    }

    Item {
        id: keyTap

        function restart() { tap.restart() }

        z: Theme.zArt + 1
        opacity: 0

        LightPool {
            radius: 46
            x: radio.telegraphSpot.x - radius
            y: radio.telegraphSpot.y - radius
            color: radio.telegraphColor
            strength: 0.6
        }

        SequentialAnimation {
            id: tap
            NumberAnimation { target: keyTap; property: "opacity"; to: 1; duration: 60 }
            NumberAnimation { target: keyTap; property: "opacity"; to: 0; duration: 400; easing.type: Easing.OutQuad }
        }
    }

    Repeater {
        model: radio.cableSpecs

        Bumper {
            required property vector2d modelData

            position: modelData
            radius: 17
            soft: true
            score: 10
            image: "bumper_cable"
            soundName: "spark"
        }
    }

}

import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: radio

    index: 5
    lampPosition: Qt.point(-158, 100)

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
    readonly property vector2d lampSpot: Qt.vector2d(-158, 100)
    readonly property vector2d knobSpot: Qt.vector2d(40, 90)
    readonly property vector2d phonesSpot: Qt.vector2d(86, 20)
    readonly property vector2d telegraphSpot: Qt.vector2d(-45, 125)
    readonly property real telegraphTilt: -0.15
    readonly property var cableSpecs: [Qt.vector2d(-90, 220), Qt.vector2d(50, 222), Qt.vector2d(84, 185)]
    readonly property int shipMin: 60
    readonly property int shipMax: 80
    readonly property int needleStep: 20
    readonly property bool inShipRange: needle >= shipMin && needle <= shipMax
    readonly property vector2d dialSpot: Qt.vector2d(52, 135)
    readonly property vector2d phonesSymbol: Qt.vector2d(phonesGoal.insert.x + phonesGoal.insert.width / 2,
                                                         phonesGoal.insert.y + phonesGoal.insert.height / 2)
    readonly property real waveAngle: Math.atan2(phonesSymbol.y - dialSpot.y, phonesSymbol.x - dialSpot.x)
    readonly property var waveRadii: [26, 37, 48]
    readonly property var waveSizes: [22, 24, 26]
    readonly property vector2d keySpot: Qt.vector2d(-45, 176)
    readonly property var morseSymbols: ["morse_dot", "morse_dot", "morse_dash"]
    readonly property var morseOffsets: [-30, 0, 34]
    readonly property int wavesLeft: waveOn ? Math.max(0, 3 - Math.floor(waveElapsed / 10)) : 0
    property real needle: 0
    property bool waveOn: false
    property bool waveReady: true
    property int waveElapsed: 0
    property int telegraphStep: 0

    function morseAt(index) {
        const offset = morseOffsets[index]
        return Qt.vector2d(telegraphSpot.x + offset * Math.cos(telegraphTilt),
                           telegraphSpot.y + offset * Math.sin(telegraphTilt))
    }

    function morseState(index) {
        if (telegraphDone || telegraphStep > index)
            return "lit"
        if (!lit)
            return "off"
        return index === telegraphStep ? "ready" : "off"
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

    function telegraphHit(index) {
        if (!lit || telegraphDone)
            return
        const correct = index === telegraphStep
        telegraphStep = correct ? telegraphStep + 1 : (index === 0 ? 1 : 0)
        if (!correct) {
            sound("bump")
            return
        }
        keyTap.restart()
        if (telegraphStep === 3) {
            Quest.set("f5.telegraph")
            sound("chime_chord")
            points(300, keySpot)
            say("f5.telegraph")
            return
        }
        sound("chime_up")
        points(20, keySpot)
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
            radio.simulate("f5.tg" + (radio.telegraphStep + 1))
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
        else if (questId.startsWith("f5.tg"))
            telegraphHit(Number(questId.slice(-1)) - 1)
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

    Objective {
        id: lampGoal
        step: "f5.lamp"
        symbol: "desk_lamp"
        size: 48
        at: radio.lampSpot
        owners: [wireRamp]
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
        targets: [lampGoal.insert, knobGoal.insert, telegraphGoal.insert]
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
            x: -11
            y: -11
            width: 22
            height: 22
            radius: 11
            color: Theme.brass
            border.width: 2
            border.color: Theme.wood
        }

        Repeater {
            model: 12

            Item {
                required property int index

                rotation: index * 30

                Rectangle {
                    x: -1
                    y: -14
                    width: 2
                    height: 4
                    color: Theme.wood
                }
            }
        }

        Rectangle {
            x: -4
            y: -4
            width: 8
            height: 8
            radius: 4
            color: radio.knobColor
        }
    }

    Objective {
        id: knobGoal
        step: "f5.knob"
        symbol: "tuning_dial"
        size: 48
        at: radio.dialSpot
        color: radio.knobColor
        arrowSide: -1
        aim: Qt.vector2d(radio.knobSpot.x, radio.knobSpot.y - 17)
        along: 0.928
    }

    Item {
        z: Theme.zArt + 1

        Rectangle {
            readonly property real unit: 48 * Theme.symbolScale / 64
            x: radio.dialSpot.x
            y: radio.dialSpot.y - 14 * unit - height / 2
            width: 21 * unit
            height: 2.5
            radius: 1.25
            color: radio.inShipRange ? radio.knobColor : Theme.imprint
            transformOrigin: Item.Left
            rotation: 180 - radio.needle * 1.8
        }
    }

    Repeater {
        model: 3

        Insert {
            required property int index

            symbol: "radio_arc_1"
            size: radio.waveSizes[index]
            cx: radio.dialSpot.x + radio.waveRadii[index] * Math.cos(radio.waveAngle)
            cy: radio.dialSpot.y + radio.waveRadii[index] * Math.sin(radio.waveAngle)
            rotation: radio.waveAngle * 180 / Math.PI
            visible: radio.phonesDone || 2 - index < radio.wavesLeft
            insertState: radio.phonesDone ? "lit" : "ready"
            paintColor: radio.phonesColor
            lightColor: radio.phonesColor
        }
    }

    LightWave {
        id: dialWave
        origin: radio.dialSpot
        durationMs: 700
        targets: [phonesGoal.insert]
    }

    KickoutHole {
        id: phonesHole
        position: radio.phonesSpot
        radius: 18
        questId: "f5.headphones"
        active: !radio.phonesDone
        locked: !radio.waveOn
        soundName: "radio_beep"
        score: 0
        ejectVelocity: Qt.vector2d(-190, -260)
        onLockedTouched: phonesGoal.sayLock()
    }

    Objective {
        id: phonesGoal
        step: "f5.headphones"
        symbol: "headphones"
        size: 48
        at: radio.phonesSpot
        owners: [phonesHole]
        color: radio.phonesColor
        arrowSide: 1
        aim: radio.phonesSpot
        along: 0.761
        lockText: "f5.phones.miss"
    }

    Repeater {
        model: 3

        Item {
            id: morse

            required property int index

            Insert {
                symbol: radio.morseSymbols[morse.index]
                size: morse.index === 2 ? 40 : 30
                cx: plate.position.x
                cy: plate.position.y
                owners: [plate]
                paintOpacity: 0.55
                paintColor: radio.telegraphColor
                lightColor: radio.telegraphColor
                insertState: radio.morseState(morse.index)
            }

            StandupTarget {
                id: plate

                position: radio.morseAt(morse.index)
                angle: radio.telegraphTilt
                targetWidth: morse.index === 2 ? 40 : 26
                targetHeight: morse.index === 2 ? 18 : 26
                bodyColor: Theme.clear
                ridged: false
                edgeColor: Theme.clear
                questId: "f5.tg" + (morse.index + 1)
                score: 0
                lit: radio.telegraphDone || radio.telegraphStep > morse.index
                lightColor: radio.telegraphColor
                soundName: "tick"
            }
        }
    }

    Objective {
        id: telegraphGoal
        step: "f5.telegraph"
        symbol: "telegraph_key"
        size: 48
        at: radio.keySpot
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
            x: radio.keySpot.x - radius
            y: radio.keySpot.y - radius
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
            color: Theme.iron
            soundName: "spark"
        }
    }

}

import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: radio

    index: 5
    lampPosition: Qt.point(-142, 2.7)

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
    readonly property vector2d lampSpot: Qt.vector2d(-156, 2.7)
    readonly property vector2d knobSpot: Qt.vector2d(40, 34.3)
    readonly property vector2d phonesSpot: Qt.vector2d(86, -35.3)
    readonly property vector2d telegraphSpot: Qt.vector2d(-86, 72.3)
    readonly property real telegraphTilt: -0.15
    readonly property vector2d cableCentre: Qt.vector2d(-6, 138.8)
    readonly property var cableSpecs: [Qt.vector2d(-90, 162.3), Qt.vector2d(50, 164.8), Qt.vector2d(84, 128.1)]
    readonly property int shipMin: 60
    readonly property int shipMax: 80
    readonly property int needleStep: 20
    readonly property bool inShipRange: needle >= shipMin && needle <= shipMax
    property real needle: 0
    property bool waveOn: false
    property bool waveReady: true
    property int telegraphStep: 0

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
        waveTimer.restart()
        Quest.set("f5.wave")
        sound("chime_chord")
        haptic("item_get")
        points(200, knobSpot)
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
        if (telegraphStep === 3) {
            Quest.set("f5.telegraph")
            sound("chime_chord")
            points(300, telegraphSpot)
            say("f5.telegraph")
            return
        }
        sound("chime_up")
        points(20, telegraphSpot)
    }

    function testArm() {
        waveOn = true
    }

    Component.onCompleted: {
        if (!phonesDone)
            Quest.clear("f5.wave")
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

    Timer {
        id: needleTimer
        interval: 250
        repeat: true
        running: radio.needle > 0 && !radio.waveOn
        onTriggered: {
            radio.needle = Math.max(0, radio.needle - 1.5)
            radio.updateWave()
        }
    }

    Timer {
        id: waveTimer
        interval: 20000
        onTriggered: radio.loseWave()
    }

    StandupTarget {
        position: Qt.vector2d(-162, 2.7)
        targetWidth: 12
        targetHeight: 54
        questId: "f5.lamp"
        score: 0
        lit: radio.lit
        lightColor: radio.lampColor
        soundName: "wood_knock"
    }

    Objective {
        id: lampGoal
        step: "f5.lamp"
        symbol: "desk_lamp"
        size: 44
        at: Qt.vector2d(-132, 15.3)
        color: radio.lampColor
        arrowSide: -1
        aim: radio.lampSpot
        along: 0.751
        lockText: "f5.lock.lamp"
    }

    LightWave {
        id: lampWave
        origin: radio.lampSpot
        durationMs: 900
        targets: [lampGoal.insert, knobGoal.insert, telegraphGoal.insert]
    }

    Spinner {
        pivotPosition: radio.knobSpot
        length: 34
        thickness: 6
        angularDamping: 0.2
        turnAngle: Math.PI
        score: 0
        soundName: "radio_static"
        questId: "f5.knob"
    }

    Wall {
        positionA: Qt.vector2d(12, 16.6)
        positionB: Qt.vector2d(12, 52.1)
    }

    Wall {
        positionA: Qt.vector2d(68, 16.6)
        positionB: Qt.vector2d(68, 52.1)
    }

    Wall {
        positionA: Qt.vector2d(12, 52.1)
        positionB: Qt.vector2d(40, 62.2)
    }

    Wall {
        positionA: Qt.vector2d(40, 62.2)
        positionB: Qt.vector2d(68, 52.1)
    }

    Objective {
        id: knobGoal
        step: "f5.knob"
        symbol: "tuning_knob"
        size: 34
        at: Qt.vector2d(92, 59.7)
        color: radio.knobColor
        arrowSide: -1
        aim: Qt.vector2d(40, 16.6)
        along: 0.928
    }

    KickoutHole {
        position: radio.phonesSpot
        radius: 18
        questId: "f5.headphones"
        active: !radio.phonesDone
        locked: !radio.waveOn
        soundName: "radio_beep"
        score: 0
        ejectVelocity: Qt.vector2d(-180, -260)
        onLockedTouched: phonesGoal.sayLock()
    }

    Objective {
        id: phonesGoal
        step: "f5.headphones"
        symbol: "headphones"
        size: 50
        at: Qt.vector2d(radio.phonesSpot.x, radio.phonesSpot.y + 50)
        color: radio.phonesColor
        arrowSide: 1
        aim: radio.phonesSpot
        along: 0.761
        lockText: "f5.phones.miss"
    }

    Repeater {
        model: 3

        StandupTarget {
            required property int index
            position: Qt.vector2d(radio.telegraphSpot.x + 30 * (index - 1),
                                  radio.telegraphSpot.y + 30 * (index - 1) * Math.tan(radio.telegraphTilt))
            angle: radio.telegraphTilt
            targetWidth: 24
            targetHeight: 12
            ridged: false
            questId: "f5.tg" + (index + 1)
            score: 0
            lit: radio.telegraphDone || radio.telegraphStep > index
            lightColor: radio.telegraphColor
            soundName: "tick"
        }
    }

    Objective {
        id: telegraphGoal
        step: "f5.telegraph"
        symbol: "telegraph_key"
        size: 40
        at: Qt.vector2d(-86, 97.7)
        color: radio.telegraphColor
        arrowSide: -1
        aim: radio.telegraphSpot
        along: 0.723
    }

    Repeater {
        model: radio.cableSpecs

        Bumper {
            required property vector2d modelData

            position: modelData
            radius: 17
            soft: true
            score: 0
            color: Theme.iron
            soundName: "spark"
        }
    }

    Decal {
        symbol: "spark_cable"
        size: 48
        cx: radio.cableCentre.x
        cy: radio.cableCentre.y
        color: Theme.imprint
        opacity: 0.6
    }
}

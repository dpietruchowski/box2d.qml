import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: root

    property real value: 0
    property real stepPerSpin: 8
    property real decayPerSec: 4
    property real targetMin: 40
    property real targetMax: 60
    property int lockMs: 20000
    property string questId
    property var floor: null
    readonly property bool inRange: value >= targetMin && value <= targetMax
    readonly property real holdProgress: lockTimer.running ? 1 - lockTimer.remainingTime / lockMs : (tunedDone ? 1 : 0)
    property bool tunedDone: false
    property int meterGapMs: 1000

    signal tuned()

    function spin() {
        if (tunedDone)
            return
        value = Math.min(100, value + stepPerSpin)
        if (!meterGate.running) {
            Narrator.meter(qsTr("Strojenie"), Math.round(value), 100)
            meterGate.restart()
        }
    }

    function reset() {
        lockTimer.stop()
        tunedDone = false
        value = 0
    }

    function simulateHit() {
        spin()
    }

    onInRangeChanged: {
        if (inRange && !tunedDone)
            lockTimer.start()
        else
            lockTimer.stop()
    }

    Component.onCompleted: Kit.enroll(root)

    SimTimer {
        id: decay
        interval: 100
        running: !root.tunedDone
        repeat: true
        onTriggered: root.value = Math.max(0, root.value - root.decayPerSec * 0.1)
    }

    SimTimer {
        id: lockTimer
        interval: root.lockMs
        onTriggered: {
            root.tunedDone = true
            decay.stop()
            Kit.report(root)
            root.tuned()
        }
    }

    SimTimer {
        id: meterGate
        interval: root.meterGapMs
    }

    Item {
        id: face
        width: 48
        height: 48
        rotation: root.value * 1.8 - 90

        Insert {
            cx: face.width / 2
            cy: face.height / 2
            size: face.width
            symbol: "compass_needle"
            insertState: root.inRange ? "lit" : "ready"
        }
    }
}

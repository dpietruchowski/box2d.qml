import QtQuick
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: root

    property var positions: []
    property var symbols: []
    property var pattern: [0, 1, 2]
    property string questPrefix
    property string questId
    property int blinkMs: 450
    property var floor: null
    property int progress: 0
    property int blinkStep: 0
    readonly property bool complete: progress >= pattern.length
    readonly property int count: positions.length
    readonly property int litIndex: {
        const phase = blinkStep % (pattern.length + 1)
        return complete || phase >= pattern.length ? -1 : pattern[phase]
    }

    signal completed()
    signal wrongHit(int index)

    function targetAt(index) {
        return repeater.itemAt(index)
    }

    function stateOf(index) {
        if (complete)
            return "done"
        return index === litIndex ? "lit" : "ready"
    }

    function reset() {
        progress = 0
        blinkStep = 0
    }

    function hit(index) {
        if (complete)
            return
        if (index === pattern[progress]) {
            progress += 1
            if (complete) {
                blinkStep = 0
                blink.stop()
                Kit.report(root)
                completed()
            }
            return
        }
        reset()
        wrongHit(index)
    }

    function simulateHit() {
        if (complete)
            return
        const t = targetAt(pattern[progress])
        if (t)
            t.simulateHit()
    }

    Component.onCompleted: Kit.enroll(root)

    Timer {
        id: blink
        interval: root.blinkMs
        running: !root.complete
        repeat: true
        onTriggered: root.blinkStep += 1
    }

    Repeater {
        id: repeater
        model: root.count

        StandupTarget {
            required property int index

            position: root.positions[index]
            symbol: root.symbols[index] !== undefined ? root.symbols[index] : ""
            questId: root.questPrefix ? root.questPrefix + "." + index : ""
            insertState: root.stateOf(index)
            active: !root.complete
            onStruck: root.hit(index)
        }
    }
}

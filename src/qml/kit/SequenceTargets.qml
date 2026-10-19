import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import ".."
import "kit.js" as Kit

Item {
    id: root

    property var positions: []
    property var symbols: []
    property var pattern: [0, 1, 2]
    property string questPrefix
    property string questId
    property var questIds: []
    property int blinkMs: 450
    property real angle: 0
    property real targetWidth: 44
    property real targetHeight: 10
    property bool ridged: true
    property real symbolSize: 44
    property real symbolOffset: 0
    property color lightColor: Theme.amber
    property string soundName: "wood_knock"
    property int score: 100
    property bool followNext: false
    property bool symbolOnTarget: false
    property real readyLow: 0.3
    property real readyHigh: 0.5
    property color bodyColor: Theme.brass
    property color edgeColor: Theme.backdrop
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
    signal stepped(int index, int step)

    function targetAt(index) {
        return repeater.itemAt(index)
    }

    function stateOf(index) {
        if (complete)
            return "done"
        if (followNext) {
            if (pattern.indexOf(index) < progress)
                return "lit"
            return index === pattern[progress] ? "ready" : "off"
        }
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
            stepped(index, progress)
            if (complete) {
                blinkStep = 0
                blink.stop()
                Kit.report(root)
                completed()
            }
            return
        }
        if (followNext && pattern.indexOf(index) < progress)
            return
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

    SimTimer {
        id: blink
        interval: root.blinkMs
        running: !root.complete
        repeat: true
        onTriggered: root.blinkStep += 1
    }

    Repeater {
        id: repeater
        model: root.count

        Item {
            id: cell

            required property int index
            readonly property vector2d at: root.positions[index]

            function simulateHit() { plate.simulateHit() }

            Insert {
                visible: root.symbols[cell.index] !== undefined
                symbol: root.symbols[cell.index] !== undefined ? root.symbols[cell.index] : ""
                size: root.symbolSize
                cx: cell.at.x - Math.sin(root.angle) * root.symbolOffset
                cy: cell.at.y + Math.cos(root.angle) * root.symbolOffset
                owners: root.symbolOnTarget ? [plate] : []
                paintOpacity: root.symbolOnTarget ? 0.55 : 0.3
                lightColor: root.lightColor
                readyLow: root.readyLow
                readyHigh: root.readyHigh
                insertState: root.stateOf(cell.index)
            }

            StandupTarget {
                id: plate

                position: cell.at
                angle: root.angle
                targetWidth: root.targetWidth
                targetHeight: root.targetHeight
                ridged: root.ridged
                lightColor: root.lightColor
                bodyColor: root.bodyColor
                edgeColor: root.edgeColor
                soundName: root.soundName
                score: root.score
                questId: root.questIds[cell.index] !== undefined ? root.questIds[cell.index]
                         : root.questPrefix ? root.questPrefix + "." + cell.index : ""
                active: !root.complete
                onStruck: root.hit(cell.index)
            }
        }
    }
}

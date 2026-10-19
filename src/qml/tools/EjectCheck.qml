import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"
import "../kit"

Window {
    id: root

    readonly property var args: parseArgs(typeof harnessArgs === "string" ? harnessArgs : "")
    readonly property var specs: (args.holes || "3:-83:-90").split(",").map(function(text) {
        const parts = text.split(":")
        return { floor: Number(parts[0]), x: Number(parts[1]), y: Number(parts[2]) }
    })
    readonly property real sampleMs: 100
    readonly property int sampleCount: 40
    readonly property var flow: game.flowItem
    readonly property var stage: game.stageItem
    property int current: -1
    property int samples: 0
    property bool placed: false
    property real lastY: 0

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    visible: true
    color: Theme.backdrop

    function parseArgs(text) {
        const result = {}
        const parts = text.split(" ")
        for (let i = 0; i < parts.length; ++i) {
            const pair = parts[i].split("=")
            if (pair.length === 2)
                result[pair[0]] = pair[1]
        }
        return result
    }

    function skipNarrator() {
        while (Narrator.active !== null || Narrator.queue.length > 0)
            Narrator.skip()
    }

    function startSpec() {
        const spec = specs[current]
        stage.hold = false
        flow.devJump(spec.floor)
        flow.phase = "play"
        Quest.lightFloor(spec.floor)
        Quest.clear("f3.cat")
        if (stage.floorItem.testArm !== undefined)
            stage.floorItem.testArm()
        placed = false
        samples = 0
        trace.interval = 600
        trace.restart()
    }

    function trailText() {
        const p = flow.mainBall.position
        return "t=" + (samples * sampleMs) + " local=(" + Math.round(p.x) + "," + Math.round(stage.localY(flow.mainBall)) + ") held=" + flow.mainBall.held
    }

    LighthouseGame {
        id: game
        anchors.fill: parent
    }

    Timer {
        id: trace
        repeat: true
        onTriggered: {
            root.skipNarrator()
            const spec = root.specs[root.current]
            if (!root.placed) {
                root.stage.balls.place(root.flow.mainBall, root.stage.worldPoint(spec.x, spec.y), Qt.vector2d(0, 0))
                root.placed = true
                trace.interval = root.sampleMs
                console.log("EJECT start floor " + spec.floor + " hole (" + spec.x + "," + spec.y + ")")
                return
            }
            root.samples += 1
            console.log("EJECT " + root.trailText())
            if (root.samples >= root.sampleCount) {
                trace.stop()
                root.current += 1
                if (root.current >= root.specs.length)
                    Qt.quit()
                else
                    root.startSpec()
            }
        }
    }

    Timer {
        running: true
        interval: 800
        onTriggered: {
            Quest.resetNight()
            stage.reload()
            begin.start()
        }
    }

    Timer {
        id: begin
        interval: 600
        onTriggered: {
            root.flow.startShift()
            root.current = 0
            go.start()
        }
    }

    Timer {
        id: go
        interval: 600
        onTriggered: root.startSpec()
    }
}

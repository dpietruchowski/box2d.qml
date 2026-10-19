import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"
import "../kit"

Window {
    id: root

    readonly property var args: parseArgs(typeof harnessArgs === "string" ? harnessArgs : "")
    readonly property real topInset: Number(args.top || 0)
    readonly property real bottomInset: Number(args.bottom || 0)
    readonly property string outName: (args.out || "tmp/phone") + "/" + (args.tag || "shot")
    readonly property var flow: game.flowItem
    readonly property var stage: game.stageItem
    property int step: 0

    width: Number(args.w || 411)
    height: Number(args.h || 914)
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

    function shot(scene) {
        frame.grabToImage(function(result) { result.saveToFile(root.outName + "-" + scene + ".png") })
    }

    function skipNarrator() {
        while (Narrator.active !== null || Narrator.queue.length > 0)
            Narrator.skip()
    }

    function holdBall(x, y) {
        stage.hold = false
        flow.phase = "play"
        stage.balls.place(flow.mainBall, stage.worldPoint(x, y), Qt.vector2d(0, 0))
        freezer.restart()
    }

    Timer {
        id: freezer
        interval: 40
        onTriggered: root.stage.hold = true
    }

    Item {
        id: frame
        anchors.fill: parent

        LighthouseGame {
            id: game
            anchors.fill: parent
            Component.onCompleted: {
                if (game.safeTop !== undefined) {
                    game.safeTop = root.topInset
                    game.safeBottom = root.bottomInset
                }
            }
        }

        Rectangle {
            width: parent.width
            height: root.topInset
            color: "#80ff00ff"
        }

        Rectangle {
            width: parent.width
            height: root.bottomInset
            anchors.bottom: parent.bottom
            color: "#80ff00ff"
        }
    }

    readonly property var steps: [
        { wait: 400, run: function() {
            Quest.resetNight()
            stage.reload()
        } },
        { wait: 400, run: function() {
            flow.startShift()
            for (const flag of String(args.grant || "").split(",").filter(f => f !== ""))
                Quest.devGrant(flag)
        } },
        { wait: 1200, run: function() {
            shot("launch")
        } },
        { wait: 200, run: function() {
            skipNarrator()
            holdBall(0, 100)
        } },
        { wait: 700, run: function() {
            shot("mid")
        } },
        { wait: 150, run: function() {
            holdBall(-20, 380)
        } },
        { wait: 700, run: function() {
            shot("high")
        } },
        { wait: 150, run: function() {
            holdBall(-40, -360)
        } },
        { wait: 700, run: function() {
            shot("flippers")
        } },
        { wait: 150, run: function() {
            holdBall(0, -120)
        } },
        { wait: 700, run: function() {
            shot("lowhalf")
        } },
        { wait: 150, run: function() {
            stage.hold = false
            flow.devJump(Number(args.upper || 6))
            flow.phase = "play"
        } },
        { wait: 400, run: function() {
            skipNarrator()
            holdBall(0, 150)
        } },
        { wait: 900, run: function() {
            shot("upper")
        } },
        { wait: 300, run: function() {
            Qt.quit()
        } }
    ]

    Timer {
        running: true
        repeat: false
        interval: root.steps[0].wait
        onTriggered: {
            root.steps[root.step].run()
            root.step += 1
            if (root.step < root.steps.length) {
                interval = root.steps[root.step].wait
                restart()
            }
        }
    }
}

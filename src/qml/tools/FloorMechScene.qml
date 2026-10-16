import QtQuick
import QtQuick.Window
import Box2D 1.0
import "../kit"
import "../game"
import ".."

Window {
    id: root

    width: 460
    height: 900
    visible: true
    color: Theme.backdrop
    title: "FloorMech"

    World {
        id: physics
        x: root.width / 2
        y: root.height / 2
        pixelsPerMeter: 100
        stepsPerTick: 4
        gravity: Qt.vector2d(0, -12)
        running: true
        transform: Scale { yScale: -1 }

        Item {
            id: fakeFloor

            property var elements: ({})
            property var hits: []

            function reportHit(questId) {
                hits = hits.concat([questId])
                console.log("reportHit", questId)
            }
            function register(questId, element) {
                const copy = Object.assign({}, elements)
                copy[questId] = element
                elements = copy
            }
            function points(score, pos) {}

            Rectangle {
                x: -220
                y: -440
                width: 440
                height: 880
                color: Theme.tone(10)
            }

            Wall { positionA: Qt.vector2d(-220, -440); positionB: Qt.vector2d(-220, 440) }
            Wall { positionA: Qt.vector2d(220, -440); positionB: Qt.vector2d(220, 440) }
            Wall { positionA: Qt.vector2d(-220, 440); positionB: Qt.vector2d(220, 440) }
            Wall { positionA: Qt.vector2d(-220, -440); positionB: Qt.vector2d(220, -440) }

            CatSpot {
                id: cat
                position: Qt.vector2d(-150, 330)
                present: true
                yarnCooldownMs: 120000
                onYarnRequested: (pos) => console.log("yarn requested", pos.x, pos.y)
            }

            SequenceTargets {
                id: seq
                positions: [Qt.vector2d(-60, 300), Qt.vector2d(20, 300), Qt.vector2d(100, 300)]
                symbols: ["bell", "lamp", "key"]
                pattern: [0, 2, 1]
                questPrefix: "kit.seq"
                questId: "kit.seq.done"
                onCompleted: console.log("sequence completed")
                onWrongHit: (index) => console.log("sequence wrong hit", index)
            }

            TuningDial {
                id: dial
                x: -190
                y: -390
                stepPerSpin: 8
                decayPerSec: 4
                targetMin: 40
                targetMax: 60
                lockMs: 1500
                questId: "kit.dial"
                onTuned: console.log("dial tuned")
            }

            Ball { position: Qt.vector2d(-40, 200) }
            Ball { position: Qt.vector2d(150, 380) }
        }
    }

    Timer {
        interval: 100
        running: true
        onTriggered: root.exercise()
    }

    Timer {
        id: report
        interval: 2800
        running: true
        onTriggered: console.log("dial value", Math.round(dial.value), "tunedDone", dial.tunedDone, "decayed", dial.value < 60)
    }

    function exercise() {
        cat.simulateHit()
        cat.simulateHit()
        console.log("cat hits done, cooldown active")
        seq.hit(1)
        seq.hit(0)
        seq.simulateHit()
        seq.simulateHit()
        for (let i = 0; i < 6; ++i)
            dial.spin()
        console.log("elements", Object.keys(fakeFloor.elements).sort().join(" "))
    }
}

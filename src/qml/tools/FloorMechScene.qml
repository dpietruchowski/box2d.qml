import QtQuick
import QtQuick.Window
import Box2D 1.0
import "../kit"
import "../game"
import ".."

Window {
    id: root

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    visible: true
    color: Theme.backdrop
    title: "FloorMech"

    World {
        id: physics
        x: root.width / 2
        y: Theme.fieldTop
        pixelsPerMeter: 100
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing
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
                x: Theme.fieldLeft
                y: Theme.fieldBottom
                width: Theme.fieldWidth
                height: Theme.fieldHeight
                color: Theme.tone(10)
            }

            Wall { positionA: Qt.vector2d(Theme.fieldLeft, Theme.fieldBottom); positionB: Qt.vector2d(Theme.fieldLeft, Theme.fieldTop) }
            Wall { positionA: Qt.vector2d(Theme.fieldRight, Theme.fieldBottom); positionB: Qt.vector2d(Theme.fieldRight, Theme.fieldTop) }
            Wall { positionA: Qt.vector2d(Theme.fieldLeft, Theme.fieldTop); positionB: Qt.vector2d(Theme.fieldRight, Theme.fieldTop) }
            Wall { positionA: Qt.vector2d(Theme.fieldLeft, Theme.fieldBottom); positionB: Qt.vector2d(Theme.fieldRight, Theme.fieldBottom) }

            CatSpot {
                id: cat
                position: Qt.vector2d(-150, 260)
                present: true
                yarnCooldownMs: 120000
                onYarnRequested: (pos) => console.log("yarn requested", pos.x, pos.y)
            }

            SequenceTargets {
                id: seq
                positions: [Qt.vector2d(-60, 260), Qt.vector2d(20, 260), Qt.vector2d(100, 260)]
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
            Ball { position: Qt.vector2d(150, 250) }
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

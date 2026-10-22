import QtQuick
import QtQuick.Window
import Box2D 1.0
import "../kit"
import "../game"
import ".."
import "../kit/kit.js" as Kit

Window {
    id: root

    readonly property var options: String(harnessArgs).split(",")
    readonly property bool flash: options.indexOf("flash") >= 0

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    visible: true
    color: Theme.backdrop
    title: "Kit"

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

            Beam {
                id: beam
                origin: Qt.vector2d(0, Kit.liftY(420, Theme.fieldTop))
                angle: -Math.PI / 2 - 0.35
                rotating: false
            }

            StandupTarget {
                id: standup
                position: Qt.vector2d(-130, 260)
                angle: 0.05
                symbol: "bell"
                hitsNeeded: 3
                questId: "kit.standup"
                insertState: "ready"
            }

            TargetBank {
                id: bank
                position: Qt.vector2d(70, 250)
                letters: "NAFTA"
                questPrefix: "kit.bank"
            }

            LoopLane {
                id: loop
                entry: Qt.vector2d(-180, 20)
                exit: Qt.vector2d(-180, 170)
                symbol: "rope"
                symbolPosition: Qt.vector2d(-120, 95)
                insertState: "lit"
                questId: "kit.loop"
            }

            ChaseLights {
                id: chase
                start: Qt.vector2d(-40, 150)
                end: Qt.vector2d(160, 150)
                count: 5
                running: false
                index: 2
            }

            Gear {
                id: gear
                position: Qt.vector2d(110, 20)
            }

            Magnet {
                id: magnet
                position: Qt.vector2d(-40, 20)
                range: 70
                holdMs: 1000
                releaseAngle: Math.PI / 2
                onCaptured: console.log("magnet captured")
                onReleased: console.log("magnet released")
            }

            Mover {
                id: ship
                from: Qt.vector2d(-120, -110)
                to: Qt.vector2d(120, -110)
                symbol: "ship"
                questId: "kit.ship"
                bodyWidth: 64
                bodyHeight: 22
            }

            WindGust {
                id: wind
                indicator: Qt.vector2d(0, -190)
                minMs: 100000
                maxMs: 100000
                side: 1
                onGust: (direction) => console.log("gust", direction, targets().length)
                onCalmed: console.log("calm")
            }

            LightningFlash {
                id: lightning
                minMs: 100000
                maxMs: 100000
                onThundered: console.log("thunder")
            }

            Repeater {
                id: inserts
                model: ["lamp", "kettle", "yarn", "key", "mug"]

                Insert {
                    required property string modelData
                    required property int index
                    symbol: modelData
                    size: 48
                    cx: -160 + index * 80
                    cy: -330
                    insertState: "off"
                }
            }

            LightWave {
                id: wave
                origin: Qt.vector2d(-200, -330)
                onFinished: console.log("wave finished")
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

    function exercise() {
        fakeFloor.elements["kit.standup"].simulateHit()
        fakeFloor.elements["kit.bank.1"].simulateHit()
        fakeFloor.elements["kit.bank.2"].simulateHit()
        fakeFloor.elements["kit.loop"].simulateHit()
        fakeFloor.elements["kit.ship"].simulateHit()
        wind.trigger()
        const list = []
        for (let i = 0; i < inserts.count; ++i)
            list.push(inserts.itemAt(i))
        wave.targets = list
        wave.play()
        if (root.flash)
            lightning.strike()
        console.log("elements", Object.keys(fakeFloor.elements).sort().join(" "))
        console.log("beam covers", beam.covers(Qt.vector2d(-60, 0)), beam.covers(Qt.vector2d(150, 0)))
        console.log("bank", bank.downCount, bank.allDown, "loop", loop.passes, "chase center", chase.centerLit)
    }
}

import QtQuick
import QtQuick.Window
import Box2D 1.0
import ".."
import "../kit"
import "../game"

Window {
    width: 420
    height: 840
    visible: true
    color: Theme.night
    title: "Kit extra"

    World {
        x: 210
        y: 700
        pixelsPerMeter: 100
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing
        running: true
        transform: Scale { yScale: -1 }

        Wall { positionA: Qt.vector2d(-200, 0); positionB: Qt.vector2d(200, 0) }
        Wall { positionA: Qt.vector2d(-200, 0); positionB: Qt.vector2d(-200, 600) }
        Wall { positionA: Qt.vector2d(200, 0); positionB: Qt.vector2d(200, 600) }

        CaptiveBall {
            id: captive
            position: Qt.vector2d(-160, 300)
            angle: -0.25
            channelLength: 170
            symbol: "bell"
            insertState: "ready"
            onRang: console.log("CaptiveBall rang")
        }

        Timer {
            interval: 600
            running: true
            onTriggered: captive.release()
        }

        Kickback {
            position: Qt.vector2d(60, 40)
            symbol: "spark_cable"
            rechargeMs: 4000
        }

        Ball {
            position: Qt.vector2d(60, 200)
        }

        Ramp {
            id: ramp
            path: [[160, 140], [160, 380], [120, 500], [20, 540], [-60, 500]]
            minSpeed: 720
            symbol: "lamp"
            insertState: "ready"
            onMade: {
                insertState = "lit"
                console.log("Ramp made at " + entrySpeed.toFixed(0) + " px/s")
            }
            onRejected: console.log("Ramp rejected at " + entrySpeed.toFixed(0) + " px/s")
        }

        Ball {
            id: rampBall
            position: Qt.vector2d(160, 60)
        }

        Timer {
            property bool fast: false

            interval: 2200
            running: true
            repeat: true
            onTriggered: {
                fast = !fast
                rampBall.position = Qt.vector2d(ramp.entry.x, ramp.entry.y - 70)
                rampBall.velocity = Qt.vector2d(0, fast ? 1000 : 700)
                rampBall.angularVelocity = 0
            }
        }
    }
}

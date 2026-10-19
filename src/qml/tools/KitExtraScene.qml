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
        stepsPerTick: 4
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
    }
}

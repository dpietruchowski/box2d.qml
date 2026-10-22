import QtQuick
import QtQuick.Window
import Box2D 1.0
import ".."
import "../game"
import "../kit"

Window {
    width: 420
    height: 840
    visible: true
    color: Theme.night
    title: qsTr("Rewards")

    Component.onCompleted: shot.arm()

    ChimeLadder {
        id: ladder
        onCompleted: console.log("ChimeLadder completed")
    }

    Timer {
        property int count: 0
        interval: 300
        repeat: true
        running: true
        onTriggered: {
            count += 1
            ladder.hit("target")
            console.log("ChimeLadder step", ladder.step)
            if (count >= 9)
                running = false
        }
    }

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
        Wall { positionA: Qt.vector2d(-200, 0); positionB: Qt.vector2d(-200, 800) }
        Wall { positionA: Qt.vector2d(200, 0); positionB: Qt.vector2d(200, 800) }

        SkillShot {
            id: shot
            position: Qt.vector2d(0, 480)
            onMade: console.log("SkillShot made")
            onMissed: console.log("SkillShot missed")
        }

        Ball { position: Qt.vector2d(-40, 620) }
        Ball { position: Qt.vector2d(0, 640) }
        Ball { position: Qt.vector2d(40, 660) }
    }
}

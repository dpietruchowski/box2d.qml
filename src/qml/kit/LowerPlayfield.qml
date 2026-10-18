import QtQuick
import Box2D 1.0
import "../game"
import ".."
import "kit.js" as Kit

Item {
    id: lower

    property Item frame: null

    function chargeKickbacks() {
        leftKickback.recharge()
        rightKickback.recharge()
    }

    readonly property real slingLift: 12
    readonly property var slingShape: [[-18, -40], [8, -40], [-18, 40]]

    FrameChain { points: [[-178, -484], [-50, -510]] }
    FrameChain { points: [[178, -484], [50, -510]] }
    FrameChain { points: [[-85.6, -400.6], [-144, -372.5], [-144, -225]]; category: 2 }
    FrameChain { points: [[85.6, -400.6], [144, -372.5], [144, -225]]; category: 2 }

    RubberPost { position: Qt.vector2d(-144, -225) }
    RubberPost { position: Qt.vector2d(144, -225) }

    Slingshot {
        side: 1
        position: Qt.vector2d(-90, -322.2 + lower.slingLift)
        shape: lower.slingShape
        onFired: (score) => lower.frame.slingFired(score, position)
    }

    Slingshot {
        side: -1
        position: Qt.vector2d(90, -322.2 + lower.slingLift)
        shape: lower.slingShape
        onFired: (score) => lower.frame.slingFired(score, position)
    }

    readonly property real kickbackPower: 1000
    readonly property real kickbackDrift: 0.025

    Kickback {
        id: leftKickback
        position: Qt.vector2d(-163, -318)
        angle: -lower.kickbackDrift
        power: lower.kickbackPower
        centreBall: true
        charged: false
    }

    Kickback {
        id: rightKickback
        position: Qt.vector2d(163, -318)
        angle: lower.kickbackDrift
        power: lower.kickbackPower
        centreBall: true
        charged: false
    }

    Body {
        type: Body.Static
        position: Qt.vector2d(0, -516)
        fixtures: [
            Fixture {
                sensor: true
                shape: BoxShape {
                    width: 100
                    height: 16
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => {
            if (Kit.isBall(other.body))
                lower.frame.drained(other.body)
        }
    }

    Loader {
        active: lower.frame.savePost
        sourceComponent: SavePost {
            ending: lower.frame.saveEnding
        }
    }

    Flipper {
        side: lower.frame.flippers[0].side
        pivotPosition: lower.frame.flippers[0].pivot
        flipperLength: lower.frame.flippers[0].length
        lowerAngle: lower.frame.flippers[0].lower
        upperAngle: lower.frame.flippers[0].upper
        motorSpeed: lower.frame.leftActive ? 30 : -15
    }

    Flipper {
        side: lower.frame.flippers[1].side
        pivotPosition: lower.frame.flippers[1].pivot
        flipperLength: lower.frame.flippers[1].length
        lowerAngle: lower.frame.flippers[1].lower
        upperAngle: lower.frame.flippers[1].upper
        motorSpeed: lower.frame.rightActive ? -30 : 15
    }
}

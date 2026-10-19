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

    readonly property bool leftCharged: leftKickback.charged
    readonly property bool rightCharged: rightKickback.charged
    readonly property real outlaneWall: 210
    readonly property vector2d slingPosition: Qt.vector2d(-122, -296)
    readonly property var slingShape: [[-18, -18.4], [8, -40], [-18, 40]]
    readonly property var inlaneGuide: [[-84.9, -398.0], [-161.6, -334.3], [-166.5, -329.4], [-170.6, -323.6], [-173.6, -317.3], [-175.4, -310.5], [-176.0, -303.5], [-176.0, -225.0]]
    readonly property vector2d inlanePost: Qt.vector2d(-176, -225)
    readonly property var flipperBodies: [leftFlipper, rightFlipper]

    FrameChain { points: [[-lower.outlaneWall, -484], [-50, -510]]; startJoined: true }
    FrameChain { points: [[lower.outlaneWall, -484], [50, -510]]; startJoined: true }
    FrameChain { points: lower.inlaneGuide; category: 2 }
    FrameChain { points: lower.inlaneGuide; mirror: -1; category: 2 }

    RubberPost { position: lower.inlanePost }
    RubberPost { position: Qt.vector2d(-lower.inlanePost.x, lower.inlanePost.y) }

    Slingshot {
        side: 1
        position: lower.slingPosition
        shape: lower.slingShape
        onFired: (score) => lower.frame.slingFired(score, position)
    }

    Slingshot {
        side: -1
        position: Qt.vector2d(-lower.slingPosition.x, lower.slingPosition.y)
        shape: lower.slingShape
        onFired: (score) => lower.frame.slingFired(score, position)
    }

    readonly property real kickbackPower: 1000
    readonly property real kickbackDrift: 0

    Kickback {
        id: leftKickback
        position: Qt.vector2d(-195.5, -318)
        angle: -lower.kickbackDrift
        power: lower.kickbackPower
        centreBall: true
        charged: false
    }

    Kickback {
        id: rightKickback
        position: Qt.vector2d(195.5, -318)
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
        id: leftFlipper
        side: lower.frame.flippers[0].side
        pivotPosition: lower.frame.flippers[0].pivot
        flipperLength: lower.frame.flippers[0].length
        lowerAngle: lower.frame.flippers[0].lower
        upperAngle: lower.frame.flippers[0].upper
        motorSpeed: lower.frame.leftActive ? 30 : -15
    }

    Flipper {
        id: rightFlipper
        side: lower.frame.flippers[1].side
        pivotPosition: lower.frame.flippers[1].pivot
        flipperLength: lower.frame.flippers[1].length
        lowerAngle: lower.frame.flippers[1].lower
        upperAngle: lower.frame.flippers[1].upper
        motorSpeed: lower.frame.rightActive ? -30 : 15
    }
}

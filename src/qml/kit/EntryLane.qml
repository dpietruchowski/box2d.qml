import QtQuick
import Box2D 1.0
import "../game"
import ".."
import "kit.js" as Kit

Item {
    id: lane

    property Item frame: null
    property bool plungerLane: false
    readonly property real m: frame.mirror
    readonly property var plunger: plungerLoader.item

    readonly property var outerWall: [[204.9, 459.0], [210.5, 447.5], [214.7, 435.4], [217.2, 422.8], [218, 410], [218, -512], [178, -512], [178, -484]]
    readonly property var innerWall: [[178, -484], [178, -185], [146, -160], [178, 0], [178, 310]]

    FrameChain { mirror: lane.m; points: lane.outerWall }
    FrameChain { mirror: lane.m; points: lane.innerWall }

    FrameGate {
        mirror: lane.m
        hinge: Qt.vector2d(178, 330)
        hingeSide: 1
        hingeAngle: Math.atan2(62, 40)
        length: 73.8
    }

    Loader {
        id: plungerLoader
        active: lane.plungerLane
        sourceComponent: Plunger {
            restPosition: Qt.vector2d(200 * lane.m, -458)
            travel: 40
            launchSpeed: 18
            minLaunchSpeed: 9
        }
    }

    Loader {
        active: !lane.plungerLane
        sourceComponent: Body {
            type: Body.Static
            position: Qt.vector2d(198 * lane.m, -470)
            fixtures: [
                Fixture {
                    sensor: true
                    shape: BoxShape {
                        width: 36
                        height: 20
                        fillColor: Theme.clear
                        strokeColor: Theme.clear
                    }
                }
            ]
            onBeginContact: (own, other) => {
                if (Kit.isBall(other.body))
                    other.body.velocity = Qt.vector2d(0, lane.frame.entryKick)
            }
        }
    }
}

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

    readonly property var outerWall: frame.liftPoints([[236.9, 459.0], [242.5, 447.5], [246.7, 435.4], [249.2, 422.8], [250, 410], [250, -512]])
    readonly property var bottomCap: frame.liftPoints([[250, -512], [210, -512], [210, -484]])
    readonly property var innerWall: frame.liftPoints([[210, -484], [210, 310]])
    readonly property var shoulder: frame.liftPoints([[210, -185], [178, -160], [210, 0]])
    readonly property vector2d gateHinge: frame.lift(210, 330)
    readonly property vector2d gateTip: frame.lift(250, 392)

    FrameChain { mirror: lane.m; points: lane.outerWall; startJoined: true; endJoined: true }
    FrameChain {
        mirror: lane.m
        points: lane.bottomCap
        startJoined: true
        endJoined: true
        fillColor: lane.frame.hasBelow ? Theme.clear : Theme.iron
        strokeColor: lane.frame.hasBelow ? Theme.clear : Theme.brass
    }
    FrameChain { mirror: lane.m; points: lane.innerWall; startJoined: true }
    FrameChain { mirror: lane.m; points: lane.shoulder; z: -1 }

    FrameGate {
        mirror: lane.m
        hinge: lane.gateHinge
        hingeSide: 1
        hingeAngle: Math.atan2(lane.gateTip.y - lane.gateHinge.y, lane.gateTip.x - lane.gateHinge.x)
        length: lane.gateTip.minus(lane.gateHinge).length()
    }

    Loader {
        id: plungerLoader
        active: lane.plungerLane
        sourceComponent: Plunger {
            restPosition: Qt.vector2d(230 * lane.m, -458)
            travel: 40
            launchSpeed: 18
            minLaunchSpeed: 9
        }
    }

    Loader {
        active: !lane.plungerLane
        sourceComponent: Body {
            type: Body.Static
            position: Qt.vector2d(230 * lane.m, -470)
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

    Loader {
        active: !lane.plungerLane && lane.frame.entrySide !== 0
        sourceComponent: ArrivalWire {
            frame: lane.frame
        }
    }
}

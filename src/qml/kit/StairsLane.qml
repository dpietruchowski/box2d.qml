import QtQuick
import Box2D 1.0
import "../game"
import ".."
import "kit.js" as Kit

Item {
    id: lane

    property Item frame: null
    readonly property real m: frame.mirror
    readonly property bool passage: frame.stairsPassage
    readonly property vector2d mouth: frame.lift(-225 * m, -30)
    readonly property vector2d iconSpot: frame.lift(-225 * m, 395)
    readonly property vector2d flightSpot: frame.lift(-225 * m, 418)
    readonly property alias art: stairsArt

    readonly property var outerWall: frame.liftPoints([[-210, -484], [-250, -484], [-250, 410]])
    readonly property var arcWall: frame.liftPoints([[-250, 410], [-249.2, 422.8], [-246.7, 435.4], [-242.5, 447.5], [-236.9, 459.0], [-229.7, 469.7], [-221.3, 479.3], [-211.7, 487.7], [-201.0, 494.9]])
    readonly property var openWall: frame.liftPoints([[-250, 410], [-250, 512]])
    readonly property var innerWall: frame.liftPoints([[-155.4, -38], [-200, 10], [-200, 410], [-199.6, 416.3], [-198.4, 422.4], [-196.3, 428.4], [-193.6, 434.0], [-190.1, 439.2], [-185.9, 443.9], [-181.2, 448.1], [-176.0, 451.6], [-170.4, 454.3], [-164.4, 456.4], [-158.3, 457.6], [-152.0, 458.0], [-60.0, 466.0]])
    readonly property var shoulder: frame.liftPoints([[-250, -60], [-202, -135], [-188, -180], [-210, -198], [-210, -484]])
    readonly property var seal: frame.liftPoints([[-155.4, -38], [-250, 0]])
    readonly property real sealTop: frame.lift(0, 0).y
    readonly property real chaseTop: frame.fieldTop - 130
    readonly property real climbY: 363

    StairsShaft {
        frame: lane.frame
        open: lane.passage
    }

    Rectangle {
        visible: !lane.frame.hasAbove
        x: lane.m > 0 ? -250 : 200
        y: lane.sealTop
        width: 50
        height: lane.frame.lift(0, 410).y - lane.sealTop
        color: Theme.backdrop
        opacity: 0.45
    }

    FrameChain { mirror: lane.m; points: lane.seal; solid: !lane.frame.hasAbove; startJoined: true; endJoined: true }
    FrameChain { mirror: lane.m; points: lane.outerWall; friction: Physics.laneGuideFriction; startJoined: true; endJoined: true }
    FrameChain { mirror: lane.m; points: lane.innerWall; friction: Physics.laneGuideFriction }
    FrameChain { mirror: lane.m; points: lane.shoulder; fillColor: Theme.clear; strokeColor: Theme.clear }
    FrameChain { mirror: lane.m; points: lane.arcWall; solid: !lane.passage; startJoined: true; endJoined: true }
    FrameChain { mirror: lane.m; points: lane.openWall; solid: lane.passage; startJoined: true }

    FrameGate {
        mirror: lane.m
        hinge: lane.frame.lift(-60, 508)
        hingeSide: 1
        hingeAngle: -Math.PI / 2
        length: 42
    }

    Loader {
        active: lane.passage
        sourceComponent: Body {
            type: Body.Static
            position: lane.frame.lift(-225 * lane.m, lane.climbY)
            fixtures: [
                Fixture {
                    sensor: true
                    shape: BoxShape {
                        width: 50
                        height: 10
                        fillColor: Theme.clear
                        strokeColor: Theme.clear
                    }
                }
            ]
            onBeginContact: (own, other) => {
                const b = other.body
                if (Kit.isBall(b) && b.velocity.y > 0)
                    lane.frame.climbed(b)
            }
        }
    }

    Item {
        id: chase

        readonly property bool calling: lane.passage && lane.frame.stairsAnnounce
        readonly property int count: 6
        property real phase: 0

        z: Theme.zArt
        visible: calling

        Repeater {
            model: chase.count

            LightPool {
                required property int index
                readonly property real gap: ((chase.phase * chase.count - index) % chase.count + chase.count) % chase.count

                radius: 30
                x: lane.mouth.x - radius
                y: lane.mouth.y + 20 + index * (lane.chaseTop - lane.mouth.y - 20) / (chase.count - 1) - radius
                color: Theme.stairs
                strength: 0.55
                opacity: Math.max(0.2, 1 - gap / 2)
            }
        }

        NumberAnimation on phase {
            running: chase.calling
            loops: Animation.Infinite
            from: 0
            to: 1
            duration: 900
        }
    }

    PropArt {
        id: stairsArt
        visible: opacity > 0
        opacity: lane.frame.hasAbove && lane.passage ? 1 : 0
        z: Theme.zArt - 1
        position: lane.flightSpot
        artWidth: 40
        artHeight: 176
        image: "stairs_flight"
        shadow: false
        lightColor: Theme.stairs

        Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.OutQuad } }
    }

    LightPool {
        radius: 46
        x: lane.iconSpot.x - radius
        y: lane.iconSpot.y - radius
        color: Theme.stairs
        strength: 0.5
        visible: chase.calling
        opacity: chase.phase < 0.5 ? 0.4 + chase.phase : 1.4 - chase.phase
    }

    ShotArrow {
        visible: lane.passage
        flipperSide: -lane.m
        to: lane.frame.lift(lane.mouth.x, -45)
        along: 0.83
        tint: Theme.stairs
        wanted: lane.passage
    }
}

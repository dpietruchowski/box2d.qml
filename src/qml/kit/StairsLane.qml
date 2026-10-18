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
    readonly property vector2d mouth: Qt.vector2d(-193 * m, -30)
    readonly property vector2d iconSpot: Qt.vector2d(-193 * m, 40)

    readonly property var outerWall: [[-218, -60], [-218, 410], [-217.2, 422.8], [-214.7, 435.4], [-210.5, 447.5], [-204.9, 459.0]]
    readonly property var arcWall: [[-204.9, 459.0], [-197.7, 469.7], [-189.3, 479.3], [-179.7, 487.7], [-169.0, 494.9]]
    readonly property var innerWall: [[-160, -30], [-168, 10], [-168, 410], [-167.6, 416.3], [-166.4, 422.4], [-164.3, 428.4], [-161.6, 434.0], [-158.1, 439.2], [-153.9, 443.9], [-149.2, 448.1], [-144.0, 451.6], [-138.4, 454.3], [-132.4, 456.4], [-126.3, 457.6], [-120.0, 458.0], [-60.0, 458.0]]
    readonly property var shoulder: [[-218, -60], [-170, -135], [-178, -150], [-178, -484]]

    FrameChain { mirror: lane.m; points: lane.outerWall }
    FrameChain { mirror: lane.m; points: lane.innerWall }
    FrameChain { mirror: lane.m; points: lane.shoulder }
    FrameChain { mirror: lane.m; points: lane.arcWall; solid: !lane.passage }

    FrameGate {
        mirror: lane.m
        hinge: Qt.vector2d(-60, 508)
        hingeSide: 1
        hingeAngle: -Math.PI / 2
        length: 50
    }

    Loader {
        active: lane.passage
        sourceComponent: Body {
            type: Body.Static
            position: Qt.vector2d(-190.5 * lane.m, 429.2)
            angle: lane.m > 0 ? Math.PI - 0.2618 : 0.2618
            fixtures: [
                Fixture {
                    sensor: true
                    shape: BoxShape {
                        width: 56
                        height: 10
                        fillColor: Theme.clear
                        strokeColor: Theme.clear
                    }
                }
            ]
            onBeginContact: (own, other) => {
                const b = other.body
                if (Kit.isBall(b) && b.velocity.y * 0.966 + b.velocity.x * lane.m * 0.259 > 0)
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
                y: -10 + index * 78 - radius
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

    Insert {
        symbol: "stairs"
        size: 40
        cx: lane.iconSpot.x
        cy: lane.iconSpot.y
        insertState: lane.passage ? (lane.frame.stairsAnnounce ? "ready" : "lit") : "off"
        paintColor: Theme.stairs
        lightColor: Theme.stairs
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
        flipperSide: -lane.m
        to: Qt.vector2d(lane.mouth.x, -45)
        along: 0.83
        tint: Theme.stairs
        wanted: lane.passage
    }
}

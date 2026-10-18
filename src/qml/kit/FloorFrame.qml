import QtQuick
import Box2D 1.0
import "../game"
import ".."
import "kit.js" as Kit

Item {
    id: frame

    property int floorIndex: 1
    property int entrySide: 0
    property bool plungerLane: false
    property int stairsSide: 0
    property bool stairsOpen: false
    property bool stairsAnnounce: false
    property bool leftActive: false
    property bool rightActive: false
    property int arrowStep: 0
    readonly property var plunger: plungerLoader.item ? plungerLoader.item.plunger : null

    readonly property var theme: Theme.floors[Math.max(1, Math.min(10, floorIndex))]
    readonly property color tone: theme.floorTone
    readonly property color accent: theme.accent
    readonly property bool hasAbove: floorIndex < 10
    readonly property bool hasBelow: floorIndex > 1
    readonly property bool stairsPassage: stairsSide !== 0 && stairsOpen && hasAbove
    readonly property bool leftEntry: entrySide === -1
    readonly property bool rightEntry: entrySide === 1
    readonly property vector2d launchPoint: Qt.vector2d(200, -438)
    readonly property vector2d entryPoint: entrySide === 0 ? launchPoint : Qt.vector2d(entrySide * 200, -70)
    readonly property vector2d stairsExit: leftEntry ? Qt.vector2d(176, 500) : Qt.vector2d(stairsSide * 198, 500)
    readonly property int stairsLaneSide: leftEntry || stairsSide > 0 ? 1 : -1
    readonly property real stairsGateAngle: stairsLaneSide > 0 ? 0.2618 : Math.PI - 0.2618

    readonly property rect field: Qt.rect(-218, -510, 436, 1020)
    readonly property real wallThickness: 4
    readonly property real entryKick: 1500
    readonly property real ballRadius: 12
    readonly property var flippers: [
        { name: "left", side: 1, pivot: Qt.vector2d(-95, -405), length: 78, lower: -0.5, upper: 0.5 },
        { name: "right", side: -1, pivot: Qt.vector2d(95, -405), length: 78, lower: -0.5, upper: 0.5 }
    ]

    readonly property var shellLeftLow: [[-218, -200], [-218, -97]]
    readonly property var shellLeftGap: [[-218, -97], [-218, -40]]
    readonly property var shellLeft: [[-218, -40], [-218, 410], [-217.2, 422.8], [-214.7, 435.4], [-210.5, 447.5], [-204.9, 459.0]]
    readonly property var stairsArcLeft: [[-204.9, 459.0], [-197.7, 469.7], [-189.3, 479.3], [-179.7, 487.7], [-169.0, 494.9]]
    readonly property var shellTopLeft: [[-169.0, 494.9], [-157.5, 500.5], [-145.4, 504.7], [-132.8, 507.2], [-120.0, 508.0], [-24, 508]]
    readonly property var shellTopRight: [[12, 508], [120, 508], [132.8, 507.2], [145.4, 504.7], [157.5, 500.5], [169.0, 494.9]]
    readonly property var stairsArcRight: [[169.0, 494.9], [179.7, 487.7], [189.3, 479.3], [197.7, 469.7], [204.9, 459.0]]
    readonly property var shellRight: [[204.9, 459.0], [210.5, 447.5], [214.7, 435.4], [217.2, 422.8], [218, 410], [218, -40]]
    readonly property var shellRightGap: [[218, -40], [218, -97]]
    readonly property var shellRightLow: [[218, -97], [218, -440]]
    readonly property var plungerFloor: [[218, -440], [218, -512], [178, -512], [178, -484]]
    readonly property var laneInner: [[-168, -30], [-168, 410], [-167.6, 416.3], [-166.4, 422.4], [-164.3, 428.4], [-161.6, 434.0], [-158.1, 439.2], [-153.9, 443.9], [-149.2, 448.1], [-144.0, 451.6], [-138.4, 454.3], [-132.4, 456.4], [-126.3, 457.6], [-120.0, 458.0], [-60.0, 458.0]]
    readonly property var shoulderLeft: [[-218, -200], [-178, -240], [-178, -484], [-50, -510]]
    readonly property var shoulderRightHigh: [[178, 310], [178, -40]]
    readonly property var shoulderRightGap: [[178, -40], [178, -97]]
    readonly property var shoulderRightLow: [[178, -97], [178, -484], [50, -510]]
    readonly property var guideLeft: [[-92.6, -400.6], [-144, -372.5], [-144, -225]]
    readonly property var guideRight: [[92.6, -400.6], [144, -372.5], [144, -225]]
    readonly property var topRightEven: [[12, 508], [80, 508], [94.9, 506.9], [109.5, 503.5], [123.3, 497.9], [136.2, 490.3]]
    readonly property var stairsArcEven: [[136.2, 490.3], [146.2, 482.3], [155.1, 473.0], [162.7, 462.7], [168.8, 451.4]]
    readonly property var stairsLaneOuterEven: [[168.8, 451.4], [172.8, 441.5], [175.7, 431.2], [177.4, 420.7], [178, 410], [178, 398]]
    readonly property var laneInnerEven: [[128, -30], [128, 410], [127.1, 419.4], [124.3, 428.4], [119.9, 436.7], [113.9, 443.9], [106.7, 449.9], [98.4, 454.3], [89.4, 457.1], [80, 458], [60, 458]]
    readonly property var plungerWallEven: [[218, -440], [218, 330], [178, 398]]
    readonly property var rightLowerEven: [[178, 350], [178, -484], [50, -510]]
    readonly property var returnFloorLeft: [[-218, -128], [-150, -180]]
    readonly property var returnInnerLeft: [[-172, -20], [-172, -90], [-118, -131]]
    readonly property var inlaneWallLeft: [[-108, -282], [-108, -224]]
    readonly property var returnFloorRight: [[178, -120], [150, -176]]
    readonly property var returnInnerRight: [[134, 345], [134, -60], [107, -114]]
    readonly property var inlaneWallRight: [[108, -282], [108, -224]]

    signal slingFired(int score, vector2d pos)
    signal drained(var ball)
    signal climbed(var ball)

    function p(x, y) {
        return Qt.vector2d(x, y)
    }

    function chargeKickback() {
        leftKickback.recharge()
    }

    component Chain: Item {
        id: chain

        property var points: []
        property bool solid: true
        property int category: 1

        Repeater {
            model: chain.solid ? chain.points.length - 1 : 0

            Wall {
                required property int index
                category: chain.category
                positionA: frame.p(chain.points[index][0], chain.points[index][1])
                positionB: frame.p(chain.points[index + 1][0], chain.points[index + 1][1])
                thickness: frame.wallThickness
            }
        }
    }

    component Post: Body {
        required property vector2d at

        type: Body.Static
        position: at
        fixtures: [
            Fixture {
                restitution: 0.6
                shape: CircleShape {
                    radius: 5
                    fillColor: Theme.iron
                    strokeColor: Theme.paint
                    strokeWidth: 1
                }
            }
        ]
    }

    Rectangle {
        x: frame.field.x
        y: frame.field.y
        width: frame.field.width
        height: frame.field.height
        color: frame.tone
    }

    Repeater {
        model: 18
        Rectangle {
            required property int index
            x: frame.field.x
            y: frame.field.y + (index + 1) * 55
            width: frame.field.width
            height: 2
            color: Theme.night
            opacity: 0.22
        }
    }

    Chain { points: frame.shellLeftLow }
    Chain { points: frame.shellLeftGap; solid: !frame.leftEntry }
    Chain { points: frame.shellLeft }
    Chain { points: frame.shellTopLeft }
    Chain { points: frame.shellTopRight; solid: !frame.leftEntry }
    Chain { points: frame.shellRight; solid: !frame.leftEntry }
    Chain { points: frame.shellRightGap; solid: !frame.rightEntry && !frame.leftEntry }
    Chain { points: frame.shellRightLow; solid: !frame.leftEntry }
    Chain { points: frame.shoulderLeft }
    Chain { points: frame.shoulderRightHigh; solid: !frame.leftEntry }
    Chain { points: frame.shoulderRightGap; solid: !frame.rightEntry && !frame.leftEntry }
    Chain { points: frame.shoulderRightLow; solid: !frame.leftEntry }
    Chain { points: frame.laneInner; solid: !frame.leftEntry }
    Chain { points: frame.topRightEven; solid: frame.leftEntry }
    Chain { points: frame.stairsLaneOuterEven; solid: frame.leftEntry }
    Chain { points: frame.laneInnerEven; solid: frame.leftEntry }
    Chain { points: frame.plungerWallEven; solid: frame.leftEntry }
    Chain { points: frame.rightLowerEven; solid: frame.leftEntry }
    Chain { points: frame.plungerFloor; solid: frame.plungerLane || frame.rightEntry }
    Chain { points: frame.guideLeft; category: 2 }
    Chain { points: frame.guideRight; category: 2 }
    Chain { points: frame.returnFloorLeft; solid: frame.leftEntry }
    Chain { points: frame.returnInnerLeft; solid: frame.leftEntry }
    Chain { points: frame.inlaneWallLeft; solid: frame.leftEntry }
    Chain { points: frame.returnFloorRight; solid: frame.rightEntry }
    Chain { points: frame.returnInnerRight; solid: frame.rightEntry }
    Chain { points: frame.inlaneWallRight; solid: frame.rightEntry }

    Chain {
        points: frame.stairsArcLeft
        solid: !frame.stairsPassage || frame.stairsSide !== -1
    }

    Chain {
        points: frame.stairsArcRight
        solid: !frame.leftEntry && (!frame.stairsPassage || frame.stairsSide !== 1)
    }

    Chain {
        points: frame.stairsArcEven
        solid: frame.leftEntry && !frame.stairsPassage
    }

    Loader {
        active: frame.stairsPassage
        sourceComponent: Body {
            type: Body.Static
            position: frame.leftEntry ? frame.p(150.5, 428.9) : frame.p(frame.stairsSide * 190.5, 429.2)
            angle: frame.stairsGateAngle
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
                if (!Kit.isBall(b))
                    return
                if (b.velocity.y * 0.966 - b.velocity.x * frame.stairsLaneSide * 0.259 > 0)
                    frame.climbed(b)
            }
        }
    }

    Loader {
        active: frame.hasAbove
        sourceComponent: Gate {
            hingePosition: frame.p(-24, 508)
            side: -1
            length: 36
            restAngle: Math.PI
            closeTorque: 0.2
        }
    }

    Loader {
        active: !frame.hasAbove
        sourceComponent: Wall {
            positionA: frame.p(-24, 508)
            positionB: frame.p(12, 508)
            thickness: frame.wallThickness
        }
    }

    Loader {
        active: !frame.leftEntry
        sourceComponent: Gate {
            hingePosition: frame.p(-60, 508)
            side: 1
            length: 50
            restAngle: -Math.PI / 2
            closeTorque: 0.2
        }
    }

    Loader {
        active: frame.leftEntry
        sourceComponent: Gate {
            hingePosition: frame.p(60, 508)
            side: -1
            length: 50
            restAngle: Math.PI / 2
            closeTorque: 0.2
        }
    }

    Loader {
        active: frame.leftEntry
        sourceComponent: Gate {
            hingePosition: frame.p(178, 398)
            side: -1
            length: 48
            restAngle: Math.PI / 2
            closeTorque: 0.2
        }
    }

    Loader {
        active: frame.leftEntry
        sourceComponent: Gate {
            hingePosition: frame.p(-218, -40)
            side: 1
            length: 57
            restAngle: -Math.PI / 2
            closeTorque: 0.2
        }
    }

    Loader {
        active: frame.leftEntry
        sourceComponent: Gate {
            hingePosition: frame.p(-108, -224)
            side: -1
            length: 64
            restAngle: -Math.PI / 2
            closeTorque: 0.2
        }
    }

    Loader {
        active: frame.rightEntry
        sourceComponent: Gate {
            hingePosition: frame.p(218, -40)
            side: -1
            length: 57
            restAngle: Math.PI / 2
            closeTorque: 0.2
        }
    }

    Loader {
        active: frame.rightEntry
        sourceComponent: Gate {
            hingePosition: frame.p(178, -40)
            side: -1
            length: 57
            restAngle: Math.PI / 2
            closeTorque: 0.2
        }
    }

    Loader {
        active: frame.rightEntry
        sourceComponent: Gate {
            hingePosition: frame.p(108, -224)
            side: 1
            length: 64
            restAngle: Math.PI / 2
            closeTorque: 0.2
        }
    }

    Loader {
        active: frame.rightEntry
        sourceComponent: Gate {
            hingePosition: frame.p(178, 330)
            side: 1
            length: 73.8
            restAngle: Math.atan2(62, 40)
            closeTorque: 0.2
        }
    }

    Loader {
        active: frame.rightEntry
        sourceComponent: Body {
            type: Body.Static
            position: frame.p(198, -470)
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
                    other.body.velocity = Qt.vector2d(0, frame.entryKick)
            }
        }
    }

    Loader {
        id: plungerLoader
        active: frame.plungerLane
        sourceComponent: Item {
            property alias plunger: piston

            Gate {
                hingePosition: frame.p(178, 330)
                side: 1
                length: 73.8
                restAngle: Math.atan2(62, 40)
                closeTorque: 0.2
            }

            Plunger {
                id: piston
                restPosition: frame.p(200, -458)
                travel: 40
                launchSpeed: 18
                minLaunchSpeed: 9
            }
        }
    }

    Post { at: frame.p(-144, -225) }
    Post { at: frame.p(144, -225) }

    Slingshot {
        side: 1
        position: frame.p(-90, -322.2)
        baseWidth: 36
        legHeight: 80
        onFired: (score) => frame.slingFired(score, position)
    }

    Slingshot {
        side: -1
        position: frame.p(90, -322.2)
        baseWidth: 36
        legHeight: 80
        onFired: (score) => frame.slingFired(score, position)
    }

    Kickback {
        id: leftKickback
        position: frame.p(-176, -318)
        angle: -Math.PI / 3
    }

    Body {
        type: Body.Static
        position: frame.p(0, -516)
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
                frame.drained(other.body)
        }
    }

    Flipper {
        side: frame.flippers[0].side
        pivotPosition: frame.flippers[0].pivot
        flipperLength: frame.flippers[0].length
        lowerAngle: frame.flippers[0].lower
        upperAngle: frame.flippers[0].upper
        motorSpeed: frame.leftActive ? 30 : -15
    }

    Flipper {
        side: frame.flippers[1].side
        pivotPosition: frame.flippers[1].pivot
        flipperLength: frame.flippers[1].length
        lowerAngle: frame.flippers[1].lower
        upperAngle: frame.flippers[1].upper
        motorSpeed: frame.rightActive ? -30 : 15
    }
}

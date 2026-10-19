import QtQuick
import Box2D 1.0
import "../game"
import ".."
import "kit.js" as Kit

Item {
    id: wire

    property Item frame: null
    readonly property real m: frame.mirror
    readonly property int railCategory: 4
    readonly property int riderCategory: 8
    readonly property real railThickness: 3
    readonly property real railTop: frame.lift(0, 0).y
    readonly property var outerRail: [[-250.0, railTop], [-250.0, -188.3], [-248.2, -197.0], [-244.7, -205.4], [-239.9, -212.8], [-233.9, -219.1], [-227.1, -223.9], [-176.7, -261.7], [-175.4, -262.9], [-174.4, -264.2], [-173.6, -265.7], [-173.2, -267.3], [-173.0, -269.4], [-173.0, -282.0]]
    readonly property var innerRail: [[-210.0, frame.lift(0, -10).y], [-210.0, -187.7], [-210.8, -190.0], [-211.2, -192.3], [-211.0, -194.9], [-210.3, -197.5], [-208.9, -200.1], [-158.5, -237.9], [-153.2, -242.7], [-148.9, -248.4], [-145.7, -254.9], [-143.7, -261.8], [-143.0, -268.6], [-143.0, -282.0]]
    readonly property vector2d boardPoint: frame.lift(-228 * m, -70)
    readonly property vector2d guardPoint: frame.lift(-228 * m, -15)
    readonly property vector2d exitPoint: Qt.vector2d(-158 * m, -277)
    readonly property var block: [[-250, -484], [-210, -484], [-210, -239], [-250, -209]]
    readonly property var track: [[-254, railTop + 8], [-136, railTop + 8], [-136, -292], [-254, -292]]
    property var riders: []

    function board(ball) {
        if (riders.indexOf(ball) >= 0)
            return
        const fixture = ball.fixtures[0]
        fixture.categories = riderCategory
        fixture.collidesWith = railCategory
        riders = riders.concat([ball])
    }

    function leave(ball) {
        if (!ball || riders.indexOf(ball) < 0)
            return
        riders = riders.filter(entry => entry !== ball)
        const fixture = ball.fixtures[0]
        fixture.categories = 1
        fixture.collidesWith = -1
    }

    Component.onDestruction: {
        for (const ball of riders)
            leave(ball)
    }

    Repeater {
        model: [wire.outerRail, wire.innerRail]

        Repeater {
            id: rail

            required property var modelData

            model: modelData.length - 1

            Body {
                required property int index
                readonly property real ax: wire.m * rail.modelData[index][0]
                readonly property real ay: rail.modelData[index][1]
                readonly property real bx: wire.m * rail.modelData[index + 1][0]
                readonly property real by: rail.modelData[index + 1][1]
                readonly property real span: Math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay))

                type: Body.Static
                position: Qt.vector2d((ax + bx) / 2, (ay + by) / 2)
                angle: Math.atan2(by - ay, bx - ax)
                fixtures: [
                    Fixture {
                        friction: Physics.wallFriction
                        restitution: Physics.wallRestitution
                        categories: wire.railCategory
                        collidesWith: wire.riderCategory
                        shape: PolygonShape {
                            vertices: [
                                Qt.point(-span / 2 - 1, -wire.railThickness / 2),
                                Qt.point(span / 2 + 1, -wire.railThickness / 2),
                                Qt.point(span / 2 + 1, wire.railThickness / 2),
                                Qt.point(-span / 2 - 1, wire.railThickness / 2)
                            ]
                            fillColor: Theme.text
                            strokeColor: Theme.clear
                        }
                    }
                ]
            }
        }
    }

    Body {
        type: Body.Static
        position: Qt.vector2d(wire.m * -230, -350)
        fixtures: [
            Fixture {
                categories: 16
                collidesWith: 0
                shape: PolygonShape {
                    vertices: wire.block.map(point => Qt.point(wire.m * (point[0] + 230), point[1] + 350))
                    fillColor: Theme.wood
                    strokeColor: Theme.clear
                }
            }
        ]
    }

    Body {
        type: Body.Static
        position: wire.boardPoint
        fixtures: [
            Fixture {
                sensor: true
                categories: 1 | wire.railCategory
                shape: BoxShape {
                    width: 36
                    height: 16
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => {
            if (Kit.isBall(other.body) && other.body.velocity.y < 0)
                wire.board(other.body)
        }
    }

    Body {
        type: Body.Static
        position: wire.guardPoint
        fixtures: [
            Fixture {
                sensor: true
                categories: wire.railCategory
                collidesWith: wire.riderCategory
                shape: BoxShape {
                    width: 40
                    height: 8
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => wire.leave(other.body)
    }

    Body {
        type: Body.Static
        position: wire.exitPoint
        fixtures: [
            Fixture {
                sensor: true
                categories: wire.railCategory
                collidesWith: wire.riderCategory
                shape: BoxShape {
                    width: 26
                    height: 8
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => wire.leave(other.body)
    }

    Body {
        type: Body.Static
        position: Qt.vector2d(wire.m * -230, -200)
        fixtures: [
            Fixture {
                sensor: true
                categories: wire.railCategory
                collidesWith: wire.riderCategory
                shape: PolygonShape {
                    vertices: wire.track.map(point => Qt.point(wire.m * (point[0] + 230), point[1] + 200))
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onEndContact: (own, other) => wire.leave(other.body)
    }
}

import QtQuick
import Box2D 1.0
import "game"

Body {
    id: wall

    property vector2d positionA: Qt.vector2d(0, 0)
    property vector2d positionB: Qt.vector2d(100, 0)
    property real thickness: 8
    property int category: 1
    property color fillColor: Theme.iron
    property color strokeColor: Theme.brass
    property bool painted: true
    property real friction: Physics.wallFriction

    readonly property real dx: positionB.x - positionA.x
    readonly property real dy: positionB.y - positionA.y
    readonly property real segmentLength: Math.sqrt(dx * dx + dy * dy)

    type: Body.Static
    position: Qt.vector2d((positionA.x + positionB.x) / 2,
                           (positionA.y + positionB.y) / 2)
    angle: Math.atan2(dy, dx)

    fixtures: [
        Fixture {
            friction: wall.friction
            restitution: Physics.wallRestitution
            categories: wall.category
            shape: PolygonShape {
                vertices: [
                    Qt.point(-wall.segmentLength / 2, -wall.thickness / 2),
                    Qt.point( wall.segmentLength / 2, -wall.thickness / 2),
                    Qt.point( wall.segmentLength / 2,  wall.thickness / 2),
                    Qt.point(-wall.segmentLength / 2,  wall.thickness / 2)
                ]
                fillColor: wall.fillColor
                strokeColor: wall.strokeColor
                strokeWidth: 1
                renderingEnabled: wall.painted
            }
        }
    ]
}

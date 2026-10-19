import QtQuick
import Box2D 1.0
import "game"

Body {
    id: flipper

    property real side: 1
    property real flipperLength: 90
    property real flipperHeight: 14
    property real baseRadius: flipperHeight * 0.85
    property real tipRadius: baseRadius / 2
    property real tipDistance: flipperLength - tipRadius / 2
    property vector2d pivotPosition: Qt.vector2d(0, 0)
    property real motorSpeed: 15
    property real maxMotorTorque: 200
    property int ignoredCategories: 2

    property real lowerAngle: side > 0 ? -Math.PI / 3 : -Math.PI / 4
    property real upperAngle: side > 0 ?  Math.PI / 4 :  Math.PI / 3

    readonly property real pivotX: -side * flipperLength / 2
    readonly property var outline: {
        const core = baseRadius - tipRadius
        const tangent = Math.acos(Math.min(1, core / tipDistance))
        const arcPoints = 7
        const points = [Qt.point(pivotX + side * tipDistance, 0)]
        for (let k = 0; k < arcPoints; ++k) {
            const a = tangent + (2 * Math.PI - 2 * tangent) * k / (arcPoints - 1)
            points.push(Qt.point(pivotX + side * core * Math.cos(a), core * Math.sin(a)))
        }
        return points
    }

    type: Body.Dynamic
    angularDamping: 0.5
    position: Qt.vector2d(pivotPosition.x + side * flipperLength / 2,
                          pivotPosition.y)

    Pivot {
        id: pivot
        position: flipper.pivotPosition
    }

    fixtures: [
        Fixture {
            density: 9.0
            friction: Physics.flipperFriction
            restitution: Physics.flipperRestitution
            collidesWith: ~flipper.ignoredCategories
            shape: PolygonShape {
                vertices: flipper.outline
                radius: flipper.tipRadius
                fillColor: Theme.brass
                strokeColor: Theme.paint
                strokeWidth: 3
            }
        }
    ]

    RevoluteJoint {
        bodyA: pivot
        bodyB: flipper
        localAnchorA: Qt.point(0, 0)
        localAnchorB: Qt.point(flipper.pivotX, 0)
        enableLimit: true
        lowerAngle: flipper.lowerAngle
        upperAngle: flipper.upperAngle
        enableMotor: true
        motorSpeed: flipper.motorSpeed
        maxMotorTorque: flipper.maxMotorTorque
    }
}

import QtQuick
import Box2D 1.0
import "game"

Body {
    id: gate

    property vector2d hingePosition: Qt.vector2d(0, 0)
    property real side: 1
    property real length: 44
    property real maxOpenAngle: 1.6
    property real closeSpeed: 3
    property real closeTorque: 1.0
    property real restAngle: 0
    readonly property bool open: Math.abs(Math.atan2(Math.sin(angle - restAngle),
                                                     Math.cos(angle - restAngle))) > 0.15

    type: Body.Dynamic
    angularDamping: 0.4
    angle: restAngle
    position: Qt.vector2d(hingePosition.x + side * length / 2 * Math.cos(restAngle),
                          hingePosition.y + side * length / 2 * Math.sin(restAngle))

    fixtures: [
        Fixture {
            density: 0.3
            friction: 0.1
            restitution: 0.1
            shape: BoxShape {
                width: gate.length
                height: 5
                fillColor: Theme.ochre
                strokeColor: Theme.paint
                strokeWidth: 1
            }
        }
    ]

    Pivot {
        id: hinge
        position: gate.hingePosition
    }

    RevoluteJoint {
        bodyA: hinge
        bodyB: gate
        localAnchorA: Qt.point(0, 0)
        localAnchorB: Qt.point(-gate.side * gate.length / 2, 0)
        referenceAngle: gate.restAngle
        enableLimit: true
        lowerAngle: gate.side > 0 ? 0 : -gate.maxOpenAngle
        upperAngle: gate.side > 0 ? gate.maxOpenAngle : 0
        enableMotor: true
        motorSpeed: -gate.side * gate.closeSpeed
        maxMotorTorque: gate.closeTorque
    }
}

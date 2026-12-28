import QtQuick
import Box2D 1.0
import "game"

Body {
    id: piston

    property vector2d restPosition: Qt.vector2d(0, 0)
    property real travel: 60
    property real plateWidth: 28
    property real plateHeight: 16
    property real pullSpeed: 1.5
    property real launchSpeed: 12
    property real minLaunchSpeed: launchSpeed
    property real pixelsPerMeter: 100
    readonly property bool armed: _armed
    readonly property real pullFraction:
        Math.max(0, Math.min(1, (restPosition.y - position.y) / travel))

    property bool _armed: false
    property real _launchSpeed: launchSpeed

    signal launched()

    function pull()    { _armed = true }
    function release(power) {
        if (!_armed)
            return
        const fraction = power === undefined ? pullFraction : power
        _launchSpeed = minLaunchSpeed + (launchSpeed - minLaunchSpeed) * Math.max(0, Math.min(1, fraction))
        _armed = false
        launched()
    }

    type: Body.Dynamic
    position: restPosition

    fixtures: [
        Fixture {
            density: 2.0
            friction: 0.5
            restitution: 0.05
            shape: BoxShape {
                width: piston.plateWidth
                height: piston.plateHeight
                fillColor: piston._armed ? Theme.amber : Theme.ochre
                strokeColor: Theme.paint
                strokeWidth: 2
            }
        }
    ]

    Body {
        id: frame
        type: Body.Static
        position: piston.restPosition
    }

    PrismaticJoint {
        bodyA: frame
        bodyB: piston
        localAnchorA: Qt.point(0, 0)
        localAnchorB: Qt.point(0, 0)
        localAxisA: Qt.point(0, 1)
        referenceAngle: Math.PI / 2
        enableLimit: true
        lowerTranslation: -piston.travel / piston.pixelsPerMeter
        upperTranslation: 0.001
        enableMotor: true
        motorSpeed: piston._armed ? -piston.pullSpeed : piston._launchSpeed
        maxMotorForce: piston._armed ? 60 : 400
    }
}

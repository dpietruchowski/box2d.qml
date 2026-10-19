import QtQuick
import Box2D 1.0
import Pinball 1.0
import "game"
import "kit/kit.js" as Kit

Body {
    id: plate

    property vector2d pivotPosition: Qt.vector2d(0, 0)
    property real length: 44
    property real thickness: 5
    property real turnAngle: 2 * Math.PI
    property int rotations: 0
    property int score: 50
    property string soundName: "tick"
    property color color: Theme.sea
    property string questId
    property var floor: null

    signal spun()

    property real _lastAngle: 0
    property real _accum: 0

    function turn() {
        rotations++
        GameSound.play(soundName)
        const f = Kit.floorOf(plate)
        if (f && score > 0)
            f.points(score, position)
        Kit.report(plate)
        spun()
    }

    function simulateHit() {
        turn()
    }

    type: Body.Dynamic
    angularDamping: 1.2
    position: pivotPosition

    Component.onCompleted: Kit.enroll(plate)

    fixtures: [
        Fixture {
            density: 0.4
            friction: 0.2
            restitution: 0.3
            shape: BoxShape {
                width: plate.length
                height: plate.thickness
                fillColor: plate.color
                strokeColor: Theme.paint
                strokeWidth: 2
            }
        }
    ]

    Pivot {
        id: axis
        position: plate.pivotPosition
    }

    RevoluteJoint {
        bodyA: axis
        bodyB: plate
        localAnchorA: Qt.point(0, 0)
        localAnchorB: Qt.point(0, 0)
    }

    onAngleChanged: {
        let d = angle - _lastAngle
        if (d > Math.PI)
            d -= 2 * Math.PI
        else if (d < -Math.PI)
            d += 2 * Math.PI
        _accum += d
        _lastAngle = angle
        if (Math.abs(_accum) >= plate.turnAngle) {
            _accum -= Math.sign(_accum) * plate.turnAngle
            turn()
        }
    }
}

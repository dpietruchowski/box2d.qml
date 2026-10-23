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
    property bool active: false
    property real upSpeed: Physics.flipperUpSpeed
    property real powerTorque: Physics.flipperTorque
    property real returnTorque: Physics.flipperReturnTorque
    property real density: Physics.flipperDensity
    property real jointHertz: Physics.flipperJointHertz
    property real jointDamping: Physics.flipperJointDamping
    property real restitution: Physics.flipperRestitution
    readonly property real endAngle: side > 0 ? upperAngle : lowerAngle
    readonly property real restAngle: side > 0 ? lowerAngle : upperAngle
    property bool braced: false
    property bool endOfStroke: false
    property real motorSpeed: side * (active ? upSpeed : -Physics.flipperDownSpeed)
    property real maxMotorTorque: active ? powerTorque : returnTorque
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

    function updateEndOfStroke() {
        const away = side * (endAngle - angle)
        if (!active)
            endOfStroke = false
        else if (!endOfStroke && away < Physics.flipperEndOpen)
            endOfStroke = true
        else if (endOfStroke && away > Physics.flipperEndClose)
            endOfStroke = false
    }

    function updateBrace() {
        const rest = side * (angle - restAngle) < Physics.flipperBraceAngle
        const brace = active ? endOfStroke : rest
        if (brace === braced)
            return
        braced = brace
        if (brace) {
            velocity = Qt.vector2d(0, 0)
            angularVelocity = 0
        }
    }

    onAngleChanged: {
        updateEndOfStroke()
        updateBrace()
    }
    onActiveChanged: {
        updateEndOfStroke()
        updateBrace()
    }

    type: braced ? Body.Kinematic : Body.Dynamic
    angularDamping: 0.5
    position: Qt.vector2d(pivotPosition.x + side * flipperLength / 2,
                          pivotPosition.y)

    Pivot {
        id: pivot
        position: flipper.pivotPosition
    }

    fixtures: [
        Fixture {
            density: flipper.density
            friction: Physics.flipperFriction
            restitution: flipper.restitution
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
        constraintHertz: flipper.jointHertz
        constraintDampingRatio: flipper.jointDamping
        enableLimit: true
        lowerAngle: flipper.lowerAngle
        upperAngle: flipper.upperAngle
        enableMotor: true
        motorSpeed: flipper.motorSpeed
        maxMotorTorque: flipper.maxMotorTorque
    }
}

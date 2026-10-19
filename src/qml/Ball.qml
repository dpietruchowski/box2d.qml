import QtQuick
import Box2D 1.0
import "game"

Body {
    id: ball

    property real radius: 12
    property string kind: "main"
    property bool held: false
    property bool isBall: true

    type: Body.Dynamic
    bullet: true

    fixtures: [
        Fixture {
            density: 1.0
            friction: Physics.steelFriction
            restitution: Physics.steelRestitution
            shape: CircleShape {
                radius: ball.radius
                fillColor: Theme.text
                strokeColor: Theme.paint
                strokeWidth: 1
            }
        }
    ]
}

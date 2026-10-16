import QtQuick
import Box2D 1.0
import "game"

Body {
    id: ball

    property real radius: 12
    property string kind: "main"
    property bool held: false
    readonly property bool isBall: true

    type: Body.Dynamic
    bullet: true

    fixtures: [
        Fixture {
            density: 1.0
            friction: 0.3
            restitution: 0.5
            shape: CircleShape {
                radius: ball.radius
                fillColor: Theme.text
                strokeColor: Theme.paint
                strokeWidth: 1
            }
        }
    ]
}

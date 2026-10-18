import QtQuick
import Box2D 1.0
import "../game"

Body {
    id: post

    property real radius: 5

    type: Body.Static
    fixtures: [
        Fixture {
            restitution: 0.6
            shape: CircleShape {
                radius: post.radius
                fillColor: Theme.iron
                strokeColor: Theme.paint
                strokeWidth: 1
            }
        }
    ]
}

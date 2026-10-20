import QtQuick
import Box2D 1.0
import "../game"

Body {
    id: post

    property real radius: 5
    property real artRadius: radius + 1

    type: Body.Static
    fixtures: [
        Fixture {
            friction: Physics.rubberFriction
            restitution: Physics.rubberRestitution
            shape: CircleShape {
                radius: post.radius
                fillColor: Theme.clear
                strokeColor: Theme.clear
            }
        }
    ]

    PostDot {
        x: post.radius - radius
        y: post.radius - radius
        radius: post.artRadius
    }
}

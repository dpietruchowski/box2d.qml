import QtQuick
import Box2D 1.0
import "game"

Body {
    id: target

    property real targetWidth: 30
    property real targetHeight: 10
    property int score: 50
    property real minHitSpeed: 100
    property bool down: false
    property bool drawBody: true

    signal knockedDown(int score)

    function reset() { down = false }

    type: Body.Static
    opacity: down ? 0.2 : 1.0

    fixtures: [
        Fixture {
            sensor: target.down
            enableHitEvents: true
            friction: 0.3
            restitution: 0.3
            shape: BoxShape {
                width: target.targetWidth
                height: target.targetHeight
                fillColor: target.drawBody ? Theme.brass : "transparent"
                strokeColor: target.drawBody ? Theme.backdrop : "transparent"
                strokeWidth: target.drawBody ? 3 : 0
            }
        }
    ]

    onHit: (own, other, point, normal, approachSpeed) => {
        if (!target.down && approachSpeed >= target.minHitSpeed) {
            target.down = true
            target.knockedDown(target.score)
        }
    }
}

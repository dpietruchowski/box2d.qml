import QtQuick
import Box2D 1.0
import "game"

Body {
    type: Body.Static

    fixtures: [
        Fixture {
            sensor: true
            shape: CircleShape { radius: 6; fillColor: Theme.brass }
        }
    ]
}

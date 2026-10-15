import QtQuick
import Box2D 1.0
import "game"

Body {
    id: sling

    property real side: 1
    property real baseWidth: 36
    property real legHeight: 70
    property real kick: 1.4
    property int score: 10

    signal fired(int score)

    type: Body.Static

    fixtures: [
        Fixture {
            friction: 0.1
            restitution: sling.kick
            shape: PolygonShape {
                vertices: [
                    Qt.point(-sling.side * sling.baseWidth / 2, -sling.legHeight / 2),
                    Qt.point( sling.side * sling.baseWidth / 2, -sling.legHeight / 2),
                    Qt.point(-sling.side * sling.baseWidth / 2,  sling.legHeight / 2)
                ]
                fillColor: Theme.wood
                strokeColor: Theme.amber
                strokeWidth: 2
            }
        }
    ]

    onBeginContact: {
        if (cooldown.running)
            return
        sling.fired(sling.score)
        flash.restart()
        cooldown.restart()
    }

    Timer { id: cooldown; interval: 150 }

    SequentialAnimation {
        id: flash
        NumberAnimation { target: sling; property: "opacity"; to: 0.4; duration: 40 }
        NumberAnimation { target: sling; property: "opacity"; to: 1.0; duration: 120 }
    }
}

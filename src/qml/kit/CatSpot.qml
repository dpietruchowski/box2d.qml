import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit
import "catspot.js" as CatSpot

Item {
    id: root

    property vector2d position: Qt.vector2d(0, 0)
    property real radius: 26
    property bool present: Quest.revision >= 0 && Quest.has("f3.cat")
    property string image: "cat_sit"
    readonly property alias artItem: art
    property vector2d iconOffset: Qt.vector2d(0, 0)
    property int yarnCooldownMs: 120000
    property var floor: null

    signal yarnRequested(point pos)

    visible: present

    function touch() {
        if (!present)
            return
        art.glow()
        GameSound.play("purr")
        GameHaptics.play("purr")
        if (CatSpot.takeYarn(SimClock.now, yarnCooldownMs))
            yarnRequested(Qt.point(position.x, position.y))
    }

    function simulateHit() {
        touch()
    }

    Component.onCompleted: Kit.enroll(root)

    PropArt {
        id: art
        z: Theme.zArt
        position: root.position.plus(root.iconOffset)
        artWidth: root.radius * 2.1
        artHeight: root.radius * 2.5
        image: root.image
        lightColor: Theme.amber
    }

    Body {
        type: Body.Static
        position: root.position

        fixtures: [
            Fixture {
                sensor: true
                shape: CircleShape {
                    radius: root.radius
                    fillColor: "transparent"
                    strokeColor: "transparent"
                }
            }
        ]

        onBeginContact: (own, other) => {
            if (Kit.isBall(other.body))
                root.touch()
        }
    }
}

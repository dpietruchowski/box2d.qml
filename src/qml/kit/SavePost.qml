import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: root

    property vector2d position: Qt.vector2d(0, -458)
    property real radius: 7
    property bool ending: false
    property real glow: 0.6
    property real rise: 0

    Component.onCompleted: {
        GameSound.play("ball_save")
        riseIn.start()
    }

    Rectangle {
        x: root.position.x - width / 2
        y: root.position.y - height / 2
        width: root.radius * 5 * root.rise
        height: width
        radius: width / 2
        color: Theme.amber
        opacity: root.glow * 0.35
    }

    Body {
        type: Body.Static
        position: root.position
        fixtures: [
            Fixture {
                restitution: 0.55
                shape: CircleShape {
                    radius: root.radius
                    fillColor: root.glow > 0.3 ? Theme.amber : Theme.brass
                    strokeColor: Theme.paint
                    strokeWidth: 1.5
                }
            }
        ]
        onBeginContact: (own, other) => {
            if (!Kit.isBall(other.body))
                return
            GameSound.play("ball_save")
            GameHaptics.play("hit")
            flash.restart()
        }
    }

    NumberAnimation {
        id: riseIn
        target: root
        property: "rise"
        from: 0
        to: 1
        duration: 160
        easing.type: Easing.OutBack
    }

    SequentialAnimation {
        id: flash
        NumberAnimation { target: root; property: "glow"; to: 1.4; duration: 50 }
        NumberAnimation { target: root; property: "glow"; to: 0.6; duration: 300 }
    }

    SequentialAnimation {
        running: root.ending && !flash.running
        loops: Animation.Infinite
        NumberAnimation { target: root; property: "glow"; to: 0.1; duration: 160 }
        NumberAnimation { target: root; property: "glow"; to: 0.8; duration: 160 }
    }
}

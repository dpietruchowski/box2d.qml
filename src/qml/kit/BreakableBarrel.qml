import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Body {
    id: barrel

    property real radius: 14
    property string letter
    property vector2d letterOffset: Qt.vector2d(0, 0)
    property string questId
    property string persistId
    property real minHitSpeed: 60
    property int cooldownMs: 120
    property color color: Theme.wood
    property color lightColor: Theme.spark
    property int stage: 0
    property var floor: null

    signal hit(int stage, vector2d at)
    signal broken()

    function strike() {
        cooldown.restart()
        Kit.report(barrel)
        wobble.restart()
        if (stage >= 2) {
            hit(3, position)
            return
        }
        stage += 1
        if (stage === 2) {
            if (persistId)
                Quest.set(persistId)
            hit(2, position)
            broken()
        } else {
            hit(1, position)
        }
    }

    function simulateHit() {
        cooldown.stop()
        strike()
    }

    type: Body.Static
    position: Qt.vector2d(0, 0)

    Component.onCompleted: {
        if (persistId && Quest.has(persistId))
            stage = 2
        Kit.enroll(barrel)
    }

    fixtures: [
        Fixture {
            friction: 0.1
            restitution: 0.45
            shape: CircleShape {
                radius: barrel.radius
                fillColor: barrel.color
                strokeColor: Theme.paint
                strokeWidth: 2
            }
        }
    ]

    Insert {
        parent: barrel.parent
        symbol: "letter_" + barrel.letter
        size: barrel.radius * 1.4
        cx: barrel.position.x + barrel.letterOffset.x
        cy: barrel.position.y + barrel.letterOffset.y
        insertState: barrel.stage === 0 ? "off" : (barrel.stage === 1 ? "ready" : "lit")
        lightColor: barrel.lightColor
    }

    onBeginContact: (own, other) => {
        if (cooldown.running || !Kit.isBall(other.body) || Kit.speed(other.body) < barrel.minHitSpeed)
            return
        barrel.strike()
    }

    SimTimer { id: cooldown; interval: barrel.cooldownMs }

    SequentialAnimation {
        id: wobble
        NumberAnimation { target: barrel; property: "scale"; to: 1.12; duration: 60 }
        NumberAnimation { target: barrel; property: "scale"; to: 1.0; duration: 260; easing.type: Easing.OutBounce }
    }
}

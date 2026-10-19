import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: root

    property vector2d position: Qt.vector2d(0, 0)
    property real angle: 0
    property real power: 900
    property bool charged: true
    property int rechargeMs: 0
    property bool centreBall: false
    property real sensorWidth: 26
    property real sensorHeight: 10
    property string questId
    property string symbol
    readonly property string insertState: charged ? "lit" : "off"
    property real insertSize: 44
    property var floor: null
    property real pistonOffset: 0

    signal fired()

    function recharge() {
        root.charged = true
    }

    function kick(ball) {
        if (!root.charged)
            return
        root.charged = false
        if (root.rechargeMs > 0)
            rechargeTimer.restart()
        if (ball && root.centreBall)
            ball.position = Qt.vector2d(root.position.x, ball.position.y)
        if (ball)
            ball.velocity = Kit.rotate(0, root.power, root.angle)
        piston.restart()
        GameSound.play("rope_creak")
        GameHaptics.play("hit")
        Kit.report(root)
        root.fired()
    }

    function simulateHit() {
        root.kick(null)
    }

    Component.onCompleted: Kit.enroll(root)

    Item {
        x: root.position.x
        y: root.position.y
        rotation: root.angle * 180 / Math.PI

        Item {
            id: plate
            x: -root.sensorWidth / 2
            y: -root.sensorHeight / 2
            width: root.sensorWidth
            height: root.sensorHeight
        }

        Insert {
            visible: root.symbol !== ""
            symbol: root.symbol
            size: root.insertSize
            target: plate
            insertState: root.insertState
        }

        Rectangle {
            x: -root.sensorWidth / 2
            y: -root.sensorHeight / 2 + root.pistonOffset
            width: root.sensorWidth
            height: 4
            radius: 2
            color: root.charged ? Theme.amber : Theme.iron
        }
    }

    Body {
        type: Body.Static
        position: root.position
        angle: root.angle

        fixtures: [
            Fixture {
                sensor: true
                shape: BoxShape {
                    width: root.sensorWidth
                    height: root.sensorHeight
                    fillColor: "transparent"
                    strokeColor: root.charged ? Theme.amber : Theme.brass
                    strokeWidth: 3
                }
            }
        ]

        onBeginContact: (own, other) => {
            if (Kit.isBall(other.body))
                root.kick(other.body)
        }
    }

    SimTimer {
        id: rechargeTimer
        interval: root.rechargeMs
        onTriggered: root.recharge()
    }

    SequentialAnimation {
        id: piston
        NumberAnimation { target: root; property: "pistonOffset"; to: 6; duration: 60 }
        NumberAnimation { target: root; property: "pistonOffset"; to: 0; duration: 180; easing.type: Easing.OutQuad }
    }
}

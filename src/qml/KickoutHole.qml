import QtQuick
import Box2D 1.0

Body {
    id: hole

    property real radius: 16
    property int holdMs: 900
    property vector2d ejectVelocity: Qt.vector2d(0, 800)
    property int score: 500
    property string label: ""
    readonly property bool holding: _captured !== null

    property Body _captured: null

    signal captured(int score)
    signal ejected()

    type: Body.Static

    fixtures: [
        Fixture {
            sensor: true
            shape: CircleShape {
                radius: hole.radius
                fillColor: "#111122"
                strokeColor: hole.holding ? "#FFEE58" : "#5C6BC0"
                strokeWidth: 3
            }
        }
    ]

    Text {
        visible: hole.label !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: hole.radius + 4
        text: hole.label
        color: hole.holding ? "#FFEE58" : "#FFD54F"
        font.pixelSize: 13
        font.bold: true
        transform: Scale { yScale: -1; origin.y: 8 }
    }

    onBeginContact: (own, other) => {
        if (hole._captured || rearm.running || other.body.type !== Body.Dynamic)
            return
        hole._captured = other.body
        hole.captured(hole.score)
        holdTimer.restart()
    }

    Timer {
        interval: 16
        repeat: true
        running: hole._captured !== null
        onTriggered: {
            hole._captured.position = hole.position
            hole._captured.velocity = Qt.vector2d(0, 0)
        }
    }

    Timer {
        id: holdTimer
        interval: hole.holdMs
        onTriggered: {
            const ball = hole._captured
            hole._captured = null
            ball.velocity = hole.ejectVelocity
            hole.ejected()
            rearm.restart()
        }
    }

    Timer { id: rearm; interval: 600 }
}

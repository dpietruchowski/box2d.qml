import QtQuick
import Box2D 1.0
import Pinball 1.0
import "game"
import "kit/kit.js" as Kit

Body {
    id: rollover

    property real radius: 14
    property bool latch: true
    property int litMs: 700
    property int score: 25
    property bool lit: false
    property string soundName: "tick"
    property string questId
    property bool marked: true
    property var floor: null
    readonly property bool carriesSymbol: true
    readonly property real symbolClearance: radius + 4

    signal rolled(int score)

    function reset() { lit = false }

    function roll() {
        lit = true
        GameSound.play(soundName)
        const f = Kit.floorOf(rollover)
        if (f)
            f.points(score, position)
        Kit.report(rollover)
        rolled(score)
        if (!latch)
            unlitTimer.restart()
    }

    function simulateHit() {
        roll()
    }

    type: Body.Static

    Component.onCompleted: Kit.enroll(rollover)

    fixtures: [
        Fixture {
            sensor: true
            shape: CircleShape {
                radius: rollover.radius
                fillColor: Theme.clear
                strokeColor: rollover.marked ? Theme.amber : Theme.clear
                strokeWidth: 3
            }
        }
    ]

    Rectangle {
        visible: rollover.marked
        anchors.centerIn: parent
        width: rollover.radius * 1.2
        height: width
        radius: width / 2
        color: rollover.lit ? Theme.amber : Theme.iron
    }

    onBeginContact: (own, other) => {
        if (Kit.isBall(other.body))
            rollover.roll()
    }

    SimTimer {
        id: unlitTimer
        interval: rollover.litMs
        onTriggered: rollover.lit = false
    }
}

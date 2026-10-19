import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: root

    property vector2d entry: Qt.vector2d(0, 0)
    property vector2d exit: Qt.vector2d(0, 100)
    property real sensorRadius: 16
    property int passMs: 1500
    property int windowMs: 6000
    property int passes: 0
    property int needed: 3
    property bool active: true
    property bool showDots: true
    property bool showMarks: true
    property string questId
    property string symbol
    property vector2d symbolPosition: entry
    property real symbolSize: 44
    property string insertState: "off"
    property string soundName: "rope_creak"
    property int score: 250
    property var floor: null
    property real enteredAt: -1
    readonly property bool streakDone: passes >= needed

    signal looped(int count)
    signal completed()

    function pass() {
        if (!active)
            return
        enteredAt = -1
        passes += 1
        if (windowMs > 0)
            streak.restart()
        GameSound.play(soundName)
        GameHaptics.play("hit")
        const f = Kit.floorOf(root)
        if (f)
            f.points(score, exit)
        Kit.report(root)
        looped(passes)
        if (passes === needed)
            completed()
    }

    function resetStreak() {
        streak.stop()
        passes = 0
    }

    function simulateHit() { pass() }

    Component.onCompleted: Kit.enroll(root)

    Insert {
        visible: root.symbol !== ""
        symbol: root.symbol
        size: root.symbolSize
        cx: root.symbolPosition.x
        cy: root.symbolPosition.y
        insertState: root.insertState
    }

    Repeater {
        model: [root.entry, root.exit]

        Item {
            id: arrow

            required property var modelData
            required property int index

            visible: root.showMarks
            x: modelData.x
            y: modelData.y
            rotation: Math.atan2(root.exit.y - root.entry.y, root.exit.x - root.entry.x) * 180 / Math.PI - 90

            Rectangle {
                id: chevron
                x: -root.sensorRadius * 0.6
                y: -3
                width: root.sensorRadius * 1.2
                height: 6
                radius: 3
                color: root.active ? Theme.amber : Theme.iron
                opacity: 0.35
            }

            Connections {
                target: root
                function onLooped() { blink.restart() }
            }

            SequentialAnimation {
                id: blink
                PauseAnimation { duration: arrow.index * 120 }
                NumberAnimation { target: chevron; property: "opacity"; to: 1; duration: 60 }
                NumberAnimation { target: chevron; property: "opacity"; to: 0.35; duration: 300 }
            }
        }
    }

    Row {
        visible: root.showDots && root.needed > 1
        spacing: 4
        x: root.exit.x - width / 2
        y: root.exit.y - root.sensorRadius - 10

        Repeater {
            model: root.needed

            Rectangle {
                required property int index
                width: 6
                height: 6
                radius: 3
                color: index < root.passes ? Theme.amber : Theme.iron
            }
        }
    }

    Body {
        type: Body.Static
        position: root.entry
        fixtures: [
            Fixture {
                sensor: true
                shape: CircleShape {
                    radius: root.sensorRadius
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => {
            if (Kit.isBall(other.body))
                root.enteredAt = SimClock.now
        }
    }

    Body {
        type: Body.Static
        position: root.exit
        fixtures: [
            Fixture {
                sensor: true
                shape: CircleShape {
                    radius: root.sensorRadius
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => {
            if (Kit.isBall(other.body) && root.enteredAt >= 0 && SimClock.now - root.enteredAt <= root.passMs)
                root.pass()
        }
    }

    SimTimer {
        id: streak
        interval: root.windowMs
        onTriggered: root.passes = 0
    }
}

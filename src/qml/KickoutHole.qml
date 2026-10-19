import QtQuick
import Box2D 1.0
import Pinball 1.0
import "game"
import "kit"
import "kit/kit.js" as Kit

Body {
    id: hole

    property real radius: 16
    property int holdMs: 900
    property vector2d ejectVelocity: Qt.vector2d(0, 800)
    property int score: 500
    property string label: ""
    property bool active: true
    property bool locked: false
    property bool holdWhile: false
    property string questId
    property string symbol
    property string insertState: "off"
    property real insertSize: radius * 2.6
    property string soundName: "metal_ding"
    property var floor: null
    readonly property bool holding: _captured !== null
    readonly property bool carriesSymbol: true
    readonly property real symbolClearance: radius + 4

    property var _captured: null
    property bool _waiting: false

    signal captured(int score)
    signal ejected()
    signal lockedTouched()

    function notify() {
        GameSound.play(soundName)
        GameHaptics.play("hit")
        const f = Kit.floorOf(hole)
        if (f)
            f.points(score, position)
        Kit.report(hole)
        captured(score)
    }

    function simulateHit() {
        notify()
    }

    function eject() {
        const ball = _captured
        _captured = null
        _waiting = false
        if (ball) {
            ball.held = false
            ball.velocity = ejectVelocity
        }
        ejected()
        rearm.restart()
    }

    function release() {
        const ball = _captured
        _captured = null
        _waiting = false
        holdTimer.stop()
        if (ball)
            ball.held = false
    }

    type: Body.Static

    Component.onCompleted: Kit.enroll(hole)
    Component.onDestruction: release()

    onHoldWhileChanged: {
        if (!holdWhile && _waiting)
            eject()
    }

    fixtures: [
        Fixture {
            sensor: true
            shape: CircleShape {
                radius: hole.radius
                fillColor: Theme.night
                strokeColor: hole.holding ? Theme.amber : Theme.brass
                strokeWidth: 4
            }
        }
    ]

    Insert {
        z: Theme.zElements + 1
        visible: hole.symbol !== ""
        symbol: hole.symbol
        size: hole.insertSize
        cx: 0
        cy: 0
        insertState: hole.insertState
        paintOpacity: 0.55
    }

    Text {
        visible: hole.label !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: hole.radius + 4
        text: hole.label
        color: hole.holding ? Theme.amber : Theme.ochre
        font.pixelSize: 13
        font.bold: true
        transform: Scale { yScale: -1; origin.y: 8 }
    }

    onBeginContact: (own, other) => {
        if (!hole.active || hole._captured || rearm.running || !Kit.isBall(other.body))
            return
        if (hole.locked) {
            if (!lockTouch.running) {
                lockTouch.restart()
                hole.lockedTouched()
            }
            return
        }
        hole._captured = other.body
        hole._captured.held = true
        hole._captured.position = hole.worldPosition
        hole._captured.velocity = Qt.vector2d(0, 0)
        hole.notify()
        holdTimer.restart()
    }

    SimTimer {
        interval: 16
        repeat: true
        running: hole._captured !== null
        onTriggered: {
            const ball = hole._captured
            if (!ball)
                return
            const here = hole.worldPosition
            const dx = ball.position.x - here.x
            const dy = ball.position.y - here.y
            const reach = hole.radius + 24
            if (dx * dx + dy * dy > reach * reach) {
                hole.release()
                return
            }
            ball.position = here
            ball.velocity = Qt.vector2d(0, 0)
        }
    }

    SimTimer {
        id: holdTimer
        interval: hole.holdMs
        onTriggered: {
            if (hole.holdWhile && hole._captured)
                hole._waiting = true
            else
                hole.eject()
        }
    }

    SimTimer { id: rearm; interval: 600 }
    SimTimer { id: lockTouch; interval: 400 }
}

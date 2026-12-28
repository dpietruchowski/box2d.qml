import QtQuick
import Box2D 1.0
import Pinball 1.0
import "."

Item {
    id: root

    property bool playing: false
    property bool ballInLane: false
    property bool oneHand: GameSettings.oneHandEnabled
    property var balls: []
    property real centerBand: 20
    property real lead: 0
    property int tapImpulseMs: 180
    property real tapLaunchPower: 0.7
    property int tapLaunchPullMs: 320

    property bool keyLeft: false
    property bool keyRight: false
    property bool tapLeft: false
    property bool tapRight: false

    readonly property bool touchLeft: !ballInLane && (oneHand ? touch.anyHeld && ballSide() <= 0 : touch.leftPressed)
    readonly property bool touchRight: !ballInLane && (oneHand ? touch.anyHeld && ballSide() >= 0 : touch.rightPressed)
    readonly property bool leftActive: playing && (keyLeft || tapLeft || touchLeft)
    readonly property bool rightActive: playing && (keyRight || tapRight || touchRight)

    signal pressed()
    signal plungerPull()
    signal plungerRelease(real power)

    function skipBeat() {
        if (!playing && Narrator.beatActive)
            Narrator.skip()
    }

    function ballSide() {
        let lowest = null
        for (const ball of balls) {
            if (!ball.held && (lowest === null || ball.position.y < lowest.position.y))
                lowest = ball
        }
        if (lowest === null)
            return 0
        const x = lowest.position.x + lowest.velocity.x * lead
        if (Math.abs(x) <= centerBand)
            return 0
        return x < 0 ? -1 : 1
    }

    function tap(side) {
        skipBeat()
        if (!playing)
            return
        if (ballInLane) {
            if (!launchTimer.running) {
                plungerPull()
                launchTimer.restart()
            }
            return
        }
        if (side === 0) {
            tapLeft = true
            leftTapTimer.restart()
        } else {
            tapRight = true
            rightTapTimer.restart()
        }
    }

    function press() {
        const wasPlaying = playing
        skipBeat()
        pressed()
        if (wasPlaying && ballInLane)
            plungerPull()
    }

    function release() {
        plungerRelease(-1)
    }

    SimTimer {
        id: launchTimer
        interval: root.tapLaunchPullMs
        onTriggered: root.plungerRelease(root.tapLaunchPower)
    }

    SimTimer {
        id: leftTapTimer
        interval: root.tapImpulseMs
        onTriggered: root.tapLeft = false
    }

    SimTimer {
        id: rightTapTimer
        interval: root.tapImpulseMs
        onTriggered: root.tapRight = false
    }

    Connections {
        target: TapSensor

        function onTapped(side) { root.tap(side) }
    }

    Keys.onPressed: function(event) {
        const left = event.key === Qt.Key_A || event.key === Qt.Key_Left
        const right = event.key === Qt.Key_D || event.key === Qt.Key_Right
        if (left)
            keyLeft = true
        if (right)
            keyRight = true
        if (event.isAutoRepeat)
            return
        if (event.key === Qt.Key_Space)
            press()
        else if (left || right)
            skipBeat()
    }

    Keys.onReleased: function(event) {
        if (event.key === Qt.Key_A || event.key === Qt.Key_Left)
            keyLeft = false
        if (event.key === Qt.Key_D || event.key === Qt.Key_Right)
            keyRight = false
        if (event.isAutoRepeat)
            return
        if (event.key === Qt.Key_Space)
            release()
    }

    MultiPointTouchArea {
        id: touch
        anchors.fill: parent
        maximumTouchPoints: 4
        touchPoints: [
            TouchPoint { id: tp0 },
            TouchPoint { id: tp1 },
            TouchPoint { id: tp2 },
            TouchPoint { id: tp3 }
        ]

        readonly property var points: [tp0, tp1, tp2, tp3]
        readonly property bool leftPressed: points.some(p => p.pressed && p.x < width / 2)
        readonly property bool rightPressed: points.some(p => p.pressed && p.x >= width / 2)
        readonly property bool anyHeld: points.some(p => p.pressed)

        function anyPressed(ending) {
            return points.some(p => p.pressed && ending.indexOf(p) < 0)
        }

        function endTouch(ending) {
            if (!anyPressed(ending))
                root.release()
        }

        onPressed: root.press()
        onReleased: function(touchPoints) { endTouch(touchPoints) }
        onCanceled: function(touchPoints) { endTouch(touchPoints) }
    }
}

import QtQuick
import "."

Item {
    id: root

    property bool playing: false
    property bool ballInLane: false

    property bool keyLeft: false
    property bool keyRight: false

    readonly property bool leftActive: playing && (keyLeft || (touch.leftPressed && !ballInLane))
    readonly property bool rightActive: playing && (keyRight || (touch.rightPressed && !ballInLane))

    signal pressed()
    signal plungerPull()
    signal plungerRelease()

    function press() {
        if (Narrator.blocking)
            Narrator.skip()
        pressed()
        if (playing && ballInLane)
            plungerPull()
    }

    function release() {
        plungerRelease()
    }

    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_A || event.key === Qt.Key_Left)
            keyLeft = true
        if (event.key === Qt.Key_D || event.key === Qt.Key_Right)
            keyRight = true
        if (event.isAutoRepeat)
            return
        if (event.key === Qt.Key_Space)
            press()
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

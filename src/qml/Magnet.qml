import QtQuick
import Box2D 1.0
import "game"

Body {
    id: magnet

    property bool active: true
    property real range: 130
    property real strength: 2500
    property int holdMs: 0
    property real captureRadius: 14
    property real releaseAngle: Math.PI / 2
    property real releaseImpulse: 900
    property int recaptureMs: 600
    readonly property bool holding: _held !== null

    property var _attracted: []
    property var _held: null
    property var _released: null

    signal captured()
    signal released()

    function release() {
        const body = _held
        if (!body)
            return
        holdTimer.stop()
        _held = null
        _released = body
        recapture.restart()
        body.velocity = Qt.vector2d(Math.cos(releaseAngle) * releaseImpulse, Math.sin(releaseAngle) * releaseImpulse)
        released()
    }

    type: Body.Static

    fixtures: [
        Fixture {
            sensor: true
            shape: CircleShape {
                radius: magnet.range
                fillColor: Theme.clear
                strokeColor: Theme.clear
            }
        }
    ]

    Rectangle {
        anchors.centerIn: parent
        width: magnet.range * 2
        height: magnet.range * 2
        radius: magnet.range
        color: Theme.clear
        border.color: Theme.spark
        border.width: 1
        opacity: magnet.active ? 0.35 : 0.1
    }
    Rectangle {
        anchors.centerIn: parent
        width: 20
        height: 20
        radius: 10
        color: magnet.holding ? Theme.spark : (magnet.active ? Theme.sea : Theme.iron)
        border.color: Theme.paint
        border.width: 2
    }

    onBeginContact: (own, other) => {
        if (other.body.type === Body.Dynamic && magnet._attracted.indexOf(other.body) < 0) {
            magnet._attracted.push(other.body)
            magnet._attractedChanged()
        }
    }
    onEndContact: (own, other) => {
        const i = magnet._attracted.indexOf(other.body)
        if (i >= 0) {
            magnet._attracted.splice(i, 1)
            magnet._attractedChanged()
        }
    }

    Timer {
        interval: 16
        repeat: true
        running: magnet.active && (magnet._attracted.length > 0 || magnet.holding)
        onTriggered: {
            const held = magnet._held
            if (held) {
                held.worldPosition = magnet.worldPosition
                held.velocity = Qt.vector2d(0, 0)
                return
            }
            for (const body of magnet._attracted) {
                if (!body || body === magnet._released)
                    continue
                const dx = magnet.worldPosition.x - body.worldPosition.x
                const dy = magnet.worldPosition.y - body.worldPosition.y
                const d = Math.sqrt(dx * dx + dy * dy)
                if (magnet.holdMs > 0 && d < magnet.captureRadius) {
                    magnet._held = body
                    body.worldPosition = magnet.worldPosition
                    body.velocity = Qt.vector2d(0, 0)
                    holdTimer.restart()
                    magnet.captured()
                    return
                }
                if (d >= magnet.range || d < 1)
                    continue
                const a = magnet.strength * (1 - d / magnet.range) * (interval / 1000)
                const v = body.velocity
                body.velocity = Qt.vector2d(v.x + dx / d * a, v.y + dy / d * a)
            }
        }
    }

    Timer {
        id: holdTimer
        interval: Math.max(1, magnet.holdMs)
        onTriggered: magnet.release()
    }

    Timer {
        id: recapture
        interval: magnet.recaptureMs
        onTriggered: magnet._released = null
    }
}

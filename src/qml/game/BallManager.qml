import QtQuick
import "../kit"
import ".."

Item {
    id: root

    property bool dark: false
    property bool watching: false
    property var plunger: null
    property var balls: []
    readonly property int count: balls.length
    readonly property var regular: balls.filter(ball => ball.kind !== "yarn")
    readonly property int yarnCount: balls.length - regular.length
    readonly property real stillSpeedSquared: 25
    readonly property int stillLimitMs: 2500

    signal escaped(var ball)

    function spawn(pos, vel, kind) {
        const ball = ballComponent.createObject(root, {
            "position": pos,
            "velocity": vel === undefined ? Qt.vector2d(0, 0) : vel,
            "kind": kind === undefined ? "main" : kind
        })
        balls = balls.concat([ball])
        return ball
    }

    function place(ball, pos, vel) {
        ball.position = pos
        ball.velocity = vel === undefined ? Qt.vector2d(0, 0) : vel
        ball.angularVelocity = 0
        ball.stillMs = 0
    }

    function remove(ball) {
        if (!ball)
            return
        balls = balls.filter(entry => entry !== ball)
        ball.destroy()
    }

    function removeAllExcept(keep) {
        for (const ball of balls)
            if (ball !== keep)
                ball.destroy()
        balls = keep ? [keep] : []
    }

    function clear() {
        removeAllExcept(null)
    }

    function inLane(ball) {
        return plunger !== null && ball.position.x > 182 && ball.position.y < 280
    }

    Component {
        id: ballComponent

        Ball {
            property int stillMs: 0
            objectName: "ball"

            BallGlow {
                dark: root.dark
            }
        }
    }

    Timer {
        interval: 50
        repeat: true
        running: root.watching && root.balls.length > 0
        onTriggered: {
            for (const ball of root.balls) {
                const p = ball.position
                if (Math.abs(p.x) > 240 || p.y > 470 || p.y < -520) {
                    root.escaped(ball)
                    return
                }
            }
        }
    }

    Timer {
        interval: 250
        repeat: true
        running: root.watching && root.balls.length > 0
        onTriggered: {
            for (const ball of root.balls) {
                const v = ball.velocity
                const onPiston = root.plunger !== null && root.inLane(ball)
                    && ball.position.y < root.plunger.position.y + 30
                if (onPiston || v.x * v.x + v.y * v.y > root.stillSpeedSquared) {
                    ball.stillMs = 0
                    continue
                }
                ball.stillMs += interval
                if (ball.stillMs >= root.stillLimitMs) {
                    ball.stillMs = 0
                    ball.velocity = root.inLane(ball)
                        ? Qt.vector2d(0, -200)
                        : Qt.vector2d((Math.random() - 0.5) * 300, 250)
                }
            }
        }
    }
}

import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import ".."

Item {
    id: root

    property bool dark: false
    property bool watching: false
    property var plunger: null
    property var balls: []
    property real lowY: -520
    property real highY: 470
    property var carried: null
    property var carryPath: []
    property int carryIndex: 0
    property real carryStamp: 0
    property real carrySpeed: 1500
    property real carryBoost: 1400
    readonly property int count: balls.length
    readonly property var regular: balls.filter(ball => ball.kind !== "yarn")
    readonly property int yarnCount: balls.length - regular.length
    readonly property real stillSpeedSquared: 25
    readonly property int stillLimitMs: 5000
    property real nudgePower: 220
    property int nudgeIntervalMs: 800
    property real lastNudge: 0

    signal escaped(var ball)
    signal nudged(real dx, real dy)
    signal carryFinished(var ball)
    signal placed(var ball)

    function nudge(dx, dy) {
        const now = SimClock.now
        if (!watching || now - lastNudge < nudgeIntervalMs)
            return false
        let pushed = false
        for (const ball of balls) {
            if (ball.held || inLane(ball))
                continue
            const v = ball.velocity
            ball.velocity = Qt.vector2d(v.x + dx * nudgePower, v.y + dy * nudgePower)
            ball.stillMs = 0
            pushed = true
        }
        if (!pushed)
            return false
        lastNudge = now
        GameSound.play("wood_creak")
        GameHaptics.play("hit")
        nudged(dx, dy)
        return true
    }

    function spawn(pos, vel, kind) {
        const ball = ballComponent.createObject(root, {
            "position": pos,
            "kind": kind === undefined ? "main" : kind
        })
        if (vel !== undefined)
            ball.velocity = vel
        balls = balls.concat([ball])
        return ball
    }

    function place(ball, pos, vel) {
        ball.position = pos
        ball.velocity = vel === undefined ? Qt.vector2d(0, 0) : vel
        ball.angularVelocity = 0
        ball.stillMs = 0
        placed(ball)
    }

    function carry(ball, path) {
        if (!ball || path.length === 0)
            return
        if (carried && carried !== ball)
            endCarry(false)
        ball.isBall = false
        ball.held = true
        ball.type = Body.Kinematic
        ball.velocity = Qt.vector2d(0, 0)
        carried = ball
        carryPath = path
        carryIndex = 0
        carryStamp = SimClock.now
        carryTimer.start()
    }

    function endCarry(finished) {
        carryTimer.stop()
        const ball = carried
        carried = null
        carryPath = []
        if (!ball)
            return
        ball.type = Body.Dynamic
        ball.isBall = true
        ball.held = false
        ball.stillMs = 0
        if (finished) {
            ball.velocity = Qt.vector2d(0, carryBoost)
            carryFinished(ball)
        }
    }

    function advanceCarry() {
        const ball = carried
        if (!ball)
            return
        const now = SimClock.now
        const dt = Math.min(0.05, (now - carryStamp) / 1000)
        carryStamp = now
        let remaining = carrySpeed * dt
        let x = ball.position.x
        let y = ball.position.y
        while (remaining > 0 && carryIndex < carryPath.length) {
            const target = carryPath[carryIndex]
            const dx = target.x - x
            const dy = target.y - y
            const distance = Math.sqrt(dx * dx + dy * dy)
            if (distance <= remaining) {
                x = target.x
                y = target.y
                remaining -= distance
                carryIndex += 1
            } else {
                x += dx / distance * remaining
                y += dy / distance * remaining
                remaining = 0
            }
        }
        ball.position = Qt.vector2d(x, y)
        if (carryIndex >= carryPath.length)
            endCarry(true)
    }

    function remove(ball) {
        if (!ball)
            return
        if (ball === carried)
            endCarry(false)
        balls = balls.filter(entry => entry !== ball)
        ball.destroy()
    }

    function removeAllExcept(keep) {
        if (carried && carried !== keep)
            endCarry(false)
        for (const ball of balls)
            if (ball !== keep)
                ball.destroy()
        balls = keep ? [keep] : []
    }

    function clear() {
        removeAllExcept(null)
    }

    function inLane(ball) {
        return plunger !== null && ball.position.x > 210 && ball.position.y < 280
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

    SimTimer {
        id: carryTimer
        interval: 16
        repeat: true
        onTriggered: root.advanceCarry()
    }

    SimTimer {
        interval: 50
        repeat: true
        running: root.watching && root.balls.length > 0
        onTriggered: {
            for (const ball of root.balls) {
                const p = ball.position
                if (Math.abs(p.x) > 240 || p.y > root.highY || p.y < root.lowY) {
                    root.escaped(ball)
                    return
                }
            }
        }
    }

    SimTimer {
        interval: 250
        repeat: true
        running: root.watching && root.balls.length > 0
        onTriggered: {
            for (const ball of root.balls) {
                const v = ball.velocity
                const onPiston = root.plunger !== null && root.inLane(ball)
                    && ball.position.y < root.plunger.position.y + 30
                if (onPiston || ball.held || v.x * v.x + v.y * v.y > root.stillSpeedSquared) {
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

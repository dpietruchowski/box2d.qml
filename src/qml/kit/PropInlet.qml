import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: inlet

    property vector2d position: Qt.vector2d(0, 0)
    property real angle: 0
    property real artWidth: 64
    property real artHeight: 64
    property var art: []
    property var stageAt: []
    property var parts: []
    property var closedParts: []
    property real friction: 0.2
    property real restitution: 0.45
    property real kickSpeed: 0
    property real minHitSpeed: 60
    property int cooldownMs: 150
    property string questId
    property string counter
    property int needed: 1
    property int external: -1
    property bool active: true
    property vector2d mouth: Qt.vector2d(0, 0)
    property real mouthRadius: 14
    property int holdMs: 900
    property bool holdWhile: false
    property vector2d ejectVelocity: Qt.vector2d(0, 800)
    property bool keep: false
    property int capacity: 2
    property var servePoint: null
    property int pullMs: 120
    property int fadeMs: 120
    property int releaseMs: 250
    property int score: 0
    property bool showLamps: true
    property var lamps: []
    property string lampLayout: "row"
    property vector2d lampCentre: Qt.vector2d(0, -artHeight / 2 - 14)
    property real lampSize: 14
    property real lampSpacing: 18
    property real lampRadius: artHeight / 2 + 18
    property real lampSpan: 110
    property color lightColor: Theme.amber
    property string enterSound: "metal_ding"
    property string stageSound: "wood_creak"
    property string knockSound: "hit"
    property real shakeDistance: 3
    property var floor: null
    property var balls: null
    property int hits: 0
    property int storedCount: 0

    readonly property int progress: {
        Quest.revision
        if (external >= 0)
            return Math.min(external, needed)
        return Math.min(counter ? Quest.count(counter) : hits, needed)
    }
    readonly property bool complete: progress >= needed
    readonly property int stage: {
        let n = 0
        for (const at of stageAt)
            if (progress >= at)
                n += 1
        return Math.min(n, art.length - 1)
    }
    readonly property vector2d mouthPosition: position.plus(Kit.rotate(mouth.x, mouth.y, angle))
    readonly property vector2d worldPosition: mouthBody.worldPosition
    readonly property bool holding: _captured !== null
    readonly property bool releasing: releaseTimer.running
    readonly property bool plugged: !active && _captured === null && _clearing.length === 0
    readonly property var lampPoints: lampRow.points
    readonly property alias artItem: artView
    readonly property bool carriesSymbol: true
    readonly property real symbolClearance: Math.max(Math.abs(artWidth / 2 * Math.sin(angle)) + Math.abs(artHeight / 2 * Math.cos(angle)),
                                                     lampRow.reach) + 4

    property var _captured: null
    property bool _inside: false
    property bool _waiting: false
    property vector2d _pullFrom: Qt.vector2d(0, 0)
    property vector2d _pinned: Qt.vector2d(0, 0)
    property real _pullStamp: 0
    property int _pending: 0
    property int _releasing: 0
    property var _clearing: []

    signal entered(int progress)
    signal ejected()
    signal stored(int count)
    signal released()
    signal stageReached(int stage)
    signal completed()
    signal blocked(vector2d at)
    signal knocked(vector2d at)

    function play(name) {
        if (name)
            GameSound.play(name)
    }

    function manager() {
        return balls ? balls : Kit.ballsOf(inlet)
    }

    function contact(part, ball, plug) {
        if (!Kit.isBall(ball) || Kit.speed(ball) < minHitSpeed)
            return
        const d = ball.worldPosition.minus(part.worldPosition)
        const len = d.length()
        if (kickSpeed > 0 && len > 0)
            Kit.kickOut(ball, d.x / len, d.y / len, kickSpeed)
        strike(position.plus(d), plug)
    }

    function strike(at, plug) {
        if (cooldown.running)
            return
        cooldown.restart()
        artView.hit(at)
        GameHaptics.play("hit")
        play(knockSound)
        if (plug)
            blocked(at)
        else if (!active)
            knocked(at)
    }

    function capture(ball) {
        if (!active || _captured || rearm.running || !Kit.isBall(ball) || ball.held)
            return
        _captured = ball
        _inside = false
        _waiting = false
        ball.held = true
        ball.velocity = Qt.vector2d(0, 0)
        ball.fixtures[0].collidesWith = 0
        _pullFrom = ball.position
        _pinned = ball.position
        _pullStamp = SimClock.now
    }

    function track() {
        const ball = _captured
        if (!ball)
            return
        const gap = ball.position.minus(_pinned)
        if (gap.length() > mouthRadius + 24) {
            release()
            return
        }
        const t = pullMs > 0 ? Math.min(1, (SimClock.now - _pullStamp) / pullMs) : 1
        const e = 1 - (1 - t) * (1 - t)
        const here = worldPosition
        _pinned = Qt.vector2d(_pullFrom.x + (here.x - _pullFrom.x) * e, _pullFrom.y + (here.y - _pullFrom.y) * e)
        ball.position = _pinned
        ball.velocity = Qt.vector2d(0, 0)
        ball.opacity = 1 - e
        if (t >= 1 && !_inside) {
            _inside = true
            enter(ball)
        }
    }

    function enter(ball) {
        const before = stage
        const wasComplete = complete
        if (external < 0 && !complete) {
            if (counter)
                Quest.add(counter, 1, needed)
            else
                hits += 1
        }
        artView.glow()
        play(stage !== before ? stageSound : enterSound)
        GameHaptics.play("hit")
        const f = Kit.floorOf(inlet)
        if (f && score > 0)
            f.points(score, position)
        Kit.report(inlet)
        entered(progress)
        if (stage !== before)
            stageReached(stage)
        if (complete && !wasComplete)
            completed()
        if (keep)
            store(ball)
        else if (ball && ball === _captured)
            holdTimer.restart()
    }

    function store(ball) {
        storedCount += 1
        const full = storedCount >= capacity
        const live = ball && ball === _captured
        const m = live || full ? manager() : null
        if (live && !full) {
            if (m) {
                _captured = null
                _inside = false
                m.remove(ball)
                _pending += 1
                serve(m)
            } else {
                holdTimer.restart()
            }
        }
        stored(storedCount)
        if (full) {
            storedCount = 0
            _releasing = m ? _pending : 0
            _pending = 0
            if (live)
                eject()
            if (_releasing <= 0) {
                released()
                return
            }
            if (!live)
                releaseOne()
            if (_releasing > 0)
                releaseTimer.restart()
        }
    }

    function serve(m) {
        const offset = Kit.physicsOffset(inlet)
        const f = Kit.floorOf(inlet)
        const frame = f ? f.frame : null
        let point = servePoint
        let velocity = Qt.vector2d(0, 0)
        if (!point && frame) {
            point = frame.plunger ? frame.launchPoint : frame.hatchDrop
            if (!frame.plunger)
                velocity = Qt.vector2d(0, -150)
        }
        if (!point) {
            point = mouthPosition
            velocity = ejectVelocity
        }
        m.spawn(Qt.vector2d(point.x + offset.x, point.y + offset.y), velocity)
    }

    function releaseOne() {
        const m = manager()
        if (m && _releasing > 0) {
            const ball = m.spawn(worldPosition, ejectVelocity)
            ball.fixtures[0].collidesWith = 0
            ball.opacity = 0
            appear(ball)
            _releasing -= 1
        }
        if (_releasing <= 0) {
            releaseTimer.stop()
            released()
        }
    }

    function appear(ball) {
        _clearing = _clearing.concat([{ ball: ball, stamp: SimClock.now }])
        if (fade.running && fade.target && fade.target !== ball)
            fade.target.opacity = 1
        fade.stop()
        fade.target = ball
        fade.restart()
    }

    function clearBalls() {
        const now = SimClock.now
        const here = worldPosition.minus(mouthPosition).plus(position)
        const reach = Math.max(artWidth, artHeight) / 2 + 12
        const left = []
        for (const entry of _clearing) {
            const ball = entry.ball
            if (!ball || ball.fixtures === undefined)
                continue
            const gap = ball.position.minus(here)
            if (gap.length() > reach || now - entry.stamp > 400)
                ball.fixtures[0].collidesWith = -1
            else
                left.push(entry)
        }
        _clearing = left
    }

    function eject() {
        const ball = _captured
        _captured = null
        _waiting = false
        _inside = false
        holdTimer.stop()
        if (ball) {
            ball.held = false
            ball.velocity = ejectVelocity
            appear(ball)
        }
        ejected()
        rearm.restart()
    }

    function release() {
        const ball = _captured
        _captured = null
        _waiting = false
        _inside = false
        holdTimer.stop()
        if (ball) {
            ball.held = false
            ball.opacity = 1
            ball.fixtures[0].collidesWith = -1
        }
    }

    function simulateHit() {
        if (!active) {
            blocked(mouthPosition)
            return
        }
        enter(null)
    }

    Component.onCompleted: Kit.enroll(inlet)
    Component.onDestruction: {
        release()
        for (const entry of _clearing) {
            if (entry.ball && entry.ball.fixtures !== undefined) {
                entry.ball.fixtures[0].collidesWith = -1
                entry.ball.opacity = 1
            }
        }
    }

    onHoldWhileChanged: {
        if (!holdWhile && _waiting)
            eject()
    }

    PropLamps {
        id: lampRow
        shown: inlet.showLamps
        position: inlet.position
        needed: inlet.needed
        progress: inlet.progress
        lamps: inlet.lamps
        layout: inlet.lampLayout
        centre: inlet.lampCentre
        size: inlet.lampSize
        spacing: inlet.lampSpacing
        radius: inlet.lampRadius
        span: inlet.lampSpan
        lightColor: inlet.lightColor
    }

    PropArt {
        id: artView
        position: inlet.position
        angle: inlet.angle
        artWidth: inlet.artWidth
        artHeight: inlet.artHeight
        image: inlet.stage >= 0 ? inlet.art[inlet.stage] : ""
        lightColor: inlet.lightColor
        shakeDistance: inlet.shakeDistance
    }

    Repeater {
        model: inlet.parts

        Body {
            id: part

            required property var modelData

            type: Body.Static
            position: inlet.position
            angle: inlet.angle

            fixtures: [
                Fixture {
                    friction: inlet.friction
                    restitution: inlet.restitution
                    shape: PolygonShape {
                        vertices: part.modelData.points.map(p => Qt.point(p[0], p[1]))
                        radius: part.modelData.radius || 0
                        fillColor: Theme.clear
                        strokeColor: Theme.showColliders ? "#ff00ff" : Theme.clear
                        strokeWidth: 1
                    }
                }
            ]

            onBeginContact: (own, other) => inlet.contact(part, other.body, false)
        }
    }

    Repeater {
        model: inlet.closedParts

        Body {
            id: plug

            required property var modelData

            type: Body.Static
            position: inlet.position
            angle: inlet.angle

            fixtures: [
                Fixture {
                    friction: inlet.friction
                    restitution: inlet.restitution
                    collidesWith: inlet.plugged ? -1 : 0
                    shape: PolygonShape {
                        vertices: plug.modelData.points.map(p => Qt.point(p[0], p[1]))
                        radius: plug.modelData.radius || 0
                        fillColor: Theme.clear
                        strokeColor: Theme.showColliders && inlet.plugged ? "#ffaa00" : Theme.clear
                        strokeWidth: 1
                    }
                }
            ]

            onBeginContact: (own, other) => inlet.contact(plug, other.body, true)
        }
    }

    Body {
        id: mouthBody

        type: Body.Static
        position: inlet.mouthPosition

        fixtures: [
            Fixture {
                sensor: true
                collidesWith: inlet.active ? -1 : 0
                shape: CircleShape {
                    radius: inlet.mouthRadius
                    fillColor: Theme.clear
                    strokeColor: Theme.showColliders ? "#00ffff" : Theme.clear
                    strokeWidth: 1
                }
            }
        ]

        onBeginContact: (own, other) => inlet.capture(other.body)
    }

    NumberAnimation {
        id: fade
        property: "opacity"
        from: 0
        to: 1
        duration: inlet.fadeMs
    }

    SimTimer {
        interval: 16
        repeat: true
        running: inlet._captured !== null
        onTriggered: inlet.track()
    }

    SimTimer {
        interval: 16
        repeat: true
        running: inlet._clearing.length > 0
        onTriggered: inlet.clearBalls()
    }

    SimTimer {
        id: holdTimer
        interval: inlet.holdMs
        onTriggered: {
            if (inlet.holdWhile && inlet._captured)
                inlet._waiting = true
            else
                inlet.eject()
        }
    }

    SimTimer {
        id: releaseTimer
        interval: inlet.releaseMs
        repeat: true
        onTriggered: inlet.releaseOne()
    }

    SimTimer { id: rearm; interval: 600 }
    SimTimer { id: cooldown; interval: inlet.cooldownMs }
}

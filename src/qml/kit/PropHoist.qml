import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: hoist

    property vector2d anchor: Qt.vector2d(0, 200)
    property vector2d pick: Qt.vector2d(0, 0)
    property var path: []
    property vector2d dropVelocity: Qt.vector2d(0, 0)
    property int travelMs: 1400
    property int pullMs: 120
    property real artWidth: 48
    property real artHeight: 48
    property var art: []
    property real mouthRadius: 16
    property string questId
    property string counter
    property int needed: 1
    property int external: -1
    property bool active: true
    property bool showLamps: true
    property var lamps: []
    property string lampLayout: "row"
    property vector2d lampCentre: Qt.vector2d(0, -artHeight / 2 - 14)
    property real lampSize: 14
    property real lampSpacing: 18
    property real lampRadius: artHeight / 2 + 18
    property real lampSpan: 110
    property color lightColor: Theme.amber
    property color ropeColor: Theme.paint
    property string pickSound: "wood_knock"
    property string dropSound: "wood_creak"
    property string knockSound: "hit"
    property var floor: null
    property int hits: 0
    property real travelled: 0

    readonly property int progress: {
        Quest.revision
        if (external >= 0)
            return Math.min(external, needed)
        return Math.min(counter ? Quest.count(counter) : hits, needed)
    }
    readonly property bool complete: progress >= needed
    readonly property var route: [pick].concat(path)
    readonly property real routeLength: {
        let total = 0
        for (let i = 1; i < route.length; ++i)
            total += route[i].minus(route[i - 1]).length()
        return total
    }
    readonly property vector2d basket: pointAlong(travelled)
    readonly property vector2d position: basket
    readonly property bool loaded: _carried !== null
    readonly property bool busy: _carried !== null || trip.running
    readonly property int stage: Math.min(loaded ? 1 : 0, art.length - 1)
    readonly property vector2d worldPosition: pickBody.worldPosition
    readonly property var lampPoints: lampRow.points
    readonly property alias artItem: artView
    readonly property bool carriesSymbol: true
    readonly property real symbolClearance: Math.max(artHeight / 2, lampRow.reach + pick.y - position.y) + 4

    property var _carried: null
    property bool _pulling: false
    property vector2d _pullFrom: Qt.vector2d(0, 0)
    property vector2d _pinned: Qt.vector2d(0, 0)
    property real _pullStamp: 0
    property var _clearing: []

    signal lifted(int progress)
    signal completed()
    signal stageReached(int stage)
    signal blocked(vector2d at)

    function play(name) {
        if (name)
            GameSound.play(name)
    }

    function pointAlong(distance) {
        let left = distance
        for (let i = 1; i < route.length; ++i) {
            const a = route[i - 1]
            const b = route[i]
            const piece = b.minus(a).length()
            if (left <= piece || i === route.length - 1) {
                const t = piece > 0 ? Math.min(1, left / piece) : 1
                return Qt.vector2d(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)
            }
            left -= piece
        }
        return pick
    }

    function offset() {
        return pickBody.worldPosition.minus(pick)
    }

    function capture(ball) {
        if (!Kit.isBall(ball) || ball.held || busy)
            return
        if (!active) {
            if (!cooldown.running) {
                cooldown.restart()
                artView.hit(ball.worldPosition.minus(offset()))
                play(knockSound)
                blocked(pick)
            }
            return
        }
        _carried = ball
        ball.held = true
        ball.velocity = Qt.vector2d(0, 0)
        ball.fixtures[0].collidesWith = 0
        _pullFrom = ball.position
        _pinned = ball.position
        _pullStamp = SimClock.now
        _pulling = true
        artView.glow()
        play(pickSound)
        GameHaptics.play("hit")
        stageReached(stage)
    }

    function track() {
        const ball = _carried
        if (!ball)
            return
        if (ball.position.minus(_pinned).length() > mouthRadius + 24) {
            release()
            return
        }
        const here = basket.plus(offset())
        if (_pulling) {
            const t = pullMs > 0 ? Math.min(1, (SimClock.now - _pullStamp) / pullMs) : 1
            const e = 1 - (1 - t) * (1 - t)
            _pinned = Qt.vector2d(_pullFrom.x + (here.x - _pullFrom.x) * e, _pullFrom.y + (here.y - _pullFrom.y) * e)
            ball.opacity = 1 - e
            if (t >= 1) {
                _pulling = false
                trip.goOut()
            }
        } else {
            _pinned = here
        }
        ball.position = _pinned
        ball.velocity = Qt.vector2d(0, 0)
    }

    function drop() {
        const ball = _carried
        _carried = null
        _pulling = false
        if (ball) {
            ball.held = false
            ball.position = basket.plus(offset())
            ball.velocity = dropVelocity
            ball.opacity = 1
            _clearing = _clearing.concat([{ ball: ball, stamp: SimClock.now }])
        }
        play(dropSound)
        count()
        stageReached(stage)
        trip.goBack()
    }

    function count() {
        const wasComplete = complete
        if (external < 0 && !complete) {
            if (counter)
                Quest.add(counter, 1, needed)
            else
                hits += 1
        }
        Kit.report(hoist)
        lifted(progress)
        if (complete && !wasComplete)
            completed()
    }

    function clearBalls() {
        const now = SimClock.now
        const left = []
        for (const entry of _clearing) {
            const ball = entry.ball
            if (!ball || ball.fixtures === undefined)
                continue
            if (now - entry.stamp > 250)
                ball.fixtures[0].collidesWith = -1
            else
                left.push(entry)
        }
        _clearing = left
    }

    function release() {
        const ball = _carried
        _carried = null
        _pulling = false
        if (ball) {
            ball.held = false
            ball.opacity = 1
            ball.fixtures[0].collidesWith = -1
        }
        if (travelled > 0)
            trip.goBack()
    }

    function simulateHit() {
        if (!active) {
            blocked(pick)
            return
        }
        count()
    }

    Component.onCompleted: Kit.enroll(hoist)
    Component.onDestruction: {
        release()
        for (const entry of _clearing)
            if (entry.ball && entry.ball.fixtures !== undefined)
                entry.ball.fixtures[0].collidesWith = -1
    }

    Item {
        x: hoist.anchor.x
        y: hoist.anchor.y
        rotation: Math.atan2(hoist.basket.y - hoist.anchor.y, hoist.basket.x - hoist.anchor.x) * 180 / Math.PI

        Rectangle {
            y: -1
            width: hoist.basket.minus(hoist.anchor).length() - hoist.artHeight * 0.3
            height: 2
            radius: 1
            color: hoist.ropeColor
            opacity: 0.8
        }
    }

    Rectangle {
        x: hoist.anchor.x - width / 2
        y: hoist.anchor.y - height / 2
        width: 14
        height: 14
        radius: 7
        color: Theme.iron
        border.color: Theme.paint
        border.width: 1.5
    }

    PropLamps {
        id: lampRow
        shown: hoist.showLamps
        position: hoist.pick
        needed: hoist.needed
        progress: hoist.progress
        lamps: hoist.lamps
        layout: hoist.lampLayout
        centre: hoist.lampCentre
        size: hoist.lampSize
        spacing: hoist.lampSpacing
        radius: hoist.lampRadius
        span: hoist.lampSpan
        lightColor: hoist.lightColor
    }

    PropArt {
        id: artView
        position: hoist.basket
        artWidth: hoist.artWidth
        artHeight: hoist.artHeight
        image: hoist.stage >= 0 ? hoist.art[hoist.stage] : ""
        lightColor: hoist.lightColor
    }

    Body {
        id: pickBody

        type: Body.Static
        position: hoist.pick

        fixtures: [
            Fixture {
                sensor: true
                collidesWith: hoist.busy ? 0 : -1
                shape: CircleShape {
                    radius: hoist.mouthRadius
                    fillColor: Theme.clear
                    strokeColor: Theme.showColliders ? "#00ffff" : Theme.clear
                    strokeWidth: 1
                }
            }
        ]

        onBeginContact: (own, other) => hoist.capture(other.body)
    }

    SimTimer {
        id: trip

        property bool outward: false
        property real from: 0
        property real to: 0
        property real duration: 0
        property real stamp: 0

        function go(target, ms, out) {
            outward = out
            from = hoist.travelled
            to = target
            duration = ms
            stamp = SimClock.now
            restart()
        }

        function goOut() {
            go(hoist.routeLength, hoist.travelMs, true)
        }

        function goBack() {
            go(0, hoist.routeLength > 0 ? hoist.travelMs * hoist.travelled / hoist.routeLength : 0, false)
        }

        interval: 16
        repeat: true
        onTriggered: {
            const t = duration > 0 ? Math.min(1, (SimClock.now - stamp) / duration) : 1
            hoist.travelled = from + (to - from) * (1 - Math.cos(Math.PI * t)) / 2
            if (t < 1)
                return
            stop()
            if (outward && hoist._carried)
                hoist.drop()
        }
    }

    SimTimer {
        interval: 16
        repeat: true
        running: hoist._carried !== null
        onTriggered: hoist.track()
    }

    SimTimer {
        interval: 16
        repeat: true
        running: hoist._clearing.length > 0
        onTriggered: hoist.clearBalls()
    }

    SimTimer { id: cooldown; interval: 400 }
}

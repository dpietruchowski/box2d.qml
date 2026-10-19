import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: slide

    property vector2d from: Qt.vector2d(-100, 0)
    property vector2d to: Qt.vector2d(100, 0)
    property int steps: 5
    property int stepMs: 350
    property real angle: 0
    property real artWidth: 48
    property real artHeight: 48
    property var art: []
    property var stageAt: []
    property var parts: []
    property real friction: 0.2
    property real restitution: 0.45
    property real kickSpeed: 0
    property real minHitSpeed: 60
    property int cooldownMs: 150
    property string questId
    property string counter
    property int external: -1
    property bool active: true
    property bool rail: true
    property real railGap: 10
    property bool showLamps: true
    property var lamps: []
    property string lampLayout: "row"
    property vector2d lampCentre: Qt.vector2d(0, -artHeight / 2 - 14)
    property real lampSize: 14
    property real lampSpacing: 18
    property real lampRadius: artHeight / 2 + 18
    property real lampSpan: 110
    property color lightColor: Theme.amber
    property string hitSound: "wood_knock"
    property string stageSound: "wood_creak"
    property string endSound: "wood_break"
    property string knockSound: "hit"
    property real shakeDistance: 3
    property var floor: null
    property int hits: 0
    property real place: 0

    readonly property int needed: steps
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
    property var lead: null
    readonly property vector2d position: lead ? lead.position : pointAt(place)
    readonly property vector2d middle: Qt.vector2d((from.x + to.x) / 2, (from.y + to.y) / 2)
    readonly property bool moving: travel.running
    readonly property var lampPoints: lampRow.points
    readonly property alias artItem: artView
    readonly property bool carriesSymbol: true
    readonly property real symbolClearance: Math.max(Math.abs(artWidth / 2 * Math.sin(angle)) + Math.abs(artHeight / 2 * Math.cos(angle)),
                                                     lampRow.reach + middle.y - position.y) + 4

    signal struck(int progress, vector2d at)
    signal stageReached(int stage)
    signal completed()
    signal knocked(vector2d at)
    signal blocked(vector2d at)

    function play(name) {
        if (name)
            GameSound.play(name)
    }

    function pointAt(t) {
        const f = steps > 0 ? t / steps : 0
        return Qt.vector2d(from.x + (to.x - from.x) * f, from.y + (to.y - from.y) * f)
    }

    function moveTo(t) {
        travel.from = place
        travel.to = t
        travel.stamp = SimClock.now
        travel.restart()
    }

    function snap() {
        travel.stop()
        place = progress
        for (let i = 0; i < partRepeater.count; ++i) {
            const part = partRepeater.itemAt(i)
            if (!part)
                continue
            part.position = pointAt(place)
            part.velocity = Qt.vector2d(0, 0)
        }
    }

    function advance(dt) {
        const world = Kit.worldOf(slide)
        const halted = world && !world.running
        const target = pointAt(place)
        for (let i = 0; i < partRepeater.count; ++i) {
            const part = partRepeater.itemAt(i)
            if (!part)
                continue
            const dx = target.x - part.position.x
            const dy = target.y - part.position.y
            part.velocity = halted || dx * dx + dy * dy < 0.01 ? Qt.vector2d(0, 0) : Qt.vector2d(dx / dt, dy / dt)
        }
    }

    function contact(part, ball) {
        if (!Kit.isBall(ball) || Kit.speed(ball) < minHitSpeed)
            return
        const d = ball.worldPosition.minus(part.worldPosition)
        const len = d.length()
        if (kickSpeed > 0 && len > 0)
            Kit.kickOut(ball, d.x / len, d.y / len, kickSpeed)
        strike(position.plus(d))
    }

    function strike(at) {
        if (cooldown.running)
            return
        cooldown.restart()
        artView.hit(at)
        GameHaptics.play("hit")
        if (!active) {
            play(knockSound)
            blocked(at)
            return
        }
        if (complete && external < 0) {
            play(knockSound)
            Kit.report(slide)
            knocked(at)
            return
        }
        const before = stage
        const wasComplete = complete
        if (external < 0) {
            if (counter)
                Quest.add(counter, 1, needed)
            else
                hits += 1
        }
        Kit.report(slide)
        struck(progress, at)
        if (complete && !wasComplete)
            play(endSound)
        else
            play(stage !== before ? stageSound : hitSound)
        if (stage !== before)
            stageReached(stage)
        if (complete && !wasComplete)
            completed()
    }

    function simulateHit() {
        cooldown.stop()
        strike(Qt.vector2d(position.x, position.y - artHeight / 2))
    }

    Component.onCompleted: {
        Kit.enroll(slide)
        snap()
    }

    onProgressChanged: {
        if (Math.abs(progress - (travel.running ? travel.to : place)) > 0.001)
            moveTo(progress)
    }

    Item {
        visible: slide.rail
        x: slide.from.x
        y: slide.from.y
        rotation: Math.atan2(slide.to.y - slide.from.y, slide.to.x - slide.from.x) * 180 / Math.PI

        Repeater {
            model: [-1, 1]

            Rectangle {
                required property int modelData
                x: -slide.artWidth * 0.2
                y: modelData * slide.railGap - height / 2
                width: slide.to.minus(slide.from).length() + slide.artWidth * 0.4
                height: 2
                radius: 1
                color: Theme.iron
            }
        }
    }

    PropLamps {
        id: lampRow
        shown: slide.showLamps
        position: slide.middle
        needed: slide.needed
        progress: slide.progress
        lamps: slide.lamps
        layout: slide.lampLayout
        centre: slide.lampCentre
        size: slide.lampSize
        spacing: slide.lampSpacing
        radius: slide.lampRadius
        span: slide.lampSpan
        lightColor: slide.lightColor
    }

    PropArt {
        id: artView
        position: slide.position
        angle: slide.angle
        artWidth: slide.artWidth
        artHeight: slide.artHeight
        image: slide.stage >= 0 ? slide.art[slide.stage] : ""
        lightColor: slide.lightColor
        shakeDistance: slide.shakeDistance
    }

    Repeater {
        id: partRepeater

        model: slide.parts

        onItemAdded: (index, item) => {
            item.position = slide.pointAt(slide.place)
            if (index === 0)
                slide.lead = item
        }

        Body {
            id: part

            required property var modelData

            type: Body.Kinematic
            angle: slide.angle

            fixtures: [
                Fixture {
                    friction: slide.friction
                    restitution: slide.restitution
                    shape: PolygonShape {
                        vertices: part.modelData.points.map(p => Qt.point(p[0], p[1]))
                        radius: part.modelData.radius || 0
                        fillColor: Theme.clear
                        strokeColor: Theme.showColliders ? "#ff00ff" : Theme.clear
                        strokeWidth: 1
                    }
                }
            ]

            onBeginContact: (own, other) => slide.contact(part, other.body)
        }
    }

    SimTimer {
        id: travel

        property real from: 0
        property real to: 0
        property real stamp: 0

        interval: 16
        repeat: true
        onTriggered: {
            const t = slide.stepMs > 0 ? Math.min(1, (SimClock.now - stamp) / slide.stepMs) : 1
            const e = 1 - Math.pow(1 - t, 3)
            slide.place = from + (to - from) * e
            if (t >= 1)
                stop()
        }
    }

    SimTimer {
        interval: 16
        repeat: true
        running: true
        onTriggered: slide.advance(interval / 1000)
    }

    SimTimer {
        id: cooldown
        interval: slide.cooldownMs
    }
}

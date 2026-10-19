import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: prop

    property vector2d position: Qt.vector2d(0, 0)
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
    property int needed: 1
    property bool breaks: true
    property bool vanishes: false
    property bool active: true
    property int external: -1
    property string mode: "count"
    property bool on: false
    property bool present: true
    property real swing: 0
    property vector2d pivot: Qt.vector2d(0, 0)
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
    property string breakSound: "wood_break"
    property string knockSound: "hit"
    property int debrisCount: 8
    property color debrisColor: Theme.wood
    property real shakeDistance: 3
    property var floor: null
    property int hits: 0

    readonly property bool toggle: mode === "toggle"
    readonly property int progress: {
        Quest.revision
        if (external >= 0)
            return Math.min(external, needed)
        return Math.min(counter ? Quest.count(counter) : hits, needed)
    }
    readonly property bool complete: !toggle && progress >= needed
    readonly property bool solid: present && !(breaks && complete)
    readonly property bool gone: vanishes && breaks && complete
    readonly property int stage: {
        if (toggle)
            return Math.min(on ? 1 : 0, art.length - 1)
        let n = 0
        for (const at of stageAt)
            if (progress >= at)
                n += 1
        return Math.min(n, art.length - 1)
    }
    readonly property var lampPoints: lampRow.points
    readonly property alias artItem: artView
    readonly property bool carriesSymbol: true
    readonly property real symbolClearance: Math.max(Math.abs(artWidth / 2 * Math.sin(angle)) + Math.abs(artHeight / 2 * Math.cos(angle)),
                                                     lampRow.reach) + 4

    signal struck(int progress, vector2d at)
    signal stageReached(int stage)
    signal completed()
    signal knocked(vector2d at)
    signal blocked(vector2d at)
    signal toggled(bool on)

    function play(name) {
        if (name)
            GameSound.play(name)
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
        const before = stage
        if (toggle) {
            on = !on
            play(hitSound)
            Kit.report(prop)
            toggled(on)
            if (stage !== before)
                stageReached(stage)
            return
        }
        if (external >= 0) {
            const wasComplete = complete
            play(hitSound)
            Kit.report(prop)
            struck(progress, at)
            if (stage !== before)
                stageReached(stage)
            if (complete && !wasComplete)
                completed()
            return
        }
        if (complete) {
            play(knockSound)
            Kit.report(prop)
            knocked(at)
            return
        }
        if (counter)
            Quest.add(counter, 1, needed)
        else
            hits += 1
        Kit.report(prop)
        if (complete) {
            play(breakSound)
            if (breaks)
                debris.burst()
        } else {
            play(stage !== before ? stageSound : hitSound)
        }
        struck(progress, at)
        if (stage !== before)
            stageReached(stage)
        if (complete)
            completed()
    }

    function shake(at) {
        artView.hit(at)
    }

    function simulateHit() {
        cooldown.stop()
        strike(Qt.vector2d(position.x, position.y - artHeight / 2))
    }

    Component.onCompleted: Kit.enroll(prop)

    PropLamps {
        id: lampRow
        shown: prop.showLamps && !prop.gone
        position: prop.position
        needed: prop.needed
        progress: prop.progress
        lamps: prop.lamps
        layout: prop.lampLayout
        centre: prop.lampCentre
        size: prop.lampSize
        spacing: prop.lampSpacing
        radius: prop.lampRadius
        span: prop.lampSpan
        lightColor: prop.lightColor
    }

    PropArt {
        id: artView
        position: prop.position
        angle: prop.angle
        artWidth: prop.artWidth
        artHeight: prop.artHeight
        image: prop.stage >= 0 ? prop.art[prop.stage] : ""
        lightColor: prop.lightColor
        shakeDistance: prop.shakeDistance
        swing: prop.swing
        pivot: prop.pivot
        opacity: prop.gone ? 0 : prop.present ? 1 : 0.22

        Behavior on opacity {
            NumberAnimation { duration: prop.gone ? 450 : 250 }
        }
    }

    Repeater {
        model: prop.parts

        Body {
            id: part

            required property var modelData

            type: Body.Static
            position: prop.position
            angle: prop.angle
            visible: prop.solid

            fixtures: [
                Fixture {
                    friction: prop.friction
                    restitution: prop.restitution
                    collidesWith: prop.solid ? -1 : 0
                    shape: PolygonShape {
                        vertices: part.modelData.points.map(p => Qt.point(p[0], p[1]))
                        radius: part.modelData.radius || 0
                        fillColor: Theme.clear
                        strokeColor: Theme.showColliders ? "#ff00ff" : Theme.clear
                        strokeWidth: 1
                    }
                }
            ]

            onBeginContact: (own, other) => prop.contact(part, other.body)
        }
    }

    Item {
        id: debris

        property bool flying: false

        function burst() {
            flying = false
            flying = true
            landed.restart()
        }

        Repeater {
            model: debris.flying ? prop.debrisCount : 0

            Rectangle {
                id: piece

                required property int index
                readonly property real angle: index / prop.debrisCount * 2 * Math.PI + (index % 3) * 0.35
                readonly property real reach: Math.max(prop.artWidth, prop.artHeight) * (0.7 + (index % 4) * 0.15)
                property real t: 0

                width: 4
                height: 11
                radius: 1.5
                color: prop.debrisColor
                border.color: Theme.backdrop
                border.width: 0.8
                x: prop.position.x + Math.cos(angle) * reach * t - width / 2
                y: prop.position.y + Math.sin(angle) * reach * t - height / 2
                rotation: (index % 2 ? 1 : -1) * 260 * t + index * 40
                opacity: 1 - t * t

                NumberAnimation on t { from: 0; to: 1; duration: 650; easing.type: Easing.OutCubic }
            }
        }

        SimTimer {
            id: landed
            interval: 700
            onTriggered: debris.flying = false
        }
    }

    SimTimer {
        id: cooldown
        interval: prop.cooldownMs
    }
}

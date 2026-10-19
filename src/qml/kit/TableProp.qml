import QtQuick
import QtQuick.Window
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: prop

    property vector2d position: Qt.vector2d(0, 0)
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

    readonly property int progress: {
        Quest.revision
        return Math.min(counter ? Quest.count(counter) : hits, needed)
    }
    readonly property bool complete: progress >= needed
    readonly property bool solid: !(breaks && complete)
    readonly property int stage: {
        let n = 0
        for (const at of stageAt)
            if (progress >= at)
                n += 1
        return Math.min(n, art.length - 1)
    }
    readonly property var lampPoints: layoutLamps()
    readonly property alias artItem: artBox

    signal struck(int progress, vector2d at)
    signal stageReached(int stage)
    signal completed()
    signal knocked(vector2d at)

    function layoutLamps() {
        const n = lamps.length > 0 ? lamps.length : (needed > 1 ? needed : 0)
        const points = []
        for (let i = 0; i < n; ++i) {
            const symbol = lamps.length > 0 ? lamps[i] : ""
            if (lampLayout === "arc") {
                const a = (-90 - lampSpan / 2 + lampSpan * i / Math.max(1, n - 1)) * Math.PI / 180
                points.push({ x: position.x + Math.cos(a) * lampRadius, y: position.y + Math.sin(a) * lampRadius, symbol: symbol })
            } else {
                points.push({ x: position.x + lampCentre.x + (i - (n - 1) / 2) * lampSpacing, y: position.y + lampCentre.y, symbol: symbol })
            }
        }
        return points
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
        shake(at)
        GameHaptics.play("hit")
        if (complete) {
            GameSound.play(knockSound)
            Kit.report(prop)
            knocked(at)
            return
        }
        const before = stage
        if (counter)
            Quest.add(counter, 1, needed)
        else
            hits += 1
        Kit.report(prop)
        if (complete) {
            GameSound.play(breakSound)
            if (breaks)
                debris.burst()
        } else {
            GameSound.play(stage !== before ? stageSound : hitSound)
        }
        struck(progress, at)
        if (stage !== before)
            stageReached(stage)
        if (complete)
            completed()
    }

    function shake(at) {
        const d = position.minus(at)
        const len = d.length()
        nudge.x = len > 0 ? d.x / len * shakeDistance : 0
        nudge.y = len > 0 ? d.y / len * shakeDistance : 0
        hitAnimation.restart()
    }

    function simulateHit() {
        cooldown.stop()
        strike(Qt.vector2d(position.x, position.y - artHeight / 2))
    }

    Component.onCompleted: Kit.enroll(prop)

    Repeater {
        model: prop.lampPoints

        Item {
            id: lamp

            required property var modelData
            required property int index
            readonly property bool lit: index < prop.progress

            x: modelData.x
            y: modelData.y

            onLitChanged: if (lit) pop.restart()

            Insert {
                visible: lamp.modelData.symbol !== ""
                symbol: lamp.modelData.symbol
                size: prop.lampSize
                cx: 0
                cy: 0
                insertState: lamp.lit ? "lit" : "off"
                lightColor: prop.lightColor
            }

            Rectangle {
                visible: lamp.modelData.symbol === ""
                x: -prop.lampSize / 2
                y: -prop.lampSize / 2
                width: prop.lampSize
                height: width
                radius: width / 2
                color: lamp.lit ? prop.lightColor : Theme.iron
                border.color: Theme.paint
                border.width: 1
            }

            SequentialAnimation {
                id: pop
                NumberAnimation { target: lamp; property: "scale"; to: 1.5; duration: 70 }
                NumberAnimation { target: lamp; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutBack }
            }
        }
    }

    Item {
        id: artBox

        x: prop.position.x - prop.artWidth / 2
        y: prop.position.y - prop.artHeight / 2
        width: prop.artWidth
        height: prop.artHeight
        transform: Translate { id: nudge }

        Image {
            id: artImage
            anchors.fill: parent
            visible: prop.stage >= 0
            source: prop.stage >= 0 ? "qrc:/art/" + prop.art[prop.stage] + ".svg" : ""
            sourceSize: Qt.size(Math.ceil(prop.artWidth * Theme.tableScale * Screen.devicePixelRatio),
                                Math.ceil(prop.artHeight * Theme.tableScale * Screen.devicePixelRatio))
            smooth: true
            asynchronous: false
            transform: Scale { yScale: -1; origin.y: artImage.height / 2 }
        }

        LightPool {
            id: flash
            x: prop.artWidth / 2 - radius
            y: prop.artHeight / 2 - radius
            radius: Math.max(prop.artWidth, prop.artHeight) * 0.75
            color: prop.lightColor
            strength: 0.6
            opacity: 0
            visible: opacity > 0
        }
    }

    Repeater {
        model: prop.parts

        Body {
            id: part

            required property var modelData

            type: Body.Static
            position: prop.position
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

    ParallelAnimation {
        id: hitAnimation

        SequentialAnimation {
            NumberAnimation { target: flash; property: "opacity"; to: 0.9; duration: 40 }
            NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 280; easing.type: Easing.OutQuad }
        }
        SequentialAnimation {
            NumberAnimation { target: artBox; property: "scale"; to: 1.07; duration: 50 }
            NumberAnimation { target: artBox; property: "scale"; to: 1; duration: 240; easing.type: Easing.OutBack }
        }
        NumberAnimation { target: nudge; properties: "x,y"; to: 0; duration: 360; easing.type: Easing.OutElastic }
    }
}

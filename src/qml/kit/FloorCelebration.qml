import QtQuick
import "../game"

Item {
    id: root

    property Item scope: null
    property rect field: Qt.rect(Theme.fieldLeft, Theme.fieldBottom, Theme.fieldWidth, Theme.fieldHeight)
    property real sweepSpeed: 1.3
    property real sweepReach: 1150
    property int sequenceSpanMs: 1500
    property int sequenceStepMs: 90

    function inserts() {
        const found = []
        const visit = item => {
            const children = item.children
            if (!children)
                return
            for (let i = 0; i < children.length; ++i) {
                const child = children[i]
                if (!child || child === root || child.visible === false)
                    continue
                if (child.box !== undefined && typeof child.glow === "function") {
                    if (child.image)
                        found.push(child)
                    continue
                }
                if (child.paintOpacity !== undefined && child.insertState !== undefined && child.symbol)
                    found.push(child)
                visit(child)
            }
        }
        if (scope)
            visit(scope)
        return found
    }

    function prepare() {
        const targets = inserts()
        for (const wave of [stairsWave, sequence, finale]) {
            wave.targets = targets
            wave.prepare()
        }
    }

    function stairs(origin) {
        sweep.color = Theme.stairs
        sweep.origin = origin
        sweepRun.restart()
        stairsWave.origin = origin
        stairsWave.targets = inserts()
        stairsWave.play()
    }

    function done(lamp) {
        const targets = inserts()
        sequence.origin = lamp
        sequence.targets = targets
        sequence.stepMs = Math.min(sequenceStepMs, Math.round(sequenceSpanMs / Math.max(1, targets.length)))
        sequence.play()
        finale.origin = lamp
        finale.targets = targets
        burst.origin = lamp
        burstRun.restart()
    }

    Timer {
        interval: 0
        running: true
        onTriggered: root.prepare()
    }

    Item {
        x: root.field.x
        y: root.field.y
        width: root.field.width
        height: root.field.height
        clip: true

        Item {
            id: sweep

            property vector2d origin: Qt.vector2d(0, 0)
            property color color: Theme.stairs
            property real radius: 0

            x: origin.x - root.field.x
            y: origin.y - root.field.y
            visible: sweepRun.running

            LightPool {
                x: -radius
                y: -radius
                radius: Math.max(1, sweep.radius * 0.9)
                color: sweep.color
                strength: 0.35
            }

            Rectangle {
                x: -width / 2
                y: -height / 2
                width: sweep.radius * 2
                height: width
                radius: width / 2
                color: Theme.clear
                border.width: 26
                border.color: sweep.color
                opacity: 0.35
            }

            Rectangle {
                x: -width / 2
                y: -height / 2
                width: sweep.radius * 2
                height: width
                radius: width / 2
                color: Theme.clear
                border.width: 6
                border.color: Theme.paint
                opacity: 0.7
            }
        }

        Item {
            id: burst

            property vector2d origin: Qt.vector2d(0, 0)
            property real radius: 0

            x: origin.x - root.field.x
            y: origin.y - root.field.y
            visible: burstRun.running

            LightPool {
                x: -radius
                y: -radius
                radius: Math.max(1, burst.radius)
                color: Theme.amber
                strength: 0.6
            }
        }

        Rectangle {
            id: tint
            anchors.fill: parent
            color: Theme.amber
            opacity: 0
            visible: opacity > 0
        }
    }

    LightWave {
        id: stairsWave
        speed: root.sweepSpeed
        flashMs: 420
        flareScale: 1.1
    }

    LightWave {
        id: sequence
        flashMs: 460
        flareScale: 1.2
        onFinished: {
            finale.play()
            tintRun.restart()
        }
    }

    LightWave {
        id: finale
        durationMs: 0
        flashMs: 800
        flareScale: 1.6
    }

    ParallelAnimation {
        id: sweepRun
        NumberAnimation {
            target: sweep; property: "radius"; from: 0; to: root.sweepReach
            duration: Math.round(root.sweepReach / root.sweepSpeed)
        }
        NumberAnimation {
            target: sweep; property: "opacity"; from: 1; to: 0
            duration: Math.round(root.sweepReach / root.sweepSpeed); easing.type: Easing.InQuad
        }
    }

    ParallelAnimation {
        id: burstRun
        NumberAnimation { target: burst; property: "radius"; from: 40; to: 760; duration: 1800; easing.type: Easing.OutCubic }
        NumberAnimation { target: burst; property: "opacity"; from: 1; to: 0; duration: 1800; easing.type: Easing.InQuad }
    }

    SequentialAnimation {
        id: tintRun
        NumberAnimation { target: tint; property: "opacity"; from: 0; to: 0.22; duration: 160; easing.type: Easing.OutQuad }
        NumberAnimation { target: tint; property: "opacity"; to: 0; duration: 700; easing.type: Easing.InQuad }
    }
}

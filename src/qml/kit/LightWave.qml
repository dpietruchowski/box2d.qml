import QtQuick
import Box2D 1.0
import "../game"

Item {
    id: root

    property vector2d origin: Qt.vector2d(0, 0)
    property var targets: []
    property int durationMs: 600
    property int flashMs: 320
    property int stepMs: 0
    property real speed: 0
    property real flareScale: 0.9
    property var wave: []

    signal finished()

    function play() {
        const entries = []
        let farthest = 1
        for (const target of targets) {
            if (!target || !target.symbol)
                continue
            const p = target.mapToItem(root, target.width / 2, target.height / 2)
            const dx = p.x - origin.x
            const dy = p.y - origin.y
            const distance = Math.sqrt(dx * dx + dy * dy)
            farthest = Math.max(farthest, distance)
            entries.push({ x: p.x, y: p.y, distance: distance, size: target.size,
                           symbol: target.symbol, color: target.lightColor })
        }
        if (stepMs > 0)
            entries.sort((a, b) => a.distance - b.distance)
        let last = 0
        for (let i = 0; i < entries.length; ++i) {
            const entry = entries[i]
            if (stepMs > 0)
                entry.delay = i * stepMs
            else if (speed > 0)
                entry.delay = Math.round(entry.distance / speed)
            else
                entry.delay = Math.round(entry.distance / farthest * Math.max(0, durationMs - flashMs / 2))
            last = Math.max(last, entry.delay)
        }
        wave = []
        wave = entries
        done.interval = Math.max(durationMs, last) + flashMs
        done.restart()
    }

    Repeater {
        model: root.wave

        Item {
            id: flare

            required property var modelData

            x: modelData.x
            y: modelData.y
            opacity: 0

            LightPool {
                x: -radius
                y: -radius
                radius: flare.modelData.size * root.flareScale
                color: flare.modelData.color
            }

            Decal {
                symbol: flare.modelData.symbol
                size: flare.modelData.size
                color: flare.modelData.color
                cx: 0
                cy: 0
            }

            SequentialAnimation {
                running: true
                PauseAnimation { duration: flare.modelData.delay }
                NumberAnimation { target: flare; property: "opacity"; to: 1; duration: root.flashMs * 0.3; easing.type: Easing.OutQuad }
                NumberAnimation { target: flare; property: "opacity"; to: 0; duration: root.flashMs * 0.7; easing.type: Easing.InQuad }
            }
        }
    }

    SimTimer {
        id: done
        onTriggered: {
            root.wave = []
            root.finished()
        }
    }
}

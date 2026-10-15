import QtQuick
import "../game"

Item {
    id: root

    property vector2d origin: Qt.vector2d(0, 0)
    property var targets: []
    property int durationMs: 600
    property int flashMs: 320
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
        for (const entry of entries)
            entry.delay = Math.round(entry.distance / farthest * Math.max(0, durationMs - flashMs / 2))
        wave = []
        wave = entries
        done.interval = durationMs + flashMs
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
                radius: flare.modelData.size * 0.9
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

    Timer {
        id: done
        onTriggered: {
            root.wave = []
            root.finished()
        }
    }
}

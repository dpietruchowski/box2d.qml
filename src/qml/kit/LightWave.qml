import QtQuick
import QtQuick.Window
import Box2D 1.0
import Pinball 1.0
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
    property var delays: []

    signal finished()
    signal started()

    function flaresOf(list) {
        const entries = []
        for (const target of list) {
            if (!target || !target.symbol)
                continue
            const p = target.mapToItem(root, target.width / 2, target.height / 2)
            entries.push({ x: p.x, y: p.y, size: target.size, symbol: target.symbol, color: target.lightColor })
        }
        return entries
    }

    function sameFlares(a, b) {
        if (a.length !== b.length)
            return false
        for (let i = 0; i < a.length; ++i) {
            const p = a[i]
            const q = b[i]
            if (p.x !== q.x || p.y !== q.y || p.size !== q.size || p.symbol !== q.symbol || !Qt.colorEqual(p.color, q.color))
                return false
        }
        return true
    }

    function prepare() {
        const entries = flaresOf(targets)
        if (!sameFlares(entries, wave))
            wave = entries
    }

    function play() {
        prepare()
        const distances = wave.map(entry => Math.hypot(entry.x - origin.x, entry.y - origin.y))
        const farthest = Math.max(1, ...distances)
        const order = distances.map((distance, i) => i).sort((a, b) => distances[a] - distances[b])
        const next = []
        for (let i = 0; i < distances.length; ++i) {
            if (stepMs > 0)
                next[order[i]] = i * stepMs
            else if (speed > 0)
                next[i] = Math.round(distances[i] / speed)
            else
                next[i] = Math.round(distances[i] / farthest * Math.max(0, durationMs - flashMs / 2))
        }
        delays = next
        started()
        done.interval = Math.max(durationMs, Math.max(0, ...next)) + flashMs
        done.restart()
    }

    Timer {
        interval: 0
        running: true
        onTriggered: root.prepare()
    }

    Repeater {
        model: root.wave

        Item {
            id: flare

            required property var modelData
            required property int index

            x: modelData.x
            y: modelData.y
            opacity: 0
            visible: opacity > 0

            LightPool {
                x: -radius
                y: -radius
                radius: flare.modelData.size * root.flareScale
                color: flare.modelData.color
            }

            Item {
                id: art

                readonly property real drawSize: flare.modelData.size * Theme.symbolScale
                readonly property int pixels: Math.max(1, Math.ceil(drawSize * Theme.tableScale * Screen.devicePixelRatio))

                x: -drawSize / 2
                y: -drawSize / 2
                width: drawSize
                height: drawSize
                transform: Scale { yScale: -1; origin.y: art.height / 2 }

                ColoredSvgProvider {
                    id: provider
                    icon: "qrc:/symbols/" + flare.modelData.symbol + ".svg"
                    color: flare.modelData.color
                    width: art.pixels
                    height: art.pixels
                }

                Image {
                    anchors.fill: parent
                    source: provider.svgSource
                    visible: provider.svgSource !== ""
                    sourceSize: Qt.size(art.pixels, art.pixels)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    asynchronous: false
                }
            }

            SequentialAnimation {
                id: flash
                PauseAnimation { duration: root.delays[flare.index] || 0 }
                NumberAnimation { target: flare; property: "opacity"; to: 1; duration: root.flashMs * 0.3; easing.type: Easing.OutQuad }
                NumberAnimation { target: flare; property: "opacity"; to: 0; duration: root.flashMs * 0.7; easing.type: Easing.InQuad }
            }

            Connections {
                target: root

                function onStarted() {
                    flare.opacity = 0
                    flash.restart()
                }
            }
        }
    }

    SimTimer {
        id: done
        onTriggered: root.finished()
    }
}

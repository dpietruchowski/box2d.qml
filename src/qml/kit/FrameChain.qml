import QtQuick
import QtQuick.Window
import ".."
import "../game"

Item {
    id: chain

    property var points: []
    property bool solid: true
    property int category: 1
    property real mirror: 1
    property real thickness: 4
    property real friction: Physics.wallFriction
    property color fillColor: Theme.wood
    property color strokeColor: Theme.brass
    property bool startJoined: false
    property bool endJoined: false

    readonly property var path: points.map(p => [mirror * p[0], p[1]])
    readonly property bool painted: solid && path.length > 1 && (fillColor.a > 0 || strokeColor.a > 0)
    readonly property real artThickness: Math.max(thickness, 7)
    readonly property real postRadius: artThickness / 2 + 1.5
    readonly property vector2d shadowOffset: Qt.vector2d(1.5, -2.5)
    readonly property var bounds: {
        const xs = path.map(p => p[0])
        const ys = path.map(p => p[1])
        const pad = postRadius + 4
        return {
            minX: Math.min(...xs) - pad,
            minY: Math.min(...ys) - pad,
            maxX: Math.max(...xs) + pad,
            maxY: Math.max(...ys) + pad
        }
    }

    function offsets(half) {
        const n = path.length
        const normals = []
        for (let i = 0; i < n - 1; ++i) {
            const dx = path[i + 1][0] - path[i][0]
            const dy = path[i + 1][1] - path[i][1]
            const len = Math.max(1e-6, Math.sqrt(dx * dx + dy * dy))
            normals.push([-dy / len, dx / len])
        }
        const left = []
        const right = []
        for (let i = 0; i < n; ++i) {
            const a = normals[Math.max(0, i - 1)]
            const b = normals[Math.min(n - 2, i)]
            let mx = a[0] + b[0]
            let my = a[1] + b[1]
            const ml = Math.max(1e-6, Math.sqrt(mx * mx + my * my))
            mx /= ml
            my /= ml
            const reach = half / Math.max(0.25, mx * b[0] + my * b[1])
            left.push([path[i][0] + mx * reach, path[i][1] + my * reach])
            right.push([path[i][0] - mx * reach, path[i][1] - my * reach])
        }
        return { left: left, right: right }
    }

    Repeater {
        model: chain.solid ? chain.points.length - 1 : 0

        Wall {
            required property int index
            category: chain.category
            positionA: Qt.vector2d(chain.mirror * chain.points[index][0], chain.points[index][1])
            positionB: Qt.vector2d(chain.mirror * chain.points[index + 1][0], chain.points[index + 1][1])
            thickness: chain.thickness
            friction: chain.friction
            painted: false
        }
    }

    Canvas {
        id: art

        readonly property real sharp: Math.max(2, Theme.tableScale * Screen.devicePixelRatio) / Screen.devicePixelRatio

        visible: chain.painted
        x: chain.bounds.minX
        y: chain.bounds.minY
        width: (chain.bounds.maxX - chain.bounds.minX) * sharp
        height: (chain.bounds.maxY - chain.bounds.minY) * sharp
        antialiasing: true
        transform: Scale {
            xScale: 1 / art.sharp
            yScale: 1 / art.sharp
        }

        function trace(ctx, points) {
            ctx.moveTo(points[0][0], points[0][1])
            for (let i = 1; i < points.length; ++i)
                ctx.lineTo(points[i][0], points[i][1])
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            if (!chain.painted)
                return
            ctx.scale(sharp, sharp)
            ctx.translate(-chain.bounds.minX, -chain.bounds.minY)
            ctx.lineJoin = "miter"
            ctx.lineCap = "butt"

            const body = chain.offsets(chain.artThickness / 2)
            const outline = body.left.concat(body.right.slice().reverse())
            const freeEnds = []
            if (!chain.startJoined)
                freeEnds.push(chain.path[0])
            if (!chain.endJoined)
                freeEnds.push(chain.path[chain.path.length - 1])

            ctx.save()
            ctx.translate(chain.shadowOffset.x, chain.shadowOffset.y)
            ctx.beginPath()
            trace(ctx, outline)
            ctx.closePath()
            for (const end of freeEnds) {
                ctx.moveTo(end[0] + chain.postRadius, end[1])
                ctx.arc(end[0], end[1], chain.postRadius, 0, 2 * Math.PI)
            }
            ctx.fillStyle = Qt.rgba(0, 0, 0, 0.3)
            ctx.fill()
            ctx.restore()

            ctx.beginPath()
            trace(ctx, outline)
            ctx.closePath()
            ctx.fillStyle = chain.fillColor
            ctx.fill()

            ctx.beginPath()
            trace(ctx, chain.path)
            ctx.strokeStyle = Qt.rgba(1, 0.93, 0.8, chain.fillColor.a * 0.3)
            ctx.lineWidth = 1.5
            ctx.stroke()

            const edge = chain.offsets(chain.artThickness / 2 - 0.8)
            const back = edge.right.slice().reverse()
            ctx.beginPath()
            if (!chain.startJoined && !chain.endJoined) {
                trace(ctx, edge.left.concat(back))
                ctx.closePath()
            } else if (!chain.endJoined) {
                trace(ctx, edge.left.concat(back))
            } else if (!chain.startJoined) {
                trace(ctx, back.concat(edge.left))
            } else {
                trace(ctx, edge.left)
                trace(ctx, back)
            }
            ctx.strokeStyle = chain.strokeColor
            ctx.lineWidth = 1.6
            ctx.stroke()

            for (const end of freeEnds) {
                ctx.beginPath()
                ctx.arc(end[0], end[1], chain.postRadius, 0, 2 * Math.PI)
                ctx.fillStyle = chain.strokeColor
                ctx.fill()
                ctx.lineWidth = 1.2
                ctx.strokeStyle = chain.fillColor
                ctx.stroke()
                ctx.beginPath()
                ctx.arc(end[0], end[1], chain.postRadius * 0.4, 0, 2 * Math.PI)
                ctx.fillStyle = chain.fillColor
                ctx.fill()
            }
        }

        Connections {
            target: chain
            function onPathChanged() { art.requestPaint() }
            function onPaintedChanged() { art.requestPaint() }
            function onFillColorChanged() { art.requestPaint() }
            function onStrokeColorChanged() { art.requestPaint() }
            function onStartJoinedChanged() { art.requestPaint() }
            function onEndJoinedChanged() { art.requestPaint() }
        }
    }
}

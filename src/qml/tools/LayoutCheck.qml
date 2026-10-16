import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"
import "floortools.js" as Tools

Window {
    id: root

    readonly property var args: Tools.parseArgs(harnessArgs)
    readonly property real ballRadius: 12
    readonly property real clearance: 2
    readonly property real reachTrim: 14
    readonly property real flipLift: 20
    readonly property real flipStep: 6 * Math.PI / 180
    readonly property int minElements: 12
    readonly property int maxSymbols: 4
    readonly property var flippers: [
        { name: "left", side: 1, pivot: Qt.vector2d(-95, -335), length: 78, lower: -0.5, upper: 0.5 },
        { name: "right", side: -1, pivot: Qt.vector2d(95, -335), length: 78, lower: -0.5, upper: 0.5 }
    ]

    property var bodies: []
    property var elements: []
    property var symbols: []
    property var launches: []
    property var segments: []
    property var problems: []
    property var warnings: []
    property bool pass: true

    width: 440
    height: 880
    visible: true
    color: Theme.backdrop
    title: "LayoutCheck"

    function rotate(x, y, angle) {
        const c = Math.cos(angle)
        const s = Math.sin(angle)
        return { x: x * c - y * s, y: x * s + y * c }
    }

    function boxPoints(center, angle, hw, hh) {
        const corners = [[-hw, -hh], [hw, -hh], [hw, hh], [-hw, hh]]
        const pts = []
        for (let i = 0; i < 4; ++i) {
            const a = corners[i]
            const b = corners[(i + 1) % 4]
            for (let k = 0; k < 6; ++k) {
                const t = k / 6
                const q = rotate(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, angle)
                pts.push({ x: center.x + q.x, y: center.y + q.y })
            }
        }
        return pts
    }

    function circlePoints(center, radius) {
        const pts = []
        for (let k = 0; k < 16; ++k) {
            const a = k * Math.PI / 8
            pts.push({ x: center.x + radius * Math.cos(a), y: center.y + radius * Math.sin(a) })
        }
        return pts
    }

    function segmentPoints(a, b) {
        const pts = []
        for (let k = 0; k <= 12; ++k) {
            const t = k / 12
            pts.push({ x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t })
        }
        return pts
    }

    function distance(p, q) {
        return Math.hypot(p.x - q.x, p.y - q.y)
    }

    function pointSegment(p, a, b) {
        const dx = b.x - a.x
        const dy = b.y - a.y
        const len2 = dx * dx + dy * dy
        let t = len2 > 0 ? ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2 : 0
        t = Math.max(0, Math.min(1, t))
        return distance(p, { x: a.x + dx * t, y: a.y + dy * t })
    }

    function minDistance(ptsA, ptsB) {
        let best = Infinity
        for (const p of ptsA)
            for (const q of ptsB) {
                const d = distance(p, q)
                if (d < best)
                    best = d
            }
        return best
    }

    function minToSegment(pts, a, b) {
        let best = Infinity
        for (const p of pts) {
            const d = pointSegment(p, a, b)
            if (d < best)
                best = d
        }
        return best
    }

    function walk(item, visit) {
        visit(item)
        const kids = item.children
        if (!kids)
            return
        for (let i = 0; i < kids.length; ++i)
            walk(kids[i], visit)
    }

    function worldCentre(item, w) {
        return item.mapToItem(host.world, w / 2, w / 2)
    }

    function insideSymbol(item) {
        let p = item.parent
        while (p) {
            if (typeof p.symbol === "string" && p.symbol !== "" && p.targets !== undefined)
                return true
            p = p.parent
        }
        return false
    }

    function collect(floor) {
        const bodyList = []
        const elementList = []
        const symbolList = []
        walk(floor, function(item) {
            if (item.fixtures !== undefined && item.position !== undefined) {
                const fixtures = item.fixtures
                for (let f = 0; f < fixtures.length; ++f) {
                    const shape = fixtures[f].shape
                    if (!shape)
                        continue
                    let pts = null
                    if (shape.width !== undefined && shape.height !== undefined)
                        pts = boxPoints(item.position, item.angle, shape.width / 2, shape.height / 2)
                    else if (shape.radius !== undefined)
                        pts = circlePoints(item.position, shape.radius)
                    if (pts)
                        bodyList.push({ item: item, wall: false, pts: pts })
                }
            }
            if (item.positionA !== undefined && item.positionB !== undefined)
                bodyList.push({ item: item, wall: true, pts: segmentPoints(item.positionA, item.positionB) })
            if (typeof item.questId === "string" && item.questId !== "") {
                const pos = item.position !== undefined && item.position.x !== undefined
                    ? { x: item.position.x, y: item.position.y }
                    : item.mapToItem(host.world, item.width / 2, item.height / 2)
                elementList.push({ item: item, id: item.questId, pos: pos, fail: false })
            }
            if (typeof item.symbol === "string" && item.symbol !== "" && item.targets !== undefined && !insideSymbol(item)) {
                const size = item.size !== undefined ? item.size : 48
                const centre = worldCentre(item, item.width > 0 ? item.width : size)
                symbolList.push({ item: item, symbol: item.symbol, x: centre.x, y: centre.y, size: size, members: item.targets, fail: false })
            }
        })
        return { bodies: bodyList, elements: elementList, symbols: symbolList }
    }

    function launchPoints() {
        const list = []
        for (const f of flippers)
            for (let a = f.lower; a <= f.upper + 1e-6; a += flipStep) {
                const along = { x: f.side * Math.cos(a), y: f.side * Math.sin(a) }
                const normal = { x: -Math.sin(a), y: Math.cos(a) }
                const reach = f.length - reachTrim
                list.push({
                    x: f.pivot.x + along.x * reach + normal.x * flipLift,
                    y: f.pivot.y + along.y * reach + normal.y * flipLift
                })
            }
        return list
    }

    function firstBlocker(from, el) {
        for (const body of bodies) {
            if (minDistance(body.pts, [el.pos]) < 2 * ballRadius)
                continue
            if (minDistance(body.pts, [from]) < 2 * ballRadius)
                continue
            if (minToSegment(body.pts, from, el.pos) < ballRadius + clearance)
                return body
        }
        return null
    }

    function analyse(floor) {
        const found = collect(floor)
        bodies = found.bodies
        elements = found.elements
        symbols = found.symbols
        launches = launchPoints()
        const issues = []
        const notes = []
        const drawn = []

        for (const el of elements) {
            let clear = null
            for (const tip of launches)
                if (firstBlocker(tip, el) === null) {
                    clear = tip
                    break
                }
            if (clear)
                drawn.push({ a: clear, b: el.pos })
            else {
                el.fail = true
                issues.push("FAIL sightline " + el.id + " at " + Math.round(el.pos.x) + "," + Math.round(el.pos.y))
            }
        }

        for (let i = 0; i < symbols.length; ++i)
            for (let j = i + 1; j < symbols.length; ++j) {
                const a = symbols[i]
                const b = symbols[j]
                const gx = Math.abs(a.x - b.x) - (a.size + b.size) / 2
                const gy = Math.abs(a.y - b.y) - (a.size + b.size) / 2
                const separation = Math.max(gx, gy)
                if (separation < Math.min(a.size, b.size) / 2) {
                    a.fail = true
                    b.fail = true
                    issues.push("FAIL symbols " + a.symbol + " and " + b.symbol + " overlap or sit too close")
                }
            }

        for (const s of symbols)
            for (const el of elements) {
                if (s.members.indexOf(el.item) >= 0)
                    continue
                if (Math.abs(el.pos.x - s.x) <= s.size / 2 && Math.abs(el.pos.y - s.y) <= s.size / 2) {
                    s.fail = true
                    el.fail = true
                    issues.push("FAIL symbol " + s.symbol + " covers element " + el.id)
                }
            }

        for (let i = 0; i < bodies.length; ++i)
            for (let j = i + 1; j < bodies.length; ++j) {
                const a = bodies[i]
                const b = bodies[j]
                if (a.wall && b.wall)
                    continue
                if (a.wall || b.wall)
                    continue
                const gap = minDistance(a.pts, b.pts)
                if (gap < 2 * ballRadius)
                    notes.push("WARN narrow gap " + Math.round(gap) + " px between bodies at "
                               + Math.round(a.pts[0].x) + "," + Math.round(a.pts[0].y) + " and "
                               + Math.round(b.pts[0].x) + "," + Math.round(b.pts[0].y))
            }

        if (elements.length < minElements)
            issues.push("FAIL only " + elements.length + " interactive elements, need " + minElements)
        if (symbols.length > maxSymbols)
            notes.push("WARN " + symbols.length + " symbols (stairs not counted), limit " + maxSymbols)

        segments = drawn
        problems = issues
        warnings = notes
        pass = issues.length === 0
    }

    function reportText() {
        const lines = []
        lines.push("# LayoutCheck: floor " + host.floorIndex + " " + host.floorName)
        lines.push("")
        lines.push("Interactive elements: " + elements.length + ", symbols: " + symbols.length
                   + ", bodies: " + bodies.length + ", launch points: " + launches.length + ".")
        lines.push("")
        for (const p of problems)
            lines.push("- " + p)
        for (const w of warnings)
            lines.push("- " + w)
        if (problems.length === 0 && warnings.length === 0)
            lines.push("- no problems")
        lines.push("")
        lines.push("Verdict: " + (pass ? "PASS" : "FAIL"))
        return lines.join("\n") + "\n"
    }

    function finish() {
        const path = args.out ? String(args.out) : "tmp/layout/f" + host.floorIndex + ".md"
        const text = reportText()
        console.log(text)
        Tools.writeFile(Qt.resolvedUrl("../../../" + path), text, function(saved) {
            console.log(saved ? "report written to " + path : "report not written, run with QML_XHR_ALLOW_FILE_WRITE=1")
            Qt.exit(pass ? 0 : 1)
        })
    }

    FloorHost {
        id: host
    }

    Canvas {
        id: overlay
        anchors.fill: parent
        z: 100

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.lineWidth = 2
            for (const s of root.segments) {
                const a = host.world.mapToItem(overlay, s.a.x, s.a.y)
                const b = host.world.mapToItem(overlay, s.b.x, s.b.y)
                ctx.strokeStyle = "rgba(60,200,90,0.7)"
                ctx.beginPath()
                ctx.moveTo(a.x, a.y)
                ctx.lineTo(b.x, b.y)
                ctx.stroke()
            }
            for (const el of root.elements) {
                const p = host.world.mapToItem(overlay, el.pos.x, el.pos.y)
                ctx.strokeStyle = el.fail ? "rgba(224,72,72,1)" : "rgba(60,200,90,0.9)"
                ctx.beginPath()
                ctx.arc(p.x, p.y, 6, 0, 2 * Math.PI)
                ctx.stroke()
            }
            for (const s of root.symbols) {
                const c = host.world.mapToItem(overlay, s.x, s.y)
                const scale = host.world.mapToItem(overlay, s.x + s.size / 2, s.y).x - c.x
                ctx.strokeStyle = s.fail ? "rgba(224,72,72,1)" : "rgba(240,190,60,0.9)"
                ctx.strokeRect(c.x - scale, c.y - scale, 2 * scale, 2 * scale)
            }
        }
    }

    Timer {
        id: analyseTimer
        interval: 300
        running: false
        onTriggered: {
            root.analyse(host.floor)
            overlay.requestPaint()
            grabTimer.start()
        }
    }

    Timer {
        id: grabTimer
        interval: 200
        running: false
        onTriggered: {
            const path = root.args.out ? String(root.args.out).replace(/\.md$/, ".png") : "tmp/layout/f" + host.floorIndex + ".png"
            root.contentItem.grabToImage(function(result) {
                result.saveToFile(Qt.resolvedUrl("../../../" + path))
                root.finish()
            })
        }
    }

    Timer {
        id: startTimer
        interval: 1
        running: false
        onTriggered: {
            host.select(root.args)
            const floor = host.load()
            if (!floor) {
                console.log("FAIL " + host.floorName + " did not load")
                Qt.exit(2)
                return
            }
            console.log("floor " + host.floorIndex + " " + host.floorName + " loaded")
            analyseTimer.start()
        }
    }

    Component.onCompleted: startTimer.start()
}

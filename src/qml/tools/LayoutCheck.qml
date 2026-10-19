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
    readonly property int minElements: 6
    readonly property int maxSymbols: 4
    readonly property real majorSymbolSize: 30
    readonly property real iconMargin: 3
    readonly property real artFill: 0.8
    readonly property real guideClearance: 26
    readonly property var guideFace: [{ x: -155.4, y: -38 }, { x: -200, y: 10 }]
    readonly property var flippers: (host.frame ? host.frame.flippers : []).concat(host.floor && host.floor.launchFlippers ? host.floor.launchFlippers : [])

    property var bodies: []
    property var elements: []
    property var symbols: []
    property var launches: []
    property var segments: []
    property var blockedTracks: []
    property var blockers: []
    property var problems: []
    property var warnings: []
    property int interactive: 0
    property int majors: 0
    property bool pass: true

    width: Theme.fieldWidth
    height: Theme.fieldHeight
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

    function bodyName(item) {
        let p = item
        for (let i = 0; i < 3 && p; ++i, p = p.parent)
            if (typeof p.questId === "string" && p.questId !== "")
                return p.questId
        const text = String(item.parent ? item.parent : item)
        return text.replace(/_QML.*|\(.*/, "")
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

    function isMarker(s) {
        return /^(letter_|chevron|arrow)/.test(s.symbol)
    }

    function sameGroup(a, b) {
        let pa = a
        for (let i = 0; i < 3 && pa; ++i, pa = pa.parent) {
            let pb = b
            for (let j = 0; j < 3 && pb; ++j, pb = pb.parent)
                if (pa === pb)
                    return true
        }
        return false
    }

    function isFrameChevron(s) {
        return s.symbol === "chevron" && Math.abs(s.x) > 170 && s.y < -120
    }

    function carries(body, symbolItem) {
        for (let p = symbolItem ? symbolItem.parent : null; p; p = p.parent)
            if (p === body)
                return true
        return false
    }

    function isMember(s, item) {
        for (let p = item; p; p = p.parent)
            if (s.members.indexOf(p) >= 0)
                return true
        return false
    }

    function collect(floor) {
        const bodyList = []
        const elementList = []
        const symbolList = []
        let extra = 0
        walk(floor, function(item) {
            if (item.fixtures !== undefined && item.position !== undefined) {
                const fixtures = item.fixtures
                for (let f = 0; f < fixtures.length; ++f) {
                    const shape = fixtures[f].shape
                    if (!shape)
                        continue
                    let pts = null
                    let contains = null
                    if (shape.width !== undefined && shape.height !== undefined) {
                        const c = item.position
                        const angle = item.angle
                        const hw = shape.width / 2
                        const hh = shape.height / 2
                        pts = boxPoints(c, angle, hw, hh)
                        contains = function(p) {
                            const q = rotate(p.x - c.x, p.y - c.y, -angle)
                            return Math.abs(q.x) <= hw && Math.abs(q.y) <= hh
                        }
                    } else if (shape.radius !== undefined) {
                        const c = item.position
                        const r = shape.radius
                        pts = circlePoints(c, r)
                        contains = function(p) { return Math.hypot(p.x - c.x, p.y - c.y) <= r }
                    }
                    if (pts)
                        bodyList.push({ item: item, wall: false, pts: pts, contains: contains })
                }
            }
            if (item.positionA !== undefined && item.positionB !== undefined)
                bodyList.push({ item: item, wall: true, pts: segmentPoints(item.positionA, item.positionB) })
            const hasQuest = typeof item.questId === "string" && item.questId !== ""
            if (!hasQuest && typeof item.strike === "function")
                extra += 1
            if (hasQuest) {
                const pos = item.position !== undefined && item.position.x !== undefined
                    ? { x: item.position.x, y: item.position.y }
                    : item.mapToItem(host.world, item.width / 2, item.height / 2)
                elementList.push({ item: item, id: item.questId, pos: pos, fail: false })
            }
            const hiddenChevron = item.symbol === "chevron" && !item.visible
            if (typeof item.symbol === "string" && item.symbol !== "" && item.targets !== undefined && !insideSymbol(item) && !hiddenChevron) {
                const size = item.size !== undefined ? item.size : 48
                const centre = worldCentre(item, item.width > 0 ? item.width : size)
                const disc = item.disc ? { x: item.disc.position.x, y: item.disc.position.y } : null
                symbolList.push({ item: item, symbol: item.symbol, x: centre.x, y: centre.y, size: size, disc: disc, members: item.owners ? item.targets.concat(item.owners) : item.targets, fail: false })
            }
        })
        return { bodies: bodyList, elements: elementList, symbols: symbolList, extra: extra }
    }

    function outlinePoints(body) {
        const item = body.item
        const fixtures = item.fixtures
        if (!fixtures)
            return body.pts
        const pts = []
        for (let f = 0; f < fixtures.length; ++f) {
            const shape = fixtures[f].shape
            if (!shape || shape.vertices === undefined || shape.vertices.length < 2)
                continue
            const vertices = shape.vertices
            for (let v = 0; v < vertices.length; ++v) {
                const a = rotate(vertices[v].x, vertices[v].y, item.angle)
                const b = rotate(vertices[(v + 1) % vertices.length].x, vertices[(v + 1) % vertices.length].y, item.angle)
                for (const p of segmentPoints({ x: item.position.x + a.x, y: item.position.y + a.y }, { x: item.position.x + b.x, y: item.position.y + b.y }))
                    pts.push(p)
            }
        }
        return pts.length > 0 ? pts : body.pts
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
        const blocked = []
        const blocking = []

        for (const el of elements) {
            let clearCount = 0
            for (const tip of launches) {
                const by = firstBlocker(tip, el)
                if (by === null) {
                    clearCount += 1
                    drawn.push({ a: tip, b: el.pos })
                } else {
                    blocked.push({ a: tip, b: el.pos })
                    blocking.push(by)
                }
            }
            if (clearCount === 0) {
                el.fail = true
                issues.push("FAIL sightline " + el.id + " at " + Math.round(el.pos.x) + "," + Math.round(el.pos.y))
            }
        }

        for (let i = 0; i < symbols.length; ++i)
            for (let j = i + 1; j < symbols.length; ++j) {
                const a = symbols[i]
                const b = symbols[j]
                if (sameGroup(a.item, b.item) || isMarker(a) || isMarker(b))
                    continue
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
                if (s.members.indexOf(el.item) >= 0 || sameGroup(s.item, el.item))
                    continue
                if (Math.abs(el.pos.x - s.x) <= s.size / 2 && Math.abs(el.pos.y - s.y) <= s.size / 2) {
                    s.fail = true
                    el.fail = true
                    issues.push("FAIL symbol " + s.symbol + " covers element " + el.id)
                }
            }

        for (const c of symbols) {
            if (c.symbol !== "chevron" || isFrameChevron(c))
                continue
            const ch = c.size * Theme.symbolScale * artFill / 2 - iconMargin
            for (const s of symbols) {
                if (isMarker(s) || sameGroup(c.item, s.item))
                    continue
                const sh = s.size * Theme.symbolScale * artFill / 2 - iconMargin
                if (Math.abs(c.x - s.x) < ch + sh && Math.abs(c.y - s.y) < ch + sh) {
                    c.fail = true
                    issues.push("FAIL chevron at " + Math.round(c.x) + "," + Math.round(c.y) + " overlaps symbol " + s.symbol)
                }
            }
        }

        for (const s of symbols) {
            if (/^arrow/.test(s.symbol) || isFrameChevron(s))
                continue
            const half = s.size * Theme.symbolScale * artFill / 2 - iconMargin
            const ax = s.disc ? s.disc.x : s.x
            const ay = s.disc ? s.disc.y : s.y
            const grid = []
            for (let gx = -3; gx <= 3; ++gx)
                for (let gy = -3; gy <= 3; ++gy)
                    grid.push({ x: ax + gx * half / 3, y: ay + gy * half / 3 })
            for (const body of bodies) {
                if (isMember(s, body.item) || carries(body.item, s.item))
                    continue
                let inside = body.pts.filter(p => Math.abs(p.x - ax) < half && Math.abs(p.y - ay) < half)
                if (inside.length === 0 && body.contains)
                    inside = grid.filter(p => body.contains(p))
                if (inside.length === 0)
                    continue
                s.fail = true
                blocking.push(body)
                issues.push("FAIL symbol " + s.symbol + " at " + Math.round(s.x) + "," + Math.round(s.y)
                            + " is covered by " + (body.wall ? "a wall" : bodyName(body.item)) + " near "
                            + Math.round(inside[0].x) + "," + Math.round(inside[0].y))
            }
        }

        const mirror = host.frame && host.frame.mirror !== undefined ? host.frame.mirror : 1
        const faceA = { x: guideFace[0].x * mirror, y: guideFace[0].y }
        const faceB = { x: guideFace[1].x * mirror, y: guideFace[1].y }
        for (const body of bodies) {
            if (body.wall || carries(host.frame, body.item))
                continue
            const gap = minToSegment(outlinePoints(body), faceA, faceB)
            if (gap < guideClearance) {
                blocking.push(body)
                issues.push("FAIL " + bodyName(body.item) + " at " + Math.round(body.pts[0].x) + "," + Math.round(body.pts[0].y)
                            + " is " + gap.toFixed(1) + " px from the stairs guide face, needs " + guideClearance)
            }
        }

        for (let i = 0; i < bodies.length; ++i)
            for (let j = i + 1; j < bodies.length; ++j) {
                const a = bodies[i]
                const b = bodies[j]
                if (a.wall || b.wall)
                    continue
                if (sameGroup(a.item, b.item))
                    continue
                const gap = minDistance(a.pts, b.pts)
                if (gap > 0.5 && gap < 2 * ballRadius)
                    notes.push("WARN narrow gap " + Math.round(gap) + " px between bodies at "
                               + Math.round(a.pts[0].x) + "," + Math.round(a.pts[0].y) + " and "
                               + Math.round(b.pts[0].x) + "," + Math.round(b.pts[0].y))
            }

        const total = elements.length + found.extra
        const major = symbols.filter(s => s.size >= majorSymbolSize && !isMarker(s))
        interactive = total
        majors = major.length
        if (total < minElements)
            notes.push("WARN only " + total + " interactive elements, expected at least " + minElements)
        if (major.length > maxSymbols)
            notes.push("WARN " + major.length + " major symbols (stairs not counted), limit " + maxSymbols)

        segments = drawn
        blockedTracks = blocked
        blockers = blocking
        problems = issues
        warnings = notes
        pass = issues.length === 0
    }

    function reportText() {
        const lines = []
        lines.push("# LayoutCheck: floor " + host.floorIndex + " " + host.floorName)
        lines.push("")
        lines.push("Interactive: " + interactive + " (questId elements " + elements.length
                   + "), major symbols: " + majors + " (all symbols " + symbols.length
                   + "), bodies: " + bodies.length + ", launch points: " + launches.length + ".")
        lines.push("")
        for (const p of problems)
            lines.push("- " + p)
        for (const w of warnings)
            lines.push("- " + w)
        if (problems.length === 0 && warnings.length === 0)
            lines.push("- no problems")
        lines.push("")
        lines.push("Symbols:")
        for (const s of symbols)
            lines.push("- " + s.symbol + " at " + Math.round(s.x) + "," + Math.round(s.y) + " size " + s.size)
        lines.push("")
        lines.push("Elements:")
        for (const el of elements)
            lines.push("- " + el.id + " at " + Math.round(el.pos.x) + "," + Math.round(el.pos.y))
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

        function outline(ctx, pts) {
            ctx.beginPath()
            for (let k = 0; k < pts.length; ++k) {
                const q = host.world.mapToItem(overlay, pts[k].x, pts[k].y)
                if (k === 0)
                    ctx.moveTo(q.x, q.y)
                else
                    ctx.lineTo(q.x, q.y)
            }
            ctx.stroke()
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.lineWidth = 1
            ctx.strokeStyle = "rgba(160,160,200,0.35)"
            for (const body of root.bodies)
                outline(ctx, body.pts)
            ctx.lineWidth = 3
            ctx.strokeStyle = "rgba(224,72,72,0.9)"
            for (const body of root.blockers)
                outline(ctx, body.pts)
            ctx.lineWidth = 1
            for (const s of root.blockedTracks) {
                const a = host.world.mapToItem(overlay, s.a.x, s.a.y)
                const b = host.world.mapToItem(overlay, s.b.x, s.b.y)
                ctx.strokeStyle = "rgba(224,72,72,0.35)"
                ctx.beginPath()
                ctx.moveTo(a.x, a.y)
                ctx.lineTo(b.x, b.y)
                ctx.stroke()
            }
            for (const s of root.segments) {
                const a = host.world.mapToItem(overlay, s.a.x, s.a.y)
                const b = host.world.mapToItem(overlay, s.b.x, s.b.y)
                ctx.strokeStyle = "rgba(60,200,90,0.5)"
                ctx.beginPath()
                ctx.moveTo(a.x, a.y)
                ctx.lineTo(b.x, b.y)
                ctx.stroke()
            }
            ctx.fillStyle = "rgba(90,160,255,1)"
            for (const f of root.flippers) {
                const p = host.world.mapToItem(overlay, f.pivot.x, f.pivot.y)
                ctx.beginPath()
                ctx.arc(p.x, p.y, 4, 0, 2 * Math.PI)
                ctx.fill()
            }
            for (const t of root.launches) {
                const p = host.world.mapToItem(overlay, t.x, t.y)
                ctx.beginPath()
                ctx.arc(p.x, p.y, 2, 0, 2 * Math.PI)
                ctx.fill()
            }
            ctx.lineWidth = 2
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

.pragma library

const liftBand = -200
const liftCap = 400
const designTop = 510

function liftY(y, top) {
    if (y <= liftBand)
        return y
    const shift = top - designTop
    if (y >= liftCap)
        return y + shift
    return liftBand + (y - liftBand) * (liftCap + shift - liftBand) / (liftCap - liftBand)
}

function lift(v, top) {
    return Qt.vector2d(v.x, liftY(v.y, top))
}

function liftPoints(points, top) {
    return points.map(p => [p[0], liftY(p[1], top)])
}

function floorOf(item) {
    if (item.floor)
        return item.floor
    for (let p = item.parent; p; p = p.parent)
        if (typeof p.reportHit === "function" && typeof p.register === "function")
            return p
    return null
}

function worldOf(item) {
    for (let p = item.parent; p; p = p.parent)
        if (p.pixelsPerMeter !== undefined && p.gravity !== undefined)
            return p
    return null
}

function ballsOf(item) {
    const world = worldOf(item)
    if (!world)
        return null
    const children = world.children
    for (let i = 0; i < children.length; ++i) {
        const child = children[i]
        if (child && typeof child.spawn === "function" && child.regular !== undefined)
            return child
    }
    return null
}

function physicsOffset(item) {
    let x = 0
    let y = 0
    for (let p = item; p && !(p.pixelsPerMeter !== undefined && p.gravity !== undefined); p = p.parent) {
        const offset = p.physicsOffset
        if (offset !== undefined && offset !== null && offset.x !== undefined) {
            x += offset.x
            y += offset.y
        }
    }
    return Qt.vector2d(x, y)
}

function enroll(item) {
    if (!item.questId)
        return
    const floor = floorOf(item)
    if (floor)
        floor.register(item.questId, item)
}

function report(item) {
    if (!item.questId)
        return
    const floor = floorOf(item)
    if (floor)
        floor.reportHit(item.questId)
}

function isBall(body) {
    return !!body && body.isBall === true
}

function speed(body) {
    const v = body.velocity
    return Math.sqrt(v.x * v.x + v.y * v.y)
}

function anchorOf(items, parent) {
    let left = Infinity
    let top = Infinity
    let right = -Infinity
    let bottom = -Infinity
    for (const item of items) {
        const w = item.width
        const h = item.height
        const corners = [
            item.mapToItem(parent, 0, 0),
            item.mapToItem(parent, w, 0),
            item.mapToItem(parent, 0, h),
            item.mapToItem(parent, w, h)
        ]
        for (const p of corners) {
            left = Math.min(left, p.x)
            top = Math.min(top, p.y)
            right = Math.max(right, p.x)
            bottom = Math.max(bottom, p.y)
        }
    }
    return Qt.point((left + right) / 2, (top + bottom) / 2)
}

function kickOut(body, nx, ny, minSpeed) {
    const v = body.velocity
    const along = v.x * nx + v.y * ny
    if (along >= minSpeed)
        return
    const add = minSpeed - along
    body.velocity = Qt.vector2d(v.x + nx * add, v.y + ny * add)
}

function rotate(x, y, angle) {
    const c = Math.cos(angle)
    const s = Math.sin(angle)
    return Qt.vector2d(x * c - y * s, x * s + y * c)
}

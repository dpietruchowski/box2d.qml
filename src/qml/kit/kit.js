.pragma library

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

function rotate(x, y, angle) {
    const c = Math.cos(angle)
    const s = Math.sin(angle)
    return Qt.vector2d(x * c - y * s, x * s + y * c)
}

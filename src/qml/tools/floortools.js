.pragma library

function parseArgs(text) {
    const result = {}
    for (const part of String(text || "").split(",")) {
        const entry = part.trim()
        if (entry === "")
            continue
        const eq = entry.indexOf("=")
        if (eq < 0)
            result[entry] = true
        else
            result[entry.slice(0, eq).trim()] = entry.slice(eq + 1).trim()
    }
    return result
}

function loadFloors(done) {
    const xhr = new XMLHttpRequest()
    xhr.onreadystatechange = function() {
        if (xhr.readyState !== XMLHttpRequest.DONE)
            return
        let data = null
        try {
            data = JSON.parse(xhr.responseText)
        } catch (error) {
            data = null
        }
        done(data)
    }
    xhr.open("GET", "qrc:/story/floors.json")
    xhr.send()
}

function writeFile(url, text, done) {
    const xhr = new XMLHttpRequest()
    xhr.onreadystatechange = function() {
        if (xhr.readyState === XMLHttpRequest.DONE)
            done(xhr.status === 0 || (xhr.status >= 200 && xhr.status < 300))
    }
    try {
        xhr.open("PUT", url)
        xhr.send(text)
    } catch (error) {
        done(false)
    }
}

function conditionName(text) {
    const at = text.indexOf(">=")
    return at < 0 ? text : text.slice(0, at)
}

function conditionThreshold(text) {
    const at = text.indexOf(">=")
    return at < 0 ? 0 : parseInt(text.slice(at + 2))
}

function counterTargets(conditionLists) {
    const targets = {}
    for (const list of conditionLists)
        for (const condition of list || []) {
            const threshold = conditionThreshold(condition)
            if (threshold > 0) {
                const name = conditionName(condition)
                targets[name] = Math.max(targets[name] || 0, threshold)
            }
        }
    return targets
}

function floorConditionLists(floors) {
    const lists = []
    for (const floor of floors) {
        lists.push(floor.stairs, floor.done)
        for (const step of floor.steps)
            lists.push(step.requires)
    }
    return lists
}

function requiredNames(floor) {
    const required = {}
    for (const condition of (floor.stairs || []).concat(floor.done || []))
        required[conditionName(condition)] = true
    let grew = true
    while (grew) {
        grew = false
        for (const step of floor.steps) {
            if (!required[step.produces])
                continue
            for (const condition of step.requires || []) {
                const name = conditionName(condition)
                if (!required[name]) {
                    required[name] = true
                    grew = true
                }
            }
        }
    }
    return required
}

function requiredElements(floor) {
    const required = requiredNames(floor)
    const elements = []
    for (const step of floor.steps)
        if (required[step.produces] && step.element && elements.indexOf(step.element) < 0)
            elements.push(step.element)
    return elements
}

function percent(part, whole) {
    return whole > 0 ? Math.round(1000 * part / whole) / 10 : 0
}

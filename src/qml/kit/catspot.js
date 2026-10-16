.pragma library

var lastYarnMs = -1e12

function takeYarn(now, cooldownMs) {
    if (now - lastYarnMs < cooldownMs)
        return false
    lastYarnMs = now
    return true
}

function resetYarn() {
    lastYarnMs = -1e12
}

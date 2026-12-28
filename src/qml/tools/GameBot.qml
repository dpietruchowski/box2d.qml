import QtQuick
import QtQuick.Window
import Box2D 1.0
import Pinball 1.0
import "../game"
import "floortools.js" as Tools

Window {
    id: root

    readonly property var args: Tools.parseArgs(harnessArgs)
    readonly property string skillName: String(args.skill || "average")
    readonly property var skills: ({
        weak: { reaction: 0.12, jitter: 0.12, miss: 0.25, hold: 0.12, aim: [0.15, 0.9], pull: [0.1, 0.45], catchSpeed: 0, catchChance: 0 },
        average: { reaction: 0.06, jitter: 0.06, miss: 0.1, hold: 0.15, aim: [0.25, 0.8], pull: [0.2, 0.45], catchSpeed: 600, catchChance: 0.5 },
        good: { reaction: 0.02, jitter: 0.02, miss: 0.03, hold: 0.18, aim: [0.35, 0.7], pull: [0.3, 0.45], catchSpeed: 900, catchChance: 1 }
    })
    readonly property var skill: skills[skillName] || skills.average
    readonly property int gameCount: parseInt(args.games || "1")
    readonly property int seedBase: parseInt(args.seed || "1")
    readonly property real maxGame: parseFloat(args.maxgame || "300")
    readonly property real shotEvery: parseFloat(args.shots || "0")
    readonly property int speed: Math.max(1, parseInt(args.speed || "1"))
    readonly property string cheat: String(args.cheat || "none")
    readonly property int startFloor: Math.max(1, Math.min(10, parseInt(args.floor || "1")))
    readonly property string outDir: String(args.out || "tmp/gamebot")
    readonly property bool traceOn: String(args.trace || "0") === "1"
    readonly property bool eventsOn: String(args.events || "0") === "1"
    readonly property bool phoneSize: String(args.phone || "0") === "1"
    readonly property real phoneTopInset: 37
    readonly property real phoneBottomInset: 49
    readonly property bool aimOn: String(args.aim || "0") === "1"
    readonly property bool kickbackOff: String(args.kickback || "on") === "off"
    readonly property string shotmapPath: String(args.shotmap || "")
    readonly property bool cradleOn: String(args.cradle || "0") === "1"
    readonly property bool oneHandOn: String(args.onehand || "0") === "1"
    readonly property real oneHandBand: parseFloat(args.band || "20")
    readonly property real oneHandLead: parseFloat(args.lead || "0")
    readonly property real deadSpeed: 60
    readonly property real arrivalSpeed: 1500
    readonly property real settleSpeed: 30
    readonly property real settleSeconds: 0.3
    readonly property real stuckSeconds: 3
    readonly property real catchLostSeconds: 0.1
    readonly property real catchTimeout: 3
    readonly property real releaseTimeout: 2
    readonly property real releaseGrace: 0.7
    readonly property real gravityPx: Physics.gravityPx
    readonly property real catchHorizon: 0.5
    readonly property real catchStep: 0.01
    readonly property real catchLead: 0.3
    readonly property real catchGap: 5
    readonly property real catchLow: 0.45
    readonly property real catchHigh: 0.9
    readonly property real traceInterval: 1 / 30
    readonly property int contactDepth: 3
    readonly property var plainTypes: ["Body", "Item", "Rectangle", "Floor", "FloorFrame", "FrameChain", "Wall", "QQuickItem"]
    readonly property var sidedTypes: ["Slingshot", "Kickback"]
    readonly property var carriedFlags: [
        { floor: 1, flags: ["item.matches", "item.key", "used.matches"] },
        { floor: 2, flags: ["item.kerosene", "item.rope"] },
        { floor: 4, flags: ["item.logbook", "used.key"] },
        { floor: 6, flags: ["item.wick", "item.oilcan"] },
        { floor: 8, flags: ["used.oilcan"] },
        { floor: 9, flags: ["used.rope"] }
    ]
    readonly property real aimSwing: 0.3
    readonly property real aimRoll: 150
    readonly property real aimUpSpin: 30
    readonly property real aimDownSpin: 15
    readonly property real aimFirst: 0.1
    readonly property real aimLast: 0.95
    readonly property real aimStep: 0.05
    readonly property real aimSpread: parseFloat(args.aimspread || "0.5")
    readonly property real stillSpeed: 8
    readonly property real stillNudgeSeconds: 2.5
    readonly property real stalledSpeed: 60
    readonly property real paddleReach: 24
    readonly property real pocketHeight: 60
    readonly property real contactDistance: 19
    readonly property real incomingSpeed: 40
    readonly property real incomingHorizon: 0.3
    readonly property real flipLead: 0.11
    readonly property real tipMargin: 26
    readonly property real raisedFall: 300
    readonly property real raisedLiftRatio: 0.5
    readonly property int stairsFloors: 9
    readonly property var barrelLetters: ["B", "E", "C", "Z", "K", "A"]
    readonly property int drawersNeeded: 3
    readonly property real flipperLineY: -420
    readonly property real outlaneX: game.stageItem && game.stageItem.frame
        ? Math.abs(game.stageItem.frame.inlaneGuide[game.stageItem.frame.inlaneGuide.length - 1][0]) + 6 : 182
    readonly property real crossingMemory: 3
    readonly property real kickWindow: 3
    readonly property real kickReturnY: -200
    readonly property real feedLineY: -225
    readonly property real lampNearRadius: 60
    readonly property real originWindow: 4
    readonly property var kickSides: ["left", "right"]
    readonly property var kickStateNames: ["charged", "just fired", "recharging", "none"]
    readonly property var feedZones: ["left outlane", "left inner", "right inner", "right outlane"]
    readonly property var feedOrigins: ["lamp eject", "kickback return", "field"]
    readonly property var drainClasses: ["left outlane", "left flipper", "centre", "right flipper", "right outlane", "unknown"]
    readonly property var drainOutcomes: ["lost", "saved", "other"]
    readonly property var drainSides: ({
        "left outlane": "L-out", "left flipper": "L-flip", "centre": "centre",
        "right flipper": "R-flip", "right outlane": "R-out"
    })

    property var world: null
    property string botState: "boot"
    property real simTime: 0
    property real lastTickTime: 0
    property real lastManageAt: -1
    readonly property real manageSeconds: 0.05
    property int gameIndex: 0
    property var current: null
    property var results: []
    property var rngState: 1
    property var sides: ({})
    property var bodyCache: ({ frame: null, left: null, right: null })
    property bool starting: false
    property bool extraStepping: false
    property bool resetPending: false
    property int lastFloor: 1
    property int lastClimbTarget: 0
    property string plungerState: "idle"
    property real plungerAt: 0
    property real laneSince: -1
    property real laneDelay: 0
    property real stillFor: 0
    property real nextShotAt: 0
    property int shotCount: 0
    property int pendingFiles: 0
    property var prevYs: new Map()
    property var inlaneMarks: new Map()
    property var lastCross: null
    property var pendingDrain: null
    property real lostAt: -1
    property int stepFloor: 1
    property var kickCache: ({ frame: null, items: [], was: [] })
    property var kickFiredAt: ({ left: -1000, right: -1000 })
    property var lampTrack: ({ frame: null, hole: null, holding: false, matchesHeld: false, near: new Map() })
    property var feedPrevYs: new Map()
    property var ballTags: new Map()
    property var traceLines: []
    property var traceInfo: new Map()
    property var traceHooked: new Set()
    property var floorHooked: new Set()
    property int traceBalls: 0
    property real nextSampleAt: 0
    property var lastKeys: ({ left: false, right: false })
    property var lastGoal: ({ step: "", floor: 0 })
    property var drainRecord: null
    property int drainLine: 0
    property int lastScore: 0
    property var shotTable: ({})
    property bool shotTableLoading: false
    property bool shotTableTried: false
    property var eventLines: []
    property var eventPos: ({ x: 0, y: 0 })
    property string eventPhase: ""
    property var eventSeen: new Map()
    property real stillSince: -1
    property bool stuckLogged: false

    width: phoneSize ? 411 : Theme.fieldWidth
    height: phoneSize ? 891 : 1180
    visible: true
    color: Theme.backdrop
    title: "GameBot"

    function random() {
        rngState = (rngState * 1664525 + 1013904223) % 4294967296
        return rngState / 4294967296
    }

    function between(range) {
        return range[0] + random() * (range[1] - range[0])
    }

    function pad(value, width) {
        let text = String(value)
        while (text.length < width)
            text = "0" + text
        return text
    }

    function projectUrl(path) {
        return Qt.resolvedUrl(path.charAt(0) === "/" ? path : "../../../" + path)
    }

    function outUrl(name) {
        return projectUrl(outDir + "/" + name)
    }

    function walk(item, visit) {
        if (visit(item))
            return true
        const kids = item.children
        if (!kids)
            return false
        for (let i = 0; i < kids.length; ++i)
            if (walk(kids[i], visit))
                return true
        return false
    }

    function findWorld() {
        let found = null
        walk(game.stageItem, function(item) {
            if (item.stepsPerTick !== undefined && item.timeStep !== undefined && item.step !== undefined) {
                found = item
                return true
            }
            return false
        })
        return found
    }

    function flipperBody(frame, side) {
        let found = null
        walk(frame, function(item) {
            if (item.pivotPosition !== undefined && item.lowerAngle !== undefined && item.side === side) {
                found = item
                return true
            }
            return false
        })
        return found
    }

    function refreshBodies(frame) {
        if (bodyCache.frame === frame)
            return
        const left = flipperBody(frame, 1)
        const right = flipperBody(frame, -1)
        bodyCache = {
            frame: frame, left: left, right: right,
            rest: { left: left ? left.rotation : 0, right: right ? right.rotation : 0 }
        }
    }

    function newSide() {
        return {
            zone: false, struck: false, missed: false, noise: 0, reactAt: 0, aim: 0, stall: 0, holdUntil: 0, active: false, wasIncoming: false,
            phase: "idle", phaseAt: 0, catchSeen: false, settled: 0, lostFor: 0, chosen: -1, via: "paddle", press: null
        }
    }

    function flipRecord(side, on, info) {
        const record = { k: "f", t: traceTime(), side: side, on: on }
        if (on && info)
            for (const key of Object.keys(info))
                record[key] = info[key]
        return record
    }

    function setFlippers(wantLeft, wantRight) {
        let left = wantLeft
        let right = wantRight
        if (oneHandOn) {
            game.inputItem.centerBand = oneHandBand
            game.inputItem.lead = oneHandLead
            const side = wantLeft || wantRight ? game.inputItem.ballSide() : 0
            left = (wantLeft || wantRight) && side <= 0
            right = (wantLeft || wantRight) && side >= 0
        }
        game.inputItem.keyLeft = left
        game.inputItem.keyRight = right
        if (left !== lastKeys.left)
            emit(flipRecord("L", left, sides.left && sides.left.press))
        if (right !== lastKeys.right)
            emit(flipRecord("R", right, sides.right && sides.right.press))
        lastKeys = { left: left, right: right }
    }

    function releaseFlippers() {
        for (const key of Object.keys(sides)) {
            sides[key].phase = "idle"
            sides[key].active = false
        }
        setFlippers(false, false)
    }

    function traceTime() {
        return current ? Math.round((simTime - current.startSim) * 1000) / 1000 : 0
    }

    function round1(value) {
        return Math.round(value * 10) / 10
    }

    function round2(value) {
        return Math.round(value * 100) / 100
    }

    function emit(record) {
        if (traceOn && current)
            traceLines.push(JSON.stringify(record))
    }

    function typeName(item) {
        const match = /^(?:QB2)?([A-Za-z0-9]+?)(?:_QMLTYPE_\d+|_QML_\d+)?\(/.exec(String(item))
        return match ? match[1] : ""
    }

    function bodyName(body) {
        if (!body)
            return "wall"
        if (body.isBall === true)
            return "Ball"
        let item = body
        for (let depth = 0; item && depth < contactDepth; ++depth) {
            if (item.questId)
                return String(item.questId)
            const name = typeName(item)
            if (name !== "" && !plainTypes.includes(name)) {
                if (item.pivotPosition !== undefined)
                    return name + " " + (item.side > 0 ? "L" : "R")
                if (sidedTypes.includes(name))
                    return name + " " + (item.position.x < 0 ? "L" : "R")
                return name
            }
            item = item.parent
        }
        return "wall"
    }

    function infoOf(ball) {
        let info = traceInfo.get(ball)
        if (!info) {
            traceBalls += 1
            info = { id: traceBalls, last: [], flipperAt: null, x: 0, y: 0 }
            traceInfo.set(ball, info)
        }
        return info
    }

    function noteContact(ball, other) {
        if (!traceOn || !current || botState !== "playing")
            return
        const stage = game.stageItem
        const info = infoOf(ball)
        const what = bodyName(other ? other.body : null)
        const offset = stage.offsetOf(stage.floorIndex)
        emit({
            k: "c", t: traceTime(), id: info.id, what: what,
            x: round1(ball.position.x), y: round1(ball.position.y - offset),
            speed: Math.round(Math.hypot(ball.velocity.x, ball.velocity.y)),
            cf: what.startsWith("Flipper") ? round2(flipperAlong(what, ball)) : null
        })
        if (info.last[info.last.length - 1] !== what)
            info.last.push(what)
        if (info.last.length > 3)
            info.last.shift()
        if (what.startsWith("Flipper"))
            info.flipperAt = simTime
    }

    function flipperAlong(what, ball) {
        const name = what.endsWith("L") ? "left" : "right"
        const stage = game.stageItem
        const fl = stage.frame.flippers[name === "left" ? 0 : 1]
        const theta = bodyCache[name].rotation * Math.PI / 180
        const dx = fl.side * Math.cos(theta)
        const dy = fl.side * Math.sin(theta)
        const offset = stage.offsetOf(stage.floorIndex)
        return ((ball.position.x - fl.pivot.x) * dx + (ball.position.y - offset - fl.pivot.y) * dy) / fl.length
    }

    function noteExit(ball, other) {
        if (!traceOn || !current || botState !== "playing")
            return
        const what = bodyName(other ? other.body : null)
        if (!what.startsWith("Flipper"))
            return
        const info = infoOf(ball)
        emit({
            k: "e", t: traceTime(), id: info.id, what: what, cf: round2(flipperAlong(what, ball)),
            angle: round1(Math.atan2(ball.velocity.y, ball.velocity.x) * 180 / Math.PI),
            speed: Math.round(Math.hypot(ball.velocity.x, ball.velocity.y))
        })
    }

    function hookBall(ball) {
        if (traceHooked.has(ball))
            return
        traceHooked.add(ball)
        const hook = Qt.createQmlObject("import QtQuick\nConnections {\n ignoreUnknownSignals: true\n function onBeginContact(own, other) { root.noteContact(target, other) }\n function onEndContact(own, other) { root.noteExit(target, other) }\n}", root, "ContactHook")
        hook.target = ball
    }

    function hookFloors() {
        if (!traceOn)
            return
        for (const floor of game.stageItem.items) {
            if (!floor || floorHooked.has(floor))
                continue
            floorHooked.add(floor)
            const hook = Qt.createQmlObject("import QtQuick\nConnections {\n ignoreUnknownSignals: true\n function onQuestHit(questId) { root.noteQuest(\"hit\", { quest: questId }) }\n}", root, "FloorHook")
            hook.target = floor
        }
    }

    function traceStep(offset, balls) {
        if (!traceOn)
            return
        const due = simTime >= nextSampleAt
        for (const ball of balls) {
            hookBall(ball)
            if (!due || ball.held)
                continue
            const info = infoOf(ball)
            info.x = ball.position.x
            info.y = ball.position.y - offset
            emit({
                k: "t", t: traceTime(), floor: game.stageItem.floorIndex, id: info.id,
                x: round1(info.x), y: round1(info.y),
                vx: round1(ball.velocity.x), vy: round1(ball.velocity.y)
            })
        }
        if (due)
            nextSampleAt = simTime + traceInterval
    }

    function traceGoal(what, extra) {
        const record = { k: "g", t: traceTime(), what: what, floor: game.flowItem.floor }
        for (const key of Object.keys(extra || {}))
            record[key] = extra[key]
        emit(record)
    }

    function noteQuest(what, extra) {
        if (!current || starting || botState !== "playing")
            return
        traceGoal(what, extra)
    }

    function logEvent(type, detail) {
        if (!eventsOn || !current)
            return
        eventLines.push({ t: traceTime(), type: type, floor: game.flowItem.floor, x: eventPos.x, y: eventPos.y, detail: detail })
    }

    function noteEventPosition(offset) {
        const ball = game.flowItem.mainBall
        if (ball)
            eventPos = { x: round1(ball.position.x), y: round1(ball.position.y - offset) }
    }

    function viewMap() {
        const stage = game.stageItem
        const origin = stage.mapToItem(root.contentItem, 0, 0)
        const right = stage.mapToItem(root.contentItem, 100, 0)
        const up = stage.mapToItem(root.contentItem, 0, 100)
        return {
            origin: [round1(origin.x), round1(origin.y)],
            right: [round1(right.x - origin.x), round1(right.y - origin.y)],
            up: [round1(up.x - origin.x), round1(up.y - origin.y)],
            floorHeight: stage.floorHeight,
            fieldWidth: Theme.fieldWidth,
            fieldTop: Theme.fieldTop
        }
    }

    function watchPhase() {
        const phase = game.flowItem.phase
        if (phase === eventPhase)
            return
        if (eventPhase === "launch" && phase === "play")
            logEvent("launch", "")
        eventPhase = phase
    }

    function watchStuck() {
        const flow = game.flowItem
        const ball = flow.mainBall
        const still = ball && !ball.held && !flow.ballInLane && !game.stageItem.balls.carried && !lampTrack.holding &&
                      Math.hypot(ball.velocity.x, ball.velocity.y) < stillSpeed
        if (!still) {
            stillSince = -1
            stuckLogged = false
            return
        }
        if (stillSince < 0)
            stillSince = simTime
        if (!stuckLogged && simTime - stillSince >= stuckSeconds) {
            stuckLogged = true
            logEvent("stuck", round1(simTime - stillSince) + " s")
        }
    }

    function watchFloorLights() {
        for (let n = 1; n <= 10; ++n) {
            if (!eventSeen.has("lit " + n) && Quest.lightOn(n)) {
                eventSeen.set("lit " + n, true)
                logEvent("lit", "f" + n)
            }
            if (!eventSeen.has("stairs " + n) && Quest.stairsOpen(n)) {
                eventSeen.set("stairs " + n, true)
                logEvent("stairs", "f" + n)
            }
        }
    }

    function writeEvents() {
        const name = "events-g" + pad(current.index + 1, 2) + ".jsonl"
        const text = eventLines.map(record => JSON.stringify(record)).join("\n") + "\n"
        pendingFiles += 1
        Tools.writeFile(outUrl(name), text, function(saved) {
            if (!saved)
                console.warn("events not written: " + name)
            pendingFiles -= 1
        })
    }

    function goalTarget() {
        const stage = game.stageItem
        const floorItem = stage.floorItem
        const step = Quest.nextStep(stage.floorIndex)
        if (!floorItem || !step.element)
            return null
        const item = floorItem.elements[step.element]
        if (!item)
            return null
        const offset = stage.offsetOf(stage.floorIndex)
        if (item.worldPosition !== undefined)
            return { id: step.element, x: item.worldPosition.x, y: item.worldPosition.y - offset }
        if (item.position !== undefined)
            return { id: step.element, x: item.position.x, y: item.position.y }
        return null
    }

    function loadShotTable() {
        shotTableTried = true
        shotTableLoading = true
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return
            const table = {}
            try {
                for (const shot of JSON.parse(xhr.responseText).results)
                    for (const id of shot.hits) {
                        const key = id + "/" + shot.side + "/" + shot.mode
                        table[key] = (table[key] || []).concat([shot.f])
                    }
            } catch (error) {
                console.log("shotmap not loaded: " + shotmapPath)
            }
            shotTable = table
            shotTableLoading = false
        }
        xhr.open("GET", projectUrl(shotmapPath))
        xhr.send()
    }

    function tableFraction(side, target, mode) {
        const options = shotTable[target.id + "/" + (side === "left" ? "L" : "R") + "/" + mode]
        if (!options)
            return -1
        return options[Math.floor(random() * options.length)]
    }

    function exitVector(side, fraction) {
        const body = bodyCache[side]
        const fl = game.stageItem.frame.flippers[side === "left" ? 0 : 1]
        const rest = bodyCache.rest[side] * Math.PI / 180
        const dirX = fl.side * Math.cos(rest)
        const dirY = fl.side * Math.sin(rest)
        const swung = Math.atan2(dirY, dirX) + fl.side * Math.abs(body.upperAngle - body.lowerAngle) * aimSwing
        const normalX = -fl.side * Math.sin(swung)
        const normalY = fl.side * Math.cos(swung)
        const spin = fl.side * (body.active ? aimUpSpin : -aimDownSpin)
        const speedNormal = spin * fraction * fl.length
        return { x: normalX * speedNormal + dirX * aimRoll, y: normalY * speedNormal + dirY * aimRoll }
    }

    function modelAngle(side, fraction) {
        const out = exitVector(side, fraction)
        return round1(Math.atan2(out.y, out.x) * 180 / Math.PI)
    }

    function aimFraction(side, target) {
        const fl = game.stageItem.frame.flippers[side === "left" ? 0 : 1]
        const rest = bodyCache.rest[side] * Math.PI / 180
        const dirX = fl.side * Math.cos(rest)
        const dirY = fl.side * Math.sin(rest)
        let best = 0.5
        let bestError = Infinity
        for (let f = aimFirst; f <= aimLast + 1e-9; f += aimStep) {
            const reach = f * fl.length
            const out = exitVector(side, f)
            const wantX = target.x - (fl.pivot.x + reach * dirX)
            const wantY = target.y - (fl.pivot.y + reach * dirY)
            let error = Math.atan2(out.y, out.x) - Math.atan2(wantY, wantX)
            error = Math.abs(Math.atan2(Math.sin(error), Math.cos(error)))
            if (error < bestError) {
                bestError = error
                best = f
            }
        }
        return best
    }

    function aimAngle(side, target, fraction) {
        const fl = game.stageItem.frame.flippers[side === "left" ? 0 : 1]
        const rest = bodyCache.rest[side] * Math.PI / 180
        const reach = fraction * fl.length
        const x = fl.pivot.x + reach * fl.side * Math.cos(rest)
        const y = fl.pivot.y + reach * fl.side * Math.sin(rest)
        return round1(Math.atan2(target.y - y, target.x - x) * 180 / Math.PI)
    }

    function pickAim(side, mode) {
        const target = aimOn ? goalTarget() : null
        if (!target)
            return between(skill.aim)
        const spread = (skill.aim[1] - skill.aim[0]) * aimSpread
        const tabled = tableFraction(side, target, mode)
        const base = tabled >= 0 ? tabled : aimFraction(side, target)
        const fraction = Math.max(aimFirst, Math.min(aimLast, base + (random() - 0.5) * spread))
        emit({
            k: "a", t: traceTime(), side: side, f: Math.round(fraction * 100) / 100, target: target.id, tx: round1(target.x), ty: round1(target.y),
            mode: mode, src: tabled >= 0 ? "table" : "model", base: round2(base), want: aimAngle(side, target, fraction),
            model: modelAngle(side, fraction)
        })
        return fraction
    }

    function tipsOf(frame) {
        const tips = []
        const names = ["left", "right"]
        for (let s = 0; s < 2; ++s) {
            const fl = frame.flippers[s]
            const theta = bodyCache[names[s]].rotation * Math.PI / 180
            tips.push(fl.pivot.x + fl.length * fl.side * Math.cos(theta))
        }
        return tips
    }

    function classifyDrain(x, tips) {
        if (x < -outlaneX)
            return "left outlane"
        if (x > outlaneX)
            return "right outlane"
        if (x < tips[0])
            return "left flipper"
        if (x > tips[1])
            return "right flipper"
        return "centre"
    }

    function underInlane(frame, x, y) {
        const guide = frame.inlaneGuide
        const ax = Math.abs(x)
        if (ax < Math.abs(guide[0][0]) || ax > outlaneX)
            return false
        for (let i = 0; i + 1 < guide.length; ++i) {
            const x0 = Math.abs(guide[i][0])
            const x1 = Math.abs(guide[i + 1][0])
            if (x1 > x0 && ax >= x0 && ax <= x1)
                return y < guide[i][1] + (guide[i + 1][1] - guide[i][1]) * (ax - x0) / (x1 - x0)
        }
        return y < guide[guide.length - 1][1]
    }

    function markInlane(frame, ball, y) {
        if (y > 0 || y < Theme.fieldBottom || !underInlane(frame, ball.position.x, y))
            return
        inlaneMarks.set(ball, ball.position.x < 0 ? "left outlane" : "right outlane")
    }

    function drainClass(ball, tips) {
        return inlaneMarks.get(ball) || classifyDrain(ball.position.x, tips)
    }

    function trackCrossings(frame, offset, balls) {
        const next = new Map()
        for (const ball of balls) {
            const y = ball.position.y - offset
            const before = prevYs.get(ball)
            next.set(ball, y)
            markInlane(frame, ball, y)
            if (before !== undefined && before > flipperLineY && y <= flipperLineY && ball.velocity.y < 0)
                lastCross = {
                    t: simTime, x: ball.position.x, vx: ball.velocity.x, vy: ball.velocity.y,
                    cls: drainClass(ball, tipsOf(frame)), kicks: kickStates()
                }
        }
        prevYs = next
    }

    function raisedContact(fl, offset, balls) {
        const raise = Math.abs(fl.upper)
        const cosine = Math.cos(raise)
        const sine = Math.sin(raise)
        const dirX = fl.side * cosine
        const normalX = -fl.side * sine
        let best = null
        for (const ball of balls) {
            if (ball.held)
                continue
            const x = ball.position.x - fl.pivot.x
            const y = ball.position.y - offset - fl.pivot.y
            const vx = ball.velocity.x
            const vy = ball.velocity.y
            if (x * normalX + y * cosine <= contactDistance + catchGap)
                continue
            for (let t = 0; t <= catchHorizon; t += catchStep) {
                const rx = x + vx * t
                const ry = y + vy * t - gravityPx * t * t / 2
                if (rx * normalX + ry * cosine > contactDistance)
                    continue
                const a = rx * dirX + ry * sine
                if (a >= 0 && a <= fl.length && (best === null || t < best.t))
                    best = { t: t, a: a, speed: Math.hypot(vx, vy - gravityPx * t) }
                break
            }
        }
        return best
    }

    function hint(what, name, extra) {
        const record = { k: "h", t: traceTime(), what: what, side: name === "left" ? "L" : "R" }
        for (const key of Object.keys(extra || {}))
            record[key] = extra[key]
        emit(record)
    }

    function endCatch(name, st, what) {
        hint(what, name, { after: round2(simTime - st.phaseAt) })
        st.phase = "idle"
        st.active = false
        st.struck = false
        st.zone = false
        st.stall = 0
    }

    function steerCatch(name, st, fl, onPaddle, cradled, ballSpeed, dt) {
        st.active = true
        st.landed = st.landed || onPaddle
        st.settled = onPaddle && ballSpeed < settleSpeed ? st.settled + dt : 0
        st.lostFor = cradled || !st.landed ? 0 : st.lostFor + dt
        if (st.settled >= settleSeconds) {
            hint("settled", name, { after: round2(simTime - st.phaseAt) })
            st.active = false
            st.chosen = pickAim(name, "roll")
            st.aim = fl.length * st.chosen
            st.phase = "release"
            st.phaseAt = simTime
            st.struck = false
            st.stall = 0
        } else if (st.lostFor >= catchLostSeconds)
            endCatch(name, st, "bounce")
        else if (simTime - st.phaseAt >= catchTimeout)
            endCatch(name, st, "timeout")
    }

    function steerRelease(name, st, fl, incoming, onPaddle, along) {
        if (st.struck) {
            if (simTime >= st.holdUntil) {
                st.active = false
                st.phase = "idle"
                st.zone = onPaddle
            }
            return
        }
        if (incoming && !onPaddle) {
            endCatch(name, st, "incoming")
            return
        }
        const elapsed = simTime - st.phaseAt
        if ((!onPaddle && elapsed >= releaseGrace) || elapsed >= releaseTimeout) {
            st.phase = "idle"
            st.active = false
            st.zone = false
            hint("dropped", name, { after: round2(simTime - st.phaseAt) })
            return
        }
        if (along >= st.aim) {
            st.struck = true
            st.active = true
            st.press = { cf: round2(along / fl.length), chosen: round2(st.chosen), via: "cradle" }
            current.flips += 1
            st.holdUntil = simTime + skill.hold
        }
    }

    function steerFlippers() {
        const flow = game.flowItem
        const stage = game.stageItem
        const frame = stage.frame
        const live = flow.phase === "play" || flow.phase === "launch" || flow.phase === "finale" || flow.phase === "epilog"
        if (!frame || !live || stage.balls.carried) {
            releaseFlippers()
            return
        }
        refreshBodies(frame)
        if (!bodyCache.left || !bodyCache.right)
            return
        const offset = stage.offsetOf(stage.floorIndex)
        const dt = world.timeStep
        const balls = stage.balls.regular
        trackCrossings(frame, offset, balls)
        const names = ["left", "right"]
        for (let s = 0; s < 2; ++s) {
            const name = names[s]
            const fl = frame.flippers[s]
            const st = sides[name]
            const theta = bodyCache[name].rotation * Math.PI / 180
            const dx = fl.side * Math.cos(theta)
            const dy = fl.side * Math.sin(theta)
            const sign = dx > 0 ? 1 : -1
            let along = 0
            let ballSpeed = 0
            let onPaddle = false
            let inPocket = false
            let incoming = false
            let contactIn = 0
            let inSpeed = 0
            let inLanding = 0
            for (const ball of balls) {
                if (ball.held)
                    continue
                const rx = ball.position.x - fl.pivot.x
                const ry = ball.position.y - offset - fl.pivot.y
                const a = rx * dx + ry * dy
                const above = (rx * -dy + ry * dx) * sign
                if (a >= 0 && a <= fl.length && above >= -4 && above <= paddleReach) {
                    onPaddle = true
                    along = a
                    ballSpeed = Math.hypot(ball.velocity.x, ball.velocity.y)
                    break
                }
                if (a >= -tipMargin && a <= fl.length + tipMargin && above >= -4 && above <= pocketHeight
                        && !underInlane(frame, ball.position.x, ball.position.y - offset))
                    inPocket = true
                if (ball.velocity.y < -raisedFall) {
                    const lift = fl.pivot.y + fl.length * raisedLiftRatio
                    const t = (ball.position.y - offset - lift) / -ball.velocity.y
                    const xAt = ball.position.x + ball.velocity.x * t
                    const inner = fl.pivot.x + fl.side * fl.length * 0.87
                    const lo = Math.min(inner, fl.pivot.x) - tipMargin
                    const hi = Math.max(inner, fl.pivot.x) + tipMargin
                    if (t > 0 && t <= incomingHorizon && xAt >= lo && xAt <= hi && (!incoming || t < contactIn)) {
                        incoming = true
                        contactIn = t
                        inSpeed = Math.hypot(ball.velocity.x, ball.velocity.y)
                        inLanding = (xAt - fl.pivot.x) * dx
                    }
                }
                const approach = (ball.velocity.x * -dy + ball.velocity.y * dx) * sign
                if (approach >= -incomingSpeed || above <= paddleReach)
                    continue
                const reach = (above - contactDistance) / -approach
                const landing = a + (ball.velocity.x * dx + ball.velocity.y * dy) * reach
                if (reach <= incomingHorizon && landing >= -10 && landing <= fl.length + tipMargin && (!incoming || reach < contactIn)) {
                    incoming = true
                    contactIn = reach
                    inSpeed = Math.hypot(ball.velocity.x, ball.velocity.y)
                    inLanding = landing
                }
            }
            const cradled = onPaddle || inPocket
            const tracking = onPaddle || incoming
            const fresh = incoming && !st.wasIncoming && !st.active
            st.wasIncoming = incoming
            const drop = cradleOn && st.phase === "idle" && !st.active && !onPaddle ? raisedContact(fl, offset, balls) : null
            const catchable = drop !== null && drop.t <= catchLead && drop.a >= catchLow * fl.length && drop.a <= catchHigh * fl.length
            const catchFresh = catchable && !st.catchSeen
            st.catchSeen = catchable
            if (catchFresh) {
                const wants = random() < skill.catchChance
                inSpeed = drop.speed
                inLanding = drop.a
                if (wants && inSpeed < skill.catchSpeed) {
                    hint("catch", name, { speed: Math.round(inSpeed) })
                    st.phase = "catch"
                    st.phaseAt = simTime
                    st.settled = 0
                    st.lostFor = 0
                    st.landed = false
                    st.zone = true
                    st.struck = true
                    st.active = true
                    st.press = { cf: round2(inLanding / fl.length), chosen: -1, via: "catch" }
                } else
                    hint("miss", name, { speed: Math.round(inSpeed), why: wants ? "fast" : "declined" })
            }
            if (st.phase === "idle") {
                if (tracking && (!st.zone || fresh)) {
                    st.zone = true
                    st.chosen = pickAim(name, onPaddle ? (ballSpeed < deadSpeed ? "dead" : "roll") : "fall")
                    st.aim = fl.length * st.chosen
                    st.missed = random() < skill.miss
                    st.noise = (random() - 0.5) * 2 * skill.jitter
                    st.reactAt = simTime + skill.reaction
                    st.struck = false
                } else if (!tracking)
                    st.zone = false
                if (incoming && !onPaddle && !st.missed && !st.struck && !st.active && contactIn <= flipLead + st.noise) {
                    st.struck = true
                    st.active = true
                    st.press = { cf: round2(inLanding / fl.length), chosen: round2(st.chosen), via: "fall" }
                    current.flips += 1
                    st.holdUntil = simTime + skill.hold
                }
                const stalled = onPaddle && ballSpeed < stalledSpeed
                st.stall = stalled ? st.stall + dt : 0
                if (stalled && st.active && st.stall >= skill.hold) {
                    st.active = false
                    st.struck = false
                    st.reactAt = simTime + skill.reaction
                    st.stall = 0
                }
                if (onPaddle && !st.missed && !st.struck && !st.active && simTime >= st.reactAt && (along >= st.aim || stalled)) {
                    st.struck = true
                    st.active = true
                    st.press = { cf: round2(along / fl.length), chosen: round2(st.chosen), via: "paddle" }
                    current.flips += 1
                    st.holdUntil = simTime + skill.hold
                }
                if (st.active && !stalled && simTime >= st.holdUntil)
                    st.active = false
            } else if (st.phase === "catch")
                steerCatch(name, st, fl, onPaddle, cradled, ballSpeed, dt)
            else
                steerRelease(name, st, fl, incoming, onPaddle, along)
        }
        setFlippers(sides.left.active, sides.right.active)
    }

    function onWorldStepped() {
        simTime += world.timeStep
        if (botState === "playing" && current) {
            watchStep()
            steerFlippers()
        }
        if (botState === "playing" && current && simTime - lastManageAt >= manageSeconds) {
            lastManageAt = simTime
            hookFloors()
            manage()
        }
        stepFloor = game.flowItem.floor
        if (extraStepping || speed <= 1)
            return
        extraStepping = true
        for (let i = 1; i < speed && world.running; ++i) {
            world.step()
            SimClock.flush()
        }
        extraStepping = false
    }

    function handlePlunger() {
        const flow = game.flowItem
        const input = game.inputItem
        if (plungerState === "pulling") {
            if (simTime >= plungerAt) {
                input.release()
                plungerState = "released"
                plungerAt = simTime + 3
            }
            return
        }
        if (!flow.ballInLane) {
            plungerState = "idle"
            laneSince = -1
            return
        }
        if (plungerState === "released") {
            if (simTime < plungerAt)
                return
            plungerState = "idle"
            laneSince = -1
        }
        if (laneSince < 0) {
            laneSince = simTime
            laneDelay = 0.6 + random() * 0.8
        }
        if (simTime - laneSince < laneDelay)
            return
        input.press()
        plungerState = "pulling"
        plungerAt = simTime + between(skill.pull)
        current.launches += 1
    }

    function handleStill(delta) {
        const flow = game.flowItem
        const stage = game.stageItem
        const ball = flow.mainBall
        if (!ball || ball.held || stage.balls.carried || flow.ballInLane || flow.phase === "launch") {
            stillFor = 0
            return
        }
        if (Math.hypot(ball.velocity.x, ball.velocity.y) >= stillSpeed) {
            stillFor = 0
            return
        }
        stillFor += delta
        current.longestStill = Math.max(current.longestStill, stillFor)
        if (stillFor >= stillNudgeSeconds && stage.balls.nudge((random() - 0.5) * 2, 1)) {
            current.nudges += 1
            logEvent("nudge", round1(stillFor) + " s still")
            stillFor = 0
        }
    }

    function takeShot() {
        shotCount += 1
        const name = "shots/g" + pad(current.index + 1, 2) + "-" + pad(shotCount, 5) + ".png"
        current.shots.push(name)
        logEvent("shot", name)
        pendingFiles += 1
        root.contentItem.grabToImage(function(result) {
            if (!result.saveToFile(outUrl(name)))
                console.warn("shot not saved: " + name + ", " + outDir + "/shots must exist (QML cannot create folders)")
            pendingFiles -= 1
        })
    }

    function manage() {
        const flow = game.flowItem
        const elapsed = simTime - current.startSim
        const delta = simTime - lastTickTime
        lastTickTime = simTime
        handlePlunger()
        pollQuest()
        if (flow.phase === "epilog")
            Narrator.skip()
        if (flow.phase === "play" && Quest.finaleDone) {
            current.reason = "finale"
            flow.endShift()
            return
        }
        if (elapsed >= maxGame) {
            current.reason = "timeout"
            flow.endShift()
            return
        }
        handleStill(delta)
        if (shotEvery > 0 && simTime >= nextShotAt) {
            nextShotAt = simTime + shotEvery
            takeShot()
        }
    }

    function startOnFloor(index) {
        const flow = game.flowItem
        const stage = game.stageItem
        flow.devJump(index - 1)
        flow.ballSaveUntil = 0
        const spot = stage.frame.stairsIcon
        flow.balls.place(flow.mainBall, stage.worldPoint(spot.x, spot.y, index - 1), Qt.vector2d(0, arrivalSpeed))
    }

    function beginGame() {
        rngState = (seedBase + gameIndex * 7919) % 4294967296
        sides = { left: newSide(), right: newSide() }
        plungerState = "idle"
        laneSince = -1
        stillFor = 0
        resetPending = false
        lastClimbTarget = 0
        lastTickTime = simTime
        nextShotAt = simTime + shotEvery
        current = {
            index: gameIndex, startSim: simTime, time: 0, score: 0, reason: "balls",
            floors: [], maxFloor: 1, lost: 0, falls: 0, climbs: 0, flips: 0,
            launches: 0, nudges: 0, longestStill: 0, shots: [], drains: [],
            kickbacks: 0, milestones: ({}), quest: null, kickLog: [], feed: [],
            lamp: { passes: [0, 0], entries: [0, 0], ejects: 0 }
        }
        kickCache = { frame: null, items: [], was: [] }
        kickFiredAt = { left: -1000, right: -1000 }
        lampTrack = { frame: null, hole: null, holding: false, matchesHeld: false, near: new Map() }
        feedPrevYs = new Map()
        ballTags = new Map()
        eventLines = []
        eventSeen = new Map()
        eventPhase = ""
        eventPos = ({ x: 0, y: 0 })
        stillSince = -1
        stuckLogged = false
        traceLines = []
        drainRecord = null
        traceInfo = new Map()
        traceBalls = 0
        nextSampleAt = simTime
        lastKeys = { left: false, right: false }
        lastCross = null
        pendingDrain = null
        lostAt = -1
        prevYs = new Map()
        inlaneMarks = new Map()
        starting = true
        game.inputItem.press()
        game.inputItem.release()
        if (cheat === "stairs")
            for (let n = 1; n <= stairsFloors; ++n)
                Quest.devGrant("stairs." + n)
        for (let n = 1; n < startFloor; ++n) {
            Quest.devGrant("done." + n)
            Quest.devGrant("stairs." + n)
        }
        for (const entry of carriedFlags)
            if (entry.floor < startFloor)
                for (const flag of entry.flags)
                    Quest.devGrant(flag)
        if (startFloor > 1)
            startOnFloor(startFloor)
        starting = false
        lastFloor = game.flowItem.floor
        current.floors.push({ floor: lastFloor, t: 0 })
        current.maxFloor = lastFloor
        botState = "playing"
        lastGoal = { step: game.flowItem.goalStep, floor: lastFloor }
        lastScore = game.flowItem.score
        traceSetup()
        noteGoal(true)
        if (eventsOn) {
            noteEventPosition(game.stageItem.offsetOf(game.stageItem.floorIndex))
            logEvent("view", viewMap())
            logEvent("start", "floor " + lastFloor)
        }
    }

    function traceSetup() {
        const frame = game.stageItem.frame
        if (!traceOn || !frame)
            return
        refreshBodies(frame)
        const flippers = []
        const names = ["left", "right"]
        for (let s = 0; s < 2; ++s) {
            const fl = frame.flippers[s]
            const theta = bodyCache.rest[names[s]] * Math.PI / 180
            flippers.push({
                side: fl.side, px: round1(fl.pivot.x), py: round1(fl.pivot.y), length: round1(fl.length),
                tipx: round1(fl.pivot.x + fl.side * fl.length * Math.cos(theta)),
                tipy: round1(fl.pivot.y + fl.side * fl.length * Math.sin(theta))
            })
        }
        traceGoal("setup", { flippers: flippers })
    }

    function noteScore() {
        if (!current || starting || botState !== "playing")
            return
        const score = game.flowItem.score
        if (score !== lastScore)
            emit({ k: "s", t: traceTime(), score: score, delta: score - lastScore })
        lastScore = score
    }

    function writeTrace() {
        const name = "trace-g" + pad(current.index + 1, 2) + ".jsonl"
        pendingFiles += 1
        Tools.writeFile(outUrl(name), traceLines.join("\n") + "\n", function(saved) {
            if (!saved)
                console.warn("trace not written: " + name)
            pendingFiles -= 1
        })
    }

    function noteGoal(initial) {
        if (!current || (starting && !initial) || botState !== "playing")
            return
        const flow = game.flowItem
        const step = flow.goalStep
        const previous = lastGoal
        if (!initial && step === previous.step && flow.floor === previous.floor)
            return
        lastGoal = { step: step, floor: flow.floor }
        if (!initial && previous.step !== "" && previous.floor === flow.floor && flow.phase === "play" && Quest.step(previous.step).done === true)
            traceGoal("jackpot", { step: previous.step, points: flow.jackpotPoints * flow.floor * flow.multiplier })
        const target = goalTarget()
        traceGoal("goal", { step: step, element: target ? target.id : "", tx: target ? round1(target.x) : null, ty: target ? round1(target.y) : null })
    }

    function endGame(score) {
        if (!current || botState !== "playing")
            return
        releaseFlippers()
        pollQuest()
        for (const kick of current.kickLog)
            if (kick.outcome === "pending") {
                kick.outcome = "game ended"
                kick.ball = null
            }
        current.score = score
        current.time = simTime - current.startSim
        traceGoal("end", { reason: current.reason, score: score })
        logEvent("end", current.reason + " " + score)
        if (traceOn)
            writeTrace()
        if (eventsOn)
            writeEvents()
        results = results.concat([current])
        console.log("game " + (current.index + 1) + " done: " + current.reason + ", " + current.time.toFixed(0) + " s, score " + score
                    + ", highest floor " + current.maxFloor + ", floors " + floorSequence(current))
        current = null
        gameIndex += 1
        botState = "idle"
        writeReport(false)
    }

    function noteFloor() {
        if (!current || starting || botState !== "playing")
            return
        const floor = game.flowItem.floor
        if (floor === lastFloor)
            return
        if (floor < lastFloor) {
            if (resetPending)
                resetPending = false
            else {
                current.falls += 1
                logEvent("fall", lastFloor + " to " + floor)
            }
        } else
            logEvent("climb", lastFloor + " to " + floor)
        current.maxFloor = Math.max(current.maxFloor, floor)
        current.floors.push({ floor: floor, t: simTime - current.startSim })
        traceGoal("floor", { from: lastFloor })
        lastFloor = floor
    }

    function questState() {
        const barrels = {}
        const barrelHits = Quest.count("f1.barrel")
        barrelLetters.forEach((letter, index) => barrels[letter] = barrelHits > index)
        return {
            drawers: Quest.count("f1.drawers"),
            matches: Quest.has("item.matches"),
            lamp: Quest.lightOn(1),
            stairs: Quest.stairsOpen(1),
            started: barrelHits > 0,
            keyOpen: Quest.has("f1.key.open"),
            key: Quest.has("item.key"),
            barrels: barrels
        }
    }

    function brokenBarrels(state) {
        return barrelLetters.filter(letter => state.barrels[letter])
    }

    function pollQuest() {
        const state = questState()
        const elapsed = simTime - current.startSim
        const marks = current.milestones
        const check = function(label, done, type, questId) {
            if (done && marks[label] === undefined) {
                marks[label] = elapsed
                if (type)
                    logEvent(type, questId)
            }
        }
        for (let n = 1; n <= drawersNeeded; ++n)
            check("drawer shut " + n, state.drawers >= n, "item", "f1.drawers " + n)
        check("matches", state.matches, "item", "item.matches")
        check("lamp lit", state.lamp)
        check("stairs open", state.stairs)
        check("barrels started", state.started, "item", "f1.barrels.started")
        for (const letter of barrelLetters)
            check("barrel " + letter, state.barrels[letter], "item", "f1.barrels." + letter)
        check("key drop", state.keyOpen, "item", "f1.key.open")
        check("key taken", state.key, "item", "item.key")
        current.quest = state
        watchFloorLights()
    }

    function refreshKickbacks(frame) {
        if (kickCache.frame === frame)
            return
        const items = []
        walk(frame, function(item) {
            if (item.rechargeMs !== undefined && item.charged !== undefined && item.recharge !== undefined)
                items.push(item)
            return false
        })
        if (kickbackOff)
            holdKickbacksOff(items)
        kickCache = { frame: frame, items: items, was: items.map(item => item.charged) }
    }

    function holdKickbacksOff(items) {
        for (const item of items)
            if (item.charged)
                item.charged = false
    }

    function sideOf(item) {
        return item.position.x < 0 ? "left" : "right"
    }

    function nearestBall(balls, x, y) {
        let best = null
        let bestDistance = Infinity
        for (const ball of balls) {
            const distance = Math.hypot(ball.position.x - x, ball.position.y - y)
            if (distance < bestDistance) {
                best = ball
                bestDistance = distance
            }
        }
        return best
    }

    function tagBall(ball, key) {
        if (!ball)
            return
        const tags = ballTags.get(ball) || { kick: -1000, lamp: -1000 }
        tags[key] = simTime
        ballTags.set(ball, tags)
    }

    function kickStates() {
        const states = { left: { state: "none", since: 0 }, right: { state: "none", since: 0 } }
        for (const item of kickCache.items) {
            const side = sideOf(item)
            const since = simTime - kickFiredAt[side]
            let state = "recharging"
            if (item.charged)
                state = "charged"
            else if (since < kickWindow)
                state = "just fired"
            states[side] = { state: state, since: since }
        }
        return states
    }

    function watchKickbacks(offset, balls) {
        const items = kickCache.items
        for (let i = 0; i < items.length; ++i) {
            const item = items[i]
            const charged = item.charged
            if (kickCache.was[i] && !charged) {
                const side = sideOf(item)
                const ball = nearestBall(balls, item.position.x, item.position.y + offset)
                current.kickbacks += 1
                kickFiredAt[side] = simTime
                logEvent("kickback", side)
                tagBall(ball, "kick")
                current.kickLog.push({
                    side: side, t: simTime - current.startSim, simTime: simTime,
                    vx: ball ? ball.velocity.x : 0, vy: ball ? ball.velocity.y : 0,
                    peakY: -1000, peakX: 0, outcome: "pending", ball: ball
                })
            }
            kickCache.was[i] = charged
        }
        for (const kick of current.kickLog) {
            if (kick.outcome !== "pending")
                continue
            const y = kick.ball ? kick.ball.position.y - offset : -1000
            if (y > kick.peakY) {
                kick.peakY = y
                kick.peakX = kick.ball.position.x
            }
            if (y > kickReturnY)
                kick.outcome = "back in play"
            else if (simTime - kick.simTime >= kickWindow)
                kick.outcome = "still in lane"
            if (kick.outcome !== "pending")
                kick.ball = null
        }
    }

    function refreshLamp(frame) {
        if (lampTrack.frame === frame)
            return
        let hole = null
        walk(game.stageItem, function(item) {
            if (item.holdMs !== undefined && item.questId === "f1.lamp") {
                hole = item
                return true
            }
            return false
        })
        lampTrack = { frame: frame, hole: hole, holding: false, matchesHeld: false, near: new Map() }
    }

    function watchLamp(balls) {
        const hole = lampTrack.hole
        if (!hole)
            return
        const here = hole.worldPosition
        const bucket = lampTrack.matchesHeld ? 1 : 0
        lampTrack.matchesHeld = Quest.itemState("matches") === "held"
        for (const ball of balls) {
            const distance = Math.hypot(ball.position.x - here.x, ball.position.y - here.y)
            const near = lampTrack.near.get(ball) === true
            if (!near && distance < lampNearRadius) {
                current.lamp.passes[bucket] += 1
                lampTrack.near.set(ball, true)
            } else if (near && distance > lampNearRadius + 15)
                lampTrack.near.set(ball, false)
        }
        const holding = hole.holding
        if (holding && !lampTrack.holding)
            current.lamp.entries[bucket] += 1
        if (!holding && lampTrack.holding) {
            current.lamp.ejects += 1
            tagBall(nearestBall(balls, here.x, here.y), "lamp")
        }
        lampTrack.holding = holding
    }

    function feedZone(x) {
        if (x < -outlaneX)
            return "left outlane"
        if (x > outlaneX)
            return "right outlane"
        return x < 0 ? "left inner" : "right inner"
    }

    function watchFeed(offset, balls) {
        const next = new Map()
        for (const ball of balls) {
            const y = ball.position.y - offset
            const before = feedPrevYs.get(ball)
            next.set(ball, y)
            if (before === undefined || before <= feedLineY || y > feedLineY || ball.velocity.y >= 0)
                continue
            const tags = ballTags.get(ball)
            let origin = "field"
            if (tags && simTime - tags.kick < originWindow)
                origin = "kickback return"
            else if (tags && simTime - tags.lamp < originWindow)
                origin = "lamp eject"
            current.feed.push({
                t: simTime - current.startSim, zone: feedZone(ball.position.x), origin: origin,
                x: ball.position.x, vx: ball.velocity.x, vy: ball.velocity.y
            })
        }
        feedPrevYs = next
    }

    function watchStep() {
        const stage = game.stageItem
        const frame = stage.frame
        if (!frame)
            return
        refreshKickbacks(frame)
        refreshLamp(frame)
        const offset = stage.offsetOf(stage.floorIndex)
        const balls = stage.balls.regular
        noteEventPosition(offset)
        watchPhase()
        watchStuck()
        if (kickbackOff)
            holdKickbacksOff(kickCache.items)
        watchKickbacks(offset, balls)
        watchLamp(balls)
        watchFeed(offset, balls)
        traceStep(offset, balls)
    }

    function noteDrain(ball, floorNumber) {
        if (!current || starting || botState !== "playing" || floorNumber !== stepFloor)
            return
        for (const kick of current.kickLog) {
            if (kick.outcome === "pending" && kick.ball === ball) {
                kick.outcome = "drained"
                kick.drainAfter = simTime - kick.simTime
                kick.ball = null
            }
        }
        const flow = game.flowItem
        const lost = lostAt === simTime
        if (flow.phase === "launch" && !lost)
            return
        let outcome = "other"
        if (lost)
            outcome = "lost"
        else if (flow.phase === "play" && flow.saveActive())
            outcome = "saved"
        const cross = lastCross && simTime - lastCross.t < crossingMemory ? lastCross : null
        const cls = cross ? cross.cls : "unknown"
        const lane = cls === "left outlane" ? "left" : cls === "right outlane" ? "right" : ""
        const kick = lane ? cross.kicks[lane] : null
        const event = {
            simTime: simTime, t: simTime - current.startSim, floor: floorNumber, outcome: outcome,
            cls: cls, kickState: kick ? kick.state : "", kickSince: kick ? kick.since : 0,
            x: cross ? cross.x : 0, vx: cross ? cross.vx : 0, vy: cross ? cross.vy : 0, crossed: cross !== null
        }
        current.drains.push(event)
        logEvent("drain", event.cls + (outcome === "saved" ? ", saved" : ""))
        pendingDrain = event
        lastCross = null
        if (traceOn)
            traceDrain(ball, event)
        inlaneMarks.delete(ball)
    }

    function traceDrain(ball, event) {
        const info = infoOf(ball)
        const x = event.crossed ? event.x : info.x
        const where = event.crossed ? event.cls : drainClass(ball, tipsOf(game.stageItem.frame))
        drainRecord = {
            k: "d", t: traceTime(), id: info.id, x: round1(x), side: drainSides[where],
            lastContacts: info.last.slice(), lastFlipperTouch: info.flipperAt === null ? null : Math.round((simTime - info.flipperAt) * 10) / 10,
            outcome: event.outcome, floor: event.floor
        }
        drainLine = traceLines.length
        emit(drainRecord)
    }

    function markDrainLost() {
        if (!traceOn || !drainRecord || drainRecord.t !== traceTime())
            return
        drainRecord.outcome = "lost"
        traceLines[drainLine] = JSON.stringify(drainRecord)
    }

    function noteBallLost() {
        if (!current || starting || botState !== "playing")
            return
        lostAt = simTime
        const zone = pendingDrain && pendingDrain.simTime === simTime ? pendingDrain.cls : "unknown"
        if (pendingDrain && pendingDrain.simTime === simTime) {
            pendingDrain.outcome = "lost"
            markDrainLost()
        }
        current.lost += 1
        logEvent("lost", "ball " + current.lost + ", " + zone)
        traceGoal("ballLost", { lost: current.lost })
        if (game.flowItem.floor > 1)
            resetPending = true
    }

    function noteClimbTarget() {
        const target = game.flowItem.climbTarget
        if (current && !starting && botState === "playing" && target > 0 && lastClimbTarget === 0)
            current.climbs += 1
        lastClimbTarget = target
    }

    function floorSequence(entry) {
        return entry.floors.map(e => e.floor + "@" + Math.round(e.t) + "s").join(" ")
    }

    function yesNo(value) {
        return value ? "yes" : "no"
    }

    function tallyLines(drains) {
        const rows = {}
        for (const cls of drainClasses) {
            rows[cls] = {}
            for (const outcome of drainOutcomes)
                rows[cls][outcome] = 0
        }
        for (const d of drains)
            rows[d.cls][d.outcome === "lost" || d.outcome === "saved" ? d.outcome : "other"] += 1
        const lines = ["| where | lost | saved | other |", "|---|---|---|---|"]
        for (const cls of drainClasses) {
            const row = rows[cls]
            lines.push("| " + cls + " | " + row.lost + " | " + row.saved + " | " + row.other + " |")
        }
        return lines
    }

    function funnelLines(drains, kicks, feed) {
        const lines = [
            "| side | lane entries | kickback fires | back in play | drained | still in lane | mean peak y | mean s to drain | outlane drains lost | outlane drains saved |",
            "|---|---|---|---|---|---|---|---|---|---|"
        ]
        const mean = (rows, field) => rows.length > 0 ? (rows.reduce((sum, row) => sum + field(row), 0) / rows.length).toFixed(1) : "-"
        for (const side of kickSides) {
            const own = kicks.filter(k => k.side === side)
            const count = outcome => own.filter(k => k.outcome === outcome).length
            const drainsOf = outcome => drains.filter(d => d.cls === side + " outlane" && d.outcome === outcome).length
            lines.push("| " + side + " | " + feed.filter(f => f.zone === side + " outlane").length + " | " + own.length
                       + " | " + count("back in play") + " | " + count("drained") + " | " + count("still in lane")
                       + " | " + mean(own.filter(k => k.peakY > -999), k => k.peakY)
                       + " | " + mean(own.filter(k => k.outcome === "drained"), k => k.drainAfter)
                       + " | " + drainsOf("lost") + " | " + drainsOf("saved") + " |")
        }
        return lines
    }

    function kickStateLines(drains) {
        const lines = ["| outlane | kickback state at flipper line | lost | saved | other |", "|---|---|---|---|---|"]
        for (const side of kickSides) {
            for (const state of kickStateNames) {
                const rows = drains.filter(d => d.cls === side + " outlane" && d.kickState === state)
                if (rows.length === 0)
                    continue
                const count = outcome => rows.filter(d => d.outcome === outcome).length
                lines.push("| " + side + " | " + state + " | " + count("lost") + " | " + count("saved") + " | " + count("other") + " |")
            }
        }
        return lines
    }

    function feedLines(feed) {
        const lines = ["| crossing y=" + feedLineY + " | " + feedOrigins.join(" | ") + " | mean vx |", "|---|---|---|---|---|"]
        for (const zone of feedZones) {
            const rows = feed.filter(f => f.zone === zone)
            const meanVx = rows.length > 0 ? rows.reduce((sum, f) => sum + f.vx, 0) / rows.length : 0
            lines.push("| " + zone + " | " + feedOrigins.map(origin => rows.filter(f => f.origin === origin).length).join(" | ")
                       + " | " + meanVx.toFixed(0) + " |")
        }
        return lines
    }

    function lampLine(games) {
        const sum = field => games.reduce((total, g) => total + field(g), 0)
        return "lamp hole: balls within " + lampNearRadius + " px of it " + sum(g => g.lamp.passes[0]) + " without matches in hand, "
               + sum(g => g.lamp.passes[1]) + " with matches; entered the hole " + sum(g => g.lamp.entries[0]) + " and "
               + sum(g => g.lamp.entries[1]) + "; ejects " + sum(g => g.lamp.ejects)
    }

    function formatLines() {
        return [
            "How to read this report. Times are simulation seconds from the start of the game; y is table-local, positive up, with the drain at about -516 and the flipper line at " + flipperLineY + ".",
            "",
            "- Summary table: one row per game. Kickback fires counts the kickbacks that discharged. Crate hits, matches, lamp, stairs and barrels are the floor 1 quest state at the end of the game. Fell down counts floor losses, climbed stairs counts stair climbs.",
            "- Drain tally: every ball that left the table, sorted by where it crossed the flipper line (x beyond +-" + outlaneX + " is an outlane, otherwise left or right of the flipper tips, else centre). Lost ended a ball, saved was returned by the ball save, other is any other drain (launch, floor change, no crossing seen).",
            "- Outlane funnel: lane entries are downward crossings of y=" + feedLineY + " inside an outlane. Each kickback fire follows its ball for " + kickWindow + " s: back in play when the ball rises above y=" + kickReturnY + ", drained when it drains first, still in lane otherwise. Mean peak y is the highest point reached, mean s to drain is the time from fire to drain. The last two columns are the outlane drains of that side.",
            "- Outlane drains by kickback state: the state of that side's kickback when the drained ball crossed the flipper line (charged, just fired within " + kickWindow + " s, recharging, none).",
            "- Lane entry line crossings: downward crossings of y=" + feedLineY + " by zone. Origin is kickback return or lamp eject when that ball was kicked or ejected less than " + originWindow + " s earlier, otherwise field. Mean vx is the horizontal speed at the crossing.",
            "- Lamp: balls that came within " + lampNearRadius + " px of the lamp hole, split by whether the matches were in hand, then entries into the hole by the same split, then ejects.",
            "- Game sections: floors with the time of each floor change, flips, plunger pulls, nudges and the longest time the ball lay still, kickback fires, the lamp line, the quest at the end, milestones with their times, the drain tally, a drain list (t, floor, outcome, where, x, vx, vy at the flipper line crossing, kickback state) and a kickback log (t, side, ball velocity at the fire, peak y and x, outcome).",
            "- Options: aim=1 makes the skill good/average bot choose the paddle hit point with aimFraction(side, target), a simple model of where on the flipper the ball must be struck to leave towards the current goal element (Quest.nextStep(floor).element), with the skill noise on top. kickback=off keeps both kickbacks uncharged for the whole game (the report then shows no fires). trace=1 writes trace-gNN.jsonl next to this report. shotmap=<file> (with aim=1) loads a ShotMap result json (results[].side, mode, f, hits) and, for the current goal element, picks a paddle point from the shots that hit it for the ball situation (dead = nearly still on the paddle, roll = moving on it, fall = still above it), falling back to the aimFraction model when the table has none. aimspread=<x> scales the skill noise on the chosen hit point (default 0.5, 0 = exact). cradle=1 lets the bot catch a slow ball (incoming speed under the skill limit, good 900 px/s always, average 600 px/s half the time, weak never) by raising the flipper and holding it; once the ball has lain under " + settleSpeed + " px/s for " + settleSeconds + " s the flipper drops and the bot flips when the rolling ball reaches the chosen point (roll entries of the table, or the model). The k=g records follow the goal: goal (each change of the goal step, with its element), jackpot, floor, flag and counter (a quest flag or counter as it is set, with its name and value) and hit (every floor element report with its quest id, the captive ball end sensor included). The trace then holds k=h records (catch/miss attempts with the ball speed; settled, bounce, lost, timeout and dropped outcomes) and every k=f press carries cf (ball position along the paddle, as a fraction, or the predicted landing point before contact), chosen and via (cradle, paddle, fall or catch). floor=N (default 1) starts each game on floor N, with floors 1 to N-1 done and their stairs open, and the ball enters from the stairs as after a climb. shots=<s> saves the window every s seconds to shots/gNN-NNNNN.png. events=1 writes events-gNN.jsonl with one line per event (t in seconds from the game start, type, floor, x, y, detail); the view event maps stage coordinates to window pixels. phone=1 makes the window 411x891 (the phone size) with the phone's safe-area insets (top 37, bottom 49 px) instead of the desktop window (field width by 1180 px).",
            "- Trace files: one JSON object per line, t is seconds from the start of the game, x and y are floor-local (y up). k=t: ball sample every 1/30 s (floor, id, x, y, vx, vy). k=c: ball contact (id, what = questId or element type with L/R side, wall for anything plain, Ball for another ball, x, y, speed). k=f: flipper key change (side L/R, on). k=d: drain (id, x, side = L-out, L-flip, centre, R-flip or R-out, lastContacts = the last 3 different contacts, lastFlipperTouch = seconds since the ball last touched a flipper or null, outcome, floor). k=g: goal events (what = setup with the flipper pivots and lengths, goal for a new step with its element and target position, jackpot, floor, ballLost, end). k=s: score change (score, delta). k=a: aim choice (side, f = hit point as a fraction of the flipper length, target element and position, mode = dead, roll or fall, src = table or model).",
            ""
        ]
    }

    function reportText() {
        const lines = []
        lines.push("# GameBot: skill `" + skillName + "`, cheat `" + cheat + "`")
        lines.push("")
        lines.push(results.length + " of " + gameCount + " games, seed " + seedBase + ", max " + maxGame + " s per game (simulation time), speed x" + speed + ".")
        lines.push("")
        lines.push("Options: aim " + (aimOn ? "on" : "off") + ", cradle " + (cradleOn ? "on" : "off") + ", trace " + (traceOn ? "on" : "off") + ", kickbacks " + (kickbackOff ? "forced uncharged" : "normal") + ".")
        lines.push("")
        lines.push("Quest state is reset before every game (Quest.resetNight()), so floor 1 progress starts from zero in each game"
                   + (cheat === "stairs" ? "; cheat=stairs then grants stairs.1 to stairs." + stairsFloors + "." : "."))
        lines.push("")
        for (const line of formatLines())
            lines.push(line)
        lines.push("| game | time s | score | highest floor | balls lost | kickback fires | drawers shut | matches | lamp | stairs | barrels | fell down | climbed stairs | end |")
        lines.push("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
        for (const g of results) {
            const q = g.quest
            lines.push("| " + (g.index + 1) + " | " + g.time.toFixed(0) + " | " + g.score + " | " + g.maxFloor + " | " + g.lost
                       + " | " + g.kickbacks + " | " + q.drawers + "/" + drawersNeeded + " | " + yesNo(q.matches) + " | " + yesNo(q.lamp)
                       + " | " + yesNo(q.stairs) + " | " + brokenBarrels(q).length + "/" + barrelLetters.length
                       + " | " + g.falls + " | " + g.climbs + " | " + g.reason + " |")
        }
        if (results.length > 0) {
            const mean = field => results.reduce((sum, g) => sum + field(g), 0) / results.length
            lines.push("")
            lines.push("Mean game length " + mean(g => g.time).toFixed(1) + " s, mean score " + mean(g => g.score).toFixed(0)
                       + ", mean kickback fires " + mean(g => g.kickbacks).toFixed(1) + ", mean drawers shut " + mean(g => g.quest.drawers).toFixed(1)
                       + ", mean barrels broken " + mean(g => brokenBarrels(g.quest).length).toFixed(1) + ".")
        }
        const allDrains = []
        for (const g of results)
            for (const d of g.drains)
                allDrains.push(d)
        lines.push("")
        lines.push("## Drain tally, all games")
        lines.push("")
        for (const line of tallyLines(allDrains))
            lines.push(line)
        const allKicks = []
        const allFeed = []
        for (const g of results) {
            for (const k of g.kickLog)
                allKicks.push(k)
            for (const f of g.feed)
                allFeed.push(f)
        }
        lines.push("")
        lines.push("## Outlane funnel, all games")
        lines.push("")
        for (const line of funnelLines(allDrains, allKicks, allFeed))
            lines.push(line)
        lines.push("")
        lines.push("## Outlane drains by kickback state, all games")
        lines.push("")
        for (const line of kickStateLines(allDrains))
            lines.push(line)
        lines.push("")
        lines.push("## Where balls cross the lane entry line, all games")
        lines.push("")
        for (const line of feedLines(allFeed))
            lines.push(line)
        lines.push("")
        lines.push("## Lamp, all games")
        lines.push("")
        lines.push(lampLine(results))
        for (const g of results) {
            lines.push("")
            lines.push("## Game " + (g.index + 1))
            lines.push("")
            lines.push("- floors: " + floorSequence(g))
            lines.push("- flips " + g.flips + ", plunger pulls " + g.launches + ", nudges " + g.nudges + ", longest still " + g.longestStill.toFixed(1) + " s")
            if (g.shots.length > 0)
                lines.push("- shots: " + g.shots.join(", "))
            lines.push("- kickback fires " + g.kickbacks)
            lines.push("- " + lampLine([g]))
            const q = g.quest
            lines.push("- floor 1 quest at end: drawers shut " + q.drawers + "/" + drawersNeeded + ", matches " + yesNo(q.matches) + ", lamp lit " + yesNo(q.lamp)
                       + ", stairs open " + yesNo(q.stairs) + ", barrels " + brokenBarrels(q).join("") + " (" + brokenBarrels(q).length + "/" + barrelLetters.length
                       + "), key dropped " + yesNo(q.keyOpen) + ", key taken " + yesNo(q.key))
            const marks = Object.keys(g.milestones).sort((a, b) => g.milestones[a] - g.milestones[b])
            lines.push("- milestones: " + (marks.length > 0 ? marks.map(label => label + " @" + g.milestones[label].toFixed(0) + "s").join(", ") : "none"))
            lines.push("")
            for (const line of tallyLines(g.drains))
                lines.push(line)
            if (g.drains.length > 0) {
                lines.push("")
                lines.push("| t s | floor | outcome | where | x | vx | vy | kickback |")
                lines.push("|---|---|---|---|---|---|---|---|")
                for (const d of g.drains) {
                    const kick = d.kickState === "" ? "-" : d.kickState + (d.kickState === "charged" ? "" : " " + Math.min(d.kickSince, 99).toFixed(1) + " s ago")
                    lines.push("| " + d.t.toFixed(1) + " | " + d.floor + " | " + d.outcome + " | " + d.cls + (d.crossed ? "" : " (no crossing)")
                               + " | " + d.x.toFixed(0) + " | " + d.vx.toFixed(0) + " | " + d.vy.toFixed(0) + " | " + kick + " |")
                }
            }
            if (g.kickLog.length > 0) {
                lines.push("")
                lines.push("| t s | kickback | ball vx | ball vy | peak y | peak x | outcome |")
                lines.push("|---|---|---|---|---|---|---|")
                for (const k of g.kickLog)
                    lines.push("| " + k.t.toFixed(1) + " | " + k.side + " | " + k.vx.toFixed(0) + " | " + k.vy.toFixed(0) + " | "
                               + (k.peakY > -999 ? k.peakY.toFixed(0) : "-") + " | " + k.peakX.toFixed(0) + " | " + k.outcome + " |")
            }
        }
        return lines.join("\n") + "\n"
    }

    function writeReport(last) {
        Tools.writeFile(outUrl("report.md"), reportText(), function(saved) {
            if (!saved)
                console.warn("report not written, run with QML_XHR_ALLOW_FILE_WRITE=1 and an existing " + outDir)
            if (last)
                Qt.exit(saved ? 0 : 1)
        })
    }

    function tick() {
        const flow = game.flowItem
        if (botState === "boot") {
            if (flow.phase !== "attract" || !game.stageItem.frame)
                return
            if (shotmapPath !== "" && aimOn) {
                if (!shotTableTried)
                    loadShotTable()
                if (shotTableLoading)
                    return
            }
            world = findWorld()
            if (!world) {
                console.log("FAIL world not found")
                Qt.exit(2)
                return
            }
            console.log("GameBot " + skillName + ", " + gameCount + " games, cheat " + cheat + ", speed x" + speed)
            botState = "idle"
        } else if (botState === "idle") {
            if (gameIndex >= gameCount) {
                botState = "finished"
                exitTimer.start()
            } else if (flow.phase === "attract" && !flow.startLocked)
                beginGame()
        }
    }

    LighthouseGame {
        id: game
        anchors.fill: parent
        Component.onCompleted: {
            if (root.phoneSize) {
                game.safeTop = root.phoneTopInset
                game.safeBottom = root.phoneBottomInset
            }
        }
    }

    Connections {
        target: root.world
        ignoreUnknownSignals: true

        function onStepped() {
            root.onWorldStepped()
        }
    }

    Connections {
        target: game.flowItem

        function onShiftEnded(score) {
            root.endGame(score)
        }

        function onBallLost() {
            root.noteBallLost()
        }

        function onFloorChanged() {
            root.noteFloor()
        }

        function onClimbTargetChanged() {
            root.noteClimbTarget()
        }

        function onGoalStepChanged() {
            root.noteGoal(false)
        }

        function onScoreChanged() {
            root.noteScore()
        }
    }

    Connections {
        target: game.stageItem

        function onDrained(ball, floorNumber) {
            root.noteDrain(ball, floorNumber)
        }
    }

    Connections {
        target: Quest
        ignoreUnknownSignals: true

        function onFlagSet(flag) {
            root.noteQuest("flag", { name: flag })
        }

        function onCounterChanged(name, value) {
            root.noteQuest("counter", { name: name, value: value })
        }
    }

    Timer {
        interval: 50
        repeat: true
        running: true
        onTriggered: root.tick()
    }

    Timer {
        id: exitTimer
        interval: 300
        repeat: true
        onTriggered: {
            if (root.pendingFiles > 0)
                return
            stop()
            root.writeReport(true)
        }
    }
}

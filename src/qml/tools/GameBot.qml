import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"
import "floortools.js" as Tools

Window {
    id: root

    readonly property var args: Tools.parseArgs(harnessArgs)
    readonly property string skillName: String(args.skill || "average")
    readonly property var skills: ({
        weak: { reaction: 0.12, jitter: 0.12, miss: 0.25, hold: 0.12, aim: [0.15, 0.9], pull: [0.1, 0.45] },
        average: { reaction: 0.06, jitter: 0.06, miss: 0.1, hold: 0.15, aim: [0.25, 0.8], pull: [0.2, 0.45] },
        good: { reaction: 0.02, jitter: 0.02, miss: 0.03, hold: 0.18, aim: [0.35, 0.7], pull: [0.3, 0.45] }
    })
    readonly property var skill: skills[skillName] || skills.average
    readonly property int gameCount: parseInt(args.games || "1")
    readonly property int seedBase: parseInt(args.seed || "1")
    readonly property real maxGame: parseFloat(args.maxgame || "300")
    readonly property real shotEvery: parseFloat(args.shots || "0")
    readonly property int speed: Math.max(1, parseInt(args.speed || "1"))
    readonly property string cheat: String(args.cheat || "none")
    readonly property string outDir: String(args.out || "tmp/gamebot")
    readonly property real stillSpeed: 8
    readonly property real stillNudgeSeconds: 2.5
    readonly property real stalledSpeed: 60
    readonly property real paddleReach: 24
    readonly property real contactDistance: 19
    readonly property real incomingSpeed: 40
    readonly property real incomingHorizon: 0.3
    readonly property real flipLead: 0.11
    readonly property real tipMargin: 26
    readonly property real raisedFall: 300
    readonly property real raisedLiftRatio: 0.5
    readonly property int stairsFloors: 9
    readonly property var barrelLetters: ["B", "E", "C", "Z", "K", "A"]
    readonly property int crateNeeded: 3
    readonly property real flipperLineY: -420
    readonly property real outlaneX: 144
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

    property var world: null
    property string botState: "boot"
    property real simTime: 0
    property real lastTickTime: 0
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
    property int pendingShots: 0
    property var prevYs: new Map()
    property var lastCross: null
    property var pendingDrain: null
    property real lostAt: -1
    property int stepFloor: 1
    property var kickCache: ({ frame: null, items: [], was: [] })
    property var kickFiredAt: ({ left: -1000, right: -1000 })
    property var lampTrack: ({ frame: null, hole: null, holding: false, matchesHeld: false, near: new Map() })
    property var feedPrevYs: new Map()
    property var ballTags: new Map()

    width: 436
    height: 1180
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

    function outUrl(name) {
        const base = outDir.charAt(0) === "/" ? outDir : "../../../" + outDir
        return Qt.resolvedUrl(base + "/" + name)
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
        bodyCache = { frame: frame, left: flipperBody(frame, 1), right: flipperBody(frame, -1) }
    }

    function newSide() {
        return { zone: false, struck: false, missed: false, noise: 0, reactAt: 0, aim: 0, stall: 0, holdUntil: 0, active: false, wasIncoming: false }
    }

    function releaseFlippers() {
        game.inputItem.keyLeft = false
        game.inputItem.keyRight = false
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

    function trackCrossings(frame, offset, balls) {
        const next = new Map()
        for (const ball of balls) {
            const y = ball.position.y - offset
            const before = prevYs.get(ball)
            next.set(ball, y)
            if (before !== undefined && before > flipperLineY && y <= flipperLineY && ball.velocity.y < 0)
                lastCross = {
                    t: simTime, x: ball.position.x, vx: ball.velocity.x, vy: ball.velocity.y,
                    cls: classifyDrain(ball.position.x, tipsOf(frame)), kicks: kickStates()
                }
        }
        prevYs = next
    }

    function steerFlippers() {
        const flow = game.flowItem
        const stage = game.stageItem
        const input = game.inputItem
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
            let incoming = false
            let contactIn = 0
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
                }
            }
            const tracking = onPaddle || incoming
            const fresh = incoming && !st.wasIncoming && !st.active
            st.wasIncoming = incoming
            if (tracking && (!st.zone || fresh)) {
                st.zone = true
                st.aim = fl.length * between(skill.aim)
                st.missed = random() < skill.miss
                st.noise = (random() - 0.5) * 2 * skill.jitter
                st.reactAt = simTime + skill.reaction
                st.struck = false
            } else if (!tracking)
                st.zone = false
            if (incoming && !onPaddle && !st.missed && !st.struck && !st.active && contactIn <= flipLead + st.noise) {
                st.struck = true
                st.active = true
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
                current.flips += 1
                st.holdUntil = simTime + skill.hold
            }
            if (st.active && !stalled && simTime >= st.holdUntil)
                st.active = false
        }
        input.keyLeft = sides.left.active
        input.keyRight = sides.right.active
    }

    function onWorldStepped() {
        simTime += world.timeStep
        if (botState === "playing" && current) {
            watchStep()
            steerFlippers()
        }
        stepFloor = game.flowItem.floor
        if (extraStepping || speed <= 1)
            return
        extraStepping = true
        for (let i = 1; i < speed && world.running; ++i)
            world.step()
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
            stillFor = 0
        }
    }

    function takeShot() {
        shotCount += 1
        const name = "shot-" + pad(shotCount, 3) + "-g" + (current.index + 1) + "-t" + Math.round(simTime - current.startSim)
                   + "s-f" + game.flowItem.floor + ".png"
        current.shots.push(name)
        pendingShots += 1
        root.contentItem.grabToImage(function(result) {
            if (!result.saveToFile(outUrl(name)))
                console.log("shot not saved: " + name)
            pendingShots -= 1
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

    function beginGame() {
        rngState = (seedBase + gameIndex * 7919) % 4294967296
        Quest.resetNight()
        if (cheat === "stairs")
            for (let n = 1; n <= stairsFloors; ++n)
                Quest.devGrant("stairs." + n)
        game.stageItem.reload()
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
        lastCross = null
        pendingDrain = null
        lostAt = -1
        prevYs = new Map()
        starting = true
        game.inputItem.press()
        game.inputItem.release()
        starting = false
        lastFloor = game.flowItem.floor
        current.floors.push({ floor: lastFloor, t: 0 })
        current.maxFloor = lastFloor
        botState = "playing"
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
            else
                current.falls += 1
        }
        current.maxFloor = Math.max(current.maxFloor, floor)
        current.floors.push({ floor: floor, t: simTime - current.startSim })
        lastFloor = floor
    }

    function questState() {
        const barrels = {}
        for (const letter of barrelLetters)
            barrels[letter] = Quest.has("f1.barrels." + letter)
        return {
            crate: Quest.count("f1.crate"),
            matches: Quest.has("item.matches"),
            lamp: Quest.lightOn(1),
            stairs: Quest.stairsOpen(1),
            started: Quest.has("f1.barrels.started"),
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
        const check = function(label, done) {
            if (done && marks[label] === undefined)
                marks[label] = elapsed
        }
        for (let n = 1; n <= crateNeeded; ++n)
            check("crate hit " + n, state.crate >= n)
        check("matches", state.matches)
        check("lamp lit", state.lamp)
        check("stairs open", state.stairs)
        check("barrels started", state.started)
        for (const letter of barrelLetters)
            check("barrel " + letter, state.barrels[letter])
        check("key drop", state.keyOpen)
        check("key taken", state.key)
        current.quest = state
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
        kickCache = { frame: frame, items: items, was: items.map(item => item.charged) }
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
        watchKickbacks(offset, balls)
        watchLamp(balls)
        watchFeed(offset, balls)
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
        pendingDrain = event
        lastCross = null
    }

    function noteBallLost() {
        if (!current || starting || botState !== "playing")
            return
        lostAt = simTime
        if (pendingDrain && pendingDrain.simTime === simTime)
            pendingDrain.outcome = "lost"
        current.lost += 1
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
            ""
        ]
    }

    function reportText() {
        const lines = []
        lines.push("# GameBot: skill `" + skillName + "`, cheat `" + cheat + "`")
        lines.push("")
        lines.push(results.length + " of " + gameCount + " games, seed " + seedBase + ", max " + maxGame + " s per game (simulation time), speed x" + speed + ".")
        lines.push("")
        lines.push("Quest state is reset before every game (Quest.resetNight()), so floor 1 progress starts from zero in each game"
                   + (cheat === "stairs" ? "; cheat=stairs then grants stairs.1 to stairs." + stairsFloors + "." : "."))
        lines.push("")
        for (const line of formatLines())
            lines.push(line)
        lines.push("| game | time s | score | highest floor | balls lost | kickback fires | crate hits | matches | lamp | stairs | barrels | fell down | climbed stairs | end |")
        lines.push("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
        for (const g of results) {
            const q = g.quest
            lines.push("| " + (g.index + 1) + " | " + g.time.toFixed(0) + " | " + g.score + " | " + g.maxFloor + " | " + g.lost
                       + " | " + g.kickbacks + " | " + q.crate + "/" + crateNeeded + " | " + yesNo(q.matches) + " | " + yesNo(q.lamp)
                       + " | " + yesNo(q.stairs) + " | " + brokenBarrels(q).length + "/" + barrelLetters.length
                       + " | " + g.falls + " | " + g.climbs + " | " + g.reason + " |")
        }
        if (results.length > 0) {
            const mean = field => results.reduce((sum, g) => sum + field(g), 0) / results.length
            lines.push("")
            lines.push("Mean game length " + mean(g => g.time).toFixed(1) + " s, mean score " + mean(g => g.score).toFixed(0)
                       + ", mean kickback fires " + mean(g => g.kickbacks).toFixed(1) + ", mean crate hits " + mean(g => g.quest.crate).toFixed(1)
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
            lines.push("- floor 1 quest at end: crate hits " + q.crate + "/" + crateNeeded + ", matches " + yesNo(q.matches) + ", lamp lit " + yesNo(q.lamp)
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
                console.log("report not written, run with QML_XHR_ALLOW_FILE_WRITE=1 and an existing " + outDir)
            if (last)
                Qt.exit(saved ? 0 : 1)
        })
    }

    function tick() {
        const flow = game.flowItem
        if (botState === "boot") {
            if (flow.phase !== "attract" || !game.stageItem.frame)
                return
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
        } else if (botState === "playing" && current)
            manage()
    }

    LighthouseGame {
        id: game
        anchors.fill: parent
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
    }

    Connections {
        target: game.stageItem

        function onDrained(ball, floorNumber) {
            root.noteDrain(ball, floorNumber)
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
            if (root.pendingShots > 0)
                return
            stop()
            root.writeReport(true)
        }
    }
}

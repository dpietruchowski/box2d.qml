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
        weak: { reaction: 0.12, miss: 0.35, hold: 0.12, powerSpread: 0.6, aim: [0.15, 0.9] },
        average: { reaction: 0.06, miss: 0.2, hold: 0.15, powerSpread: 0.3, aim: [0.25, 0.8] },
        good: { reaction: 0.02, miss: 0.05, hold: 0.18, powerSpread: 0.1, aim: [0.35, 0.7] }
    })
    readonly property var skill: skills[skillName] || skills.average
    readonly property int gameCount: parseInt(args.games || "1")
    readonly property int seedBase: parseInt(args.seed || "1")
    readonly property int floorNumber: Math.max(1, Math.min(10, parseInt(args.floor || "1")))
    readonly property string outDir: String(args.out || "tmp/playtest/l" + (floorNumber < 10 ? "0" : "") + floorNumber)
    readonly property real maxGame: parseFloat(args.maxgame || "600")
    readonly property real carrySpeed: 1500
    readonly property real carryBoost: 1400
    readonly property bool carryEntry: String(args.entry || "") === "carry"
    readonly property bool topEntry: String(args.entry || "top") === "top"
    readonly property bool laneEntry: String(args.entry || "") === "lane"
    readonly property real laneBoost: 1400
    readonly property real stillSpeed: 8
    readonly property real stillSeconds: 3
    readonly property int ballsPerGame: parseInt(args.balls || "3")
    readonly property real cell: 20
    readonly property int cols: Math.ceil(Theme.fieldWidth / cell)
    readonly property int rows: Math.ceil(Theme.fieldHeight / cell)
    readonly property real laneX: 182
    readonly property var itemSources: ({
        matches: 1, key: 1, kerosene: 2, rope: 2, logbook: 4, wick: 6, oilcan: 6
    })

    property var games: []
    property var elementIds: []
    property var missionKeys: []
    property var heat: []
    property var rngState: 1
    property var currentGame: null
    property var gameList: []
    property int gameIndex: 0
    property var floor: null

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    visible: true
    color: Theme.backdrop
    title: "PlayBot"

    function random() {
        rngState = (rngState * 1664525 + 1013904223) % 4294967296
        return rngState / 4294967296
    }

    function walk(item, visit) {
        visit(item)
        const kids = item.children
        if (!kids)
            return
        for (let i = 0; i < kids.length; ++i)
            walk(kids[i], visit)
    }

    function flipperBody(frame, side) {
        let found = null
        walk(frame, function(item) {
            if (!found && item.pivotPosition !== undefined && item.lowerAngle !== undefined && item.side === side)
                found = item
        })
        return found
    }

    function scanFloor(floorItem) {
        const elements = []
        const missions = []
        walk(floorItem, function(item) {
            if (typeof item.questId === "string" && item.questId !== "" && elements.indexOf(item.questId) < 0)
                elements.push(item.questId)
            if (item.memberIds !== undefined && item.progress !== undefined)
                missions.push(item)
        })
        elementIds = elements
        missionKeys = missions.map(missionKey)
        return missions
    }

    function missionKey(m) {
        return String(m.questKey || m.symbol)
    }

    function entryPath(frame) {
        const info = Quest.floorInfo(floorNumber)
        return [frame.lift(info.entrySide * 200, 400),
                frame.lift(info.stairsSide * 200, 405),
                frame.lift(info.stairsSide * 200, 470)]
    }

    function* playGame(index) {
        rngState = (seedBase + index * 7919) % 4294967296
        host.unload()
        Quest.resetNight()
        host.prepareQuest(floorNumber, "dark", false)
        for (const name of carriedItems())
            Quest.give(name)
        const floorItem = host.load()
        yield
        floorItem.recordHits = true
        floor = floorItem
        const missions = scanFloor(floorItem)
        const frame = host.frame
        const plunger = frame.plunger
        const entry = plunger || !carryEntry ? [] : entryPath(frame)
        const spawnPoint = plunger ? frame.launchPoint : (carryEntry ? entry[0] : (topEntry ? frame.lift(0, 410) : frame.entryPoint))
        const laneSide = plunger ? 1 : frame.entrySide
        const flipperY = frame.flippers[0].pivot.y
        const laneLow = flipperY + 5
        if (index === 0)
            console.log("load floor " + host.floorIndex + " " + host.floorName + " index " + floorItem.index + " entrySide " + frame.entrySide + " spawn " + spawnPoint.x + " " + spawnPoint.y)

        const game = {
            index: index, time: 0, drained: 0, stuck: 0, escaped: 0, dead: 0, climbs: 0,
            firstMission: -1, missionTimes: {}, flips: 0, laneResets: 0, end: "timeout",
            launches: 0, cleared: 0, central: 0, lampTime: -1, itemTime: -1, openTime: -1
        }
        const floorItems = Object.keys(itemSources).filter(name => itemSources[name] === floorNumber)
        let ball = null
        let launched = false
        let pulled = false
        let pullAt = 0
        let releaseAt = 0
        let spawnAt = 0.5
        let still = 0
        let ballResets = 0
        let launchT = -1
        let cleared = false
        let drainNow = false
        let climbNow = false
        let carrying = false
        let carryIdx = 0
        let steps = 0
        const zone = { left: false, right: false }
        const struck = { left: false, right: false }
        const missed = { left: false, right: false }
        const reactAt = { left: 0, right: 0 }
        const aim = { left: 0, right: 0 }
        const stall = { left: 0, right: 0 }
        const holdUntil = { left: 0, right: 0 }
        const active = { left: false, right: false }
        const bodies = { left: flipperBody(frame, 1), right: flipperBody(frame, -1) }
        const dt = host.world.timeStep
        let t = 0
        let nextTrace = 0

        drainHandler.target = frame
        climbHandler.target = frame
        drainHandler.game = () => drainNow = true
        climbHandler.game = () => climbNow = true

        while (true) {
            host.world.step()
            SimClock.flush()
            t += dt
            steps += 1

            if (carrying && ball) {
                let remaining = carrySpeed * dt
                let x = ball.position.x
                let y = ball.position.y
                while (remaining > 0 && carryIdx < entry.length) {
                    const target = entry[carryIdx]
                    const dx = target.x - x
                    const dy = target.y - y
                    const distance = Math.hypot(dx, dy)
                    if (distance <= remaining) {
                        x = target.x
                        y = target.y
                        remaining -= distance
                        carryIdx += 1
                    } else {
                        x += dx / distance * remaining
                        y += dy / distance * remaining
                        remaining = 0
                    }
                }
                ball.position = Qt.vector2d(x, y)
                if (carryIdx >= entry.length) {
                    carrying = false
                    ball.type = Body.Dynamic
                    ball.isBall = true
                    ball.held = false
                    ball.velocity = Qt.vector2d(0, carryBoost)
                }
            }

            if (!ball && t >= spawnAt && game.drained < ballsPerGame) {
                ball = host.spawnBall(spawnPoint)
                launched = false
                pulled = false
                pullAt = t + 400 * dt
                still = 0
                ballResets = 0
                launchT = -1
                if (!plunger) {
                    if (carryEntry) {
                        ball.isBall = false
                        ball.held = true
                        ball.type = Body.Kinematic
                        carrying = true
                        carryIdx = 0
                    } else if (topEntry)
                        ball.velocity = Qt.vector2d(0, -150)
                    else if (laneEntry)
                        ball.velocity = Qt.vector2d(0, laneBoost)
                    else if (frame.rightEntry)
                        ball.velocity = Qt.vector2d(-600, 0)
                    launched = true
                    launchT = t
                    cleared = false
                    game.launches += 1
                }
            }

            if (ball && !launched) {
                if (!pulled && t >= pullAt) {
                    plunger.pull()
                    pulled = true
                    releaseAt = t
                } else if (pulled && t >= releaseAt && (plunger.pullFraction >= 0.9 || t >= releaseAt + 1)) {
                    const power = Math.max(0.9, Math.min(1, 0.95 + (random() - 0.5) * skill.powerSpread))
                    plunger.release(power)
                    launched = true
                    for (let k = 0; k < 40; ++k) {
                        host.world.step()
                        SimClock.flush()
                    }
                    launchT = t
                    cleared = false
                    game.launches += 1
                }
            }

            if (drainNow) {
                drainNow = false
                game.drained += 1
                if (ball && Math.abs(ball.position.x) < 50)
                    game.central += 1
                if (ball) {
                    ball.destroy()
                    ball = null
                }
                spawnAt = t + 1
            }
            if (climbNow) {
                climbNow = false
                game.climbs += 1
                game.end = "stairs"
                break
            }

            if (ball && !carrying) {
                const p = ball.position
                const v = ball.velocity
                if (args.trace && index === 0 && t >= nextTrace) {
                    nextTrace = t + 0.25
                    console.log("trace " + t.toFixed(2) + " x " + p.x.toFixed(1) + " y " + p.y.toFixed(1) + " v " + v.x.toFixed(0) + " " + v.y.toFixed(0) + " launched " + launched + " flips " + game.flips + " rotL " + bodies.left.rotation.toFixed(1) + " rotR " + bodies.right.rotation.toFixed(1))
                }
                const speed = Math.hypot(v.x, v.y)
                const field = frame.field
                const r = frame.ballRadius
                if (p.x < field.x - r || p.x > field.x + field.width + r || p.y > field.y + field.height + r || p.y < field.y - r) {
                    game.escaped += 1
                    game.drained += 1
                    ball.destroy()
                    ball = null
                    spawnAt = t + 1
                } else if (launched) {
                    if (speed < stillSpeed) {
                        game.dead += dt
                        still += dt
                    } else
                        still = 0
                    if (!cleared && launchT >= 0 && (p.y > -300 || p.x * laneSide < 170)) {
                        cleared = true
                        game.cleared += 1
                    }
                    if (still >= stillSeconds && Math.abs(p.x) > laneX && p.y < laneLow && ballResets < 3) {
                        game.laneResets += 1
                        ballResets += 1
                        ball.position = spawnPoint
                        ball.velocity = Qt.vector2d(0, 0)
                        launched = false
                        pulled = false
                        pullAt = t + 0.3
                        still = 0
                    } else if (still >= stillSeconds) {
                        game.stuck += 1
                        console.log("stuck game " + game.index + " at " + p.x.toFixed(1) + " " + p.y.toFixed(1) + " speed " + speed.toFixed(1))
                        game.drained += 1
                        ball.position = Qt.vector2d(0, -3000)
                        ball.destroy()
                        ball = null
                        spawnAt = t + 0.5
                    }
                }
                if (ball && launched) {
                    for (const s of ["left", "right"]) {
                        const fl = frame.flippers[s === "left" ? 0 : 1]
                        const theta = bodies[s].rotation * Math.PI / 180
                        const dx = fl.side * Math.cos(theta)
                        const dy = fl.side * Math.sin(theta)
                        const sign = dx > 0 ? 1 : -1
                        const rx = p.x - fl.pivot.x
                        const ry = p.y - fl.pivot.y
                        const along = rx * dx + ry * dy
                        const above = (rx * -dy + ry * dx) * sign
                        const onPaddle = along >= 0 && along <= fl.length && above >= -4 && above <= 24
                        if (onPaddle && !zone[s]) {
                            zone[s] = true
                            const range = skill.aim
                            aim[s] = fl.length * (range[0] + random() * (range[1] - range[0]))
                            missed[s] = random() < skill.miss
                            reactAt[s] = t + skill.reaction
                            struck[s] = false
                        } else if (!onPaddle)
                            zone[s] = false
                        const stalled = onPaddle && speed < 60
                        stall[s] = stalled ? stall[s] + dt : 0
                        if (stalled && active[s] && stall[s] >= skill.hold) {
                            active[s] = false
                            struck[s] = false
                            reactAt[s] = t + skill.reaction
                            stall[s] = 0
                        }
                        if (onPaddle && !missed[s] && !struck[s] && !active[s] && t >= reactAt[s] && (along >= aim[s] || stalled)) {
                            struck[s] = true
                            active[s] = true
                            game.flips += 1
                            holdUntil[s] = t + skill.hold
                        }
                        if (active[s] && !stalled && t >= holdUntil[s])
                            active[s] = false
                    }
                    frame.leftActive = active.left
                    frame.rightActive = active.right
                    if (steps % 5 === 0) {
                        const col = Math.floor((p.x - Theme.fieldLeft) / cell)
                        const row = Math.floor((Theme.fieldTop - p.y) / cell)
                        if (col >= 0 && col < cols && row >= 0 && row < rows)
                            heat[row * cols + col] = (heat[row * cols + col] || 0) + 1
                    }
                }
            }

            if (steps % 30 === 0) {
                if (game.lampTime < 0 && Quest.lightOn(floorNumber))
                    game.lampTime = t
                if (game.itemTime < 0 && floorItems.length > 0 && floorItems.every(name => Quest.itemState(name) !== "none"))
                    game.itemTime = t
                if (game.openTime < 0 && Quest.stairsOpen(floorNumber))
                    game.openTime = t
                for (const m of missions)
                    if (m.done && game.missionTimes[missionKey(m)] === undefined) {
                        game.missionTimes[missionKey(m)] = t
                        if (game.firstMission < 0)
                            game.firstMission = t
                    }
            }

            if (game.drained >= ballsPerGame) {
                game.end = "balls"
                break
            }
            if (t >= maxGame) {
                game.end = "timeout"
                break
            }
        }
        if (game.lampTime < 0 && Quest.lightOn(floorNumber))
            game.lampTime = t
        if (game.itemTime < 0 && floorItems.length > 0 && floorItems.every(name => Quest.itemState(name) !== "none"))
            game.itemTime = t
        if (game.openTime < 0 && Quest.stairsOpen(floorNumber))
            game.openTime = t
        game.time = t
        game.hits = {}
        for (const id of floor.hitLog)
            game.hits[id] = (game.hits[id] || 0) + 1
        game.missionsDone = Object.keys(game.missionTimes).length
        game.missionCount = missions.length
        if (ball)
            ball.destroy()
        frame.leftActive = false
        frame.rightActive = false
        return game
    }

    function carriedItems() {
        if (args.items !== undefined)
            return args.items === "none" ? [] : String(args.items).split(",")
        return Object.keys(itemSources).filter(name => itemSources[name] < floorNumber)
    }

    function percentOf(part, whole) {
        return whole > 0 ? Math.round(1000 * part / whole) / 10 : 0
    }

    function mean(values) {
        if (values.length === 0)
            return 0
        return values.reduce((a, b) => a + b, 0) / values.length
    }

    function summary() {
        const n = games.length
        const lines = []
        const checks = []
        const lengths = games.map(g => g.time)
        const avgLength = mean(lengths)
        const firsts = games.filter(g => g.firstMission >= 0).map(g => g.firstMission)
        const avgFirst = mean(firsts)
        const deads = games.map(g => g.dead)
        const avgDead = mean(deads)
        const stuckTotal = games.reduce((a, g) => a + g.stuck, 0)
        const escapedTotal = games.reduce((a, g) => a + g.escaped, 0)
        const stairsGames = games.filter(g => g.climbs > 0).length
        const allGames = games.filter(g => g.missionsDone === g.missionCount && g.climbs > 0).length
        const allShare = percentOf(allGames, n)
        const allNeed = skillName === "good" ? 60 : 20
        const elementAvg = elementIds.map(id => ({
            id: id,
            avg: mean(games.map(g => g.hits[id] || 0))
        }))
        const missionRows = missionKeys.map(key => {
            const done = games.filter(g => g.missionTimes[key] !== undefined)
            const share = percentOf(done.length, n)
            return { key: key, share: share, avgTime: mean(done.map(g => g.missionTimes[key])) }
        })

        checks.push(["average game length 180-360 s", avgLength >= 180 && avgLength <= 360, avgLength.toFixed(0) + " s"])
        checks.push(["first mission average ≤ 60 s", avgFirst > 0 && avgFirst <= 60, avgFirst.toFixed(0) + " s (" + firsts.length + " games)"])
        checks.push(["every mission in ≥ 30% of games", missionRows.every(r => r.share >= 30),
                     missionRows.filter(r => r.share < 30).map(r => r.key + " " + r.share + "%").join(", ") || "all ≥ 30%"])
        checks.push(["all missions + stairs in ≥ " + allNeed + "% of games", allShare >= allNeed, allShare + "%"])
        checks.push(["average dead time ≤ 12 s", avgDead <= 12, avgDead.toFixed(1) + " s"])
        checks.push(["every element hit ≥ 1× per game on average", elementAvg.every(e => e.avg >= 1),
                     elementAvg.filter(e => e.avg < 1).map(e => e.id + " " + e.avg.toFixed(2)).join(", ") || "all ≥ 1"])
        checks.push(["0 stuck balls", stuckTotal === 0, stuckTotal + " stuck"])
        checks.push(["0 escapes", escapedTotal === 0, escapedTotal + " escaped"])
        const centralTotal = games.reduce((a, g) => a + g.central, 0)
        const launchTotal = games.reduce((a, g) => a + g.launches, 0)
        const clearTotal = games.reduce((a, g) => a + g.cleared, 0)
        checks.push(["every launch clears the lane", clearTotal === launchTotal, clearTotal + "/" + launchTotal])
        checks.push(["stairs reached in ≥ 1 game", stairsGames > 0, stairsGames + " of " + n + " games"])

        const pass = checks.every(c => c[1])
        lines.push("# PlayBot: floor " + floorNumber + ", skill `" + skillName + "`")
        lines.push("")
        lines.push(n + " games, seed " + seedBase + ", max " + maxGame + " s per game, " + ballsPerGame + " balls.")
        lines.push("")
        lines.push("| check | result | verdict |")
        lines.push("|---|---|---|")
        for (const c of checks)
            lines.push("| " + c[0] + " | " + c[2] + " | " + (c[1] ? "PASS" : "FAIL") + " |")
        lines.push("")
        lines.push("Central drains (info, not a check): " + centralTotal + " in " + n + " games.")
        lines.push("")
        const lampGames = games.filter(g => g.lampTime >= 0)
        const itemGames = games.filter(g => g.itemTime >= 0)
        const openGames = games.filter(g => g.openTime >= 0)
        const climbTimes = games.filter(g => g.climbs > 0).map(g => g.time).sort((a, b) => a - b)
        const median = climbTimes.length > 0 ? climbTimes[Math.floor(climbTimes.length / 2)] : -1
        lines.push("## Progress")
        lines.push("")
        lines.push("| lamp % | item % | stairs open % | stairs % | median s to stairs | stuck | escaped |")
        lines.push("|---|---|---|---|---|---|---|")
        lines.push("| " + percentOf(lampGames.length, n) + " | " + (Object.keys(itemSources).some(k => itemSources[k] === floorNumber) ? percentOf(itemGames.length, n) : "-")
                   + " | " + percentOf(openGames.length, n) + " | " + percentOf(stairsGames, n) + " | " + (median >= 0 ? median.toFixed(0) : "-")
                   + " | " + stuckTotal + " | " + escapedTotal + " |")
        lines.push("")
        lines.push("Averages: lamp at " + mean(lampGames.map(g => g.lampTime)).toFixed(0) + " s, item at " + mean(itemGames.map(g => g.itemTime)).toFixed(0)
                   + " s, stairs open at " + mean(openGames.map(g => g.openTime)).toFixed(0) + " s.")
        lines.push("")
        lines.push("## Missions")
        lines.push("")
        lines.push("| mission | games done % | average time |")
        lines.push("|---|---|---|")
        for (const r of missionRows)
            lines.push("| " + r.key + " | " + r.share + " | " + r.avgTime.toFixed(0) + " s |")
        lines.push("")
        lines.push("## Element hits (average per game)")
        lines.push("")
        lines.push(elementAvg.map(e => e.id + " " + e.avg.toFixed(2)).join(", "))
        lines.push("")
        lines.push("## Games with at least one hit (%)")
        lines.push("")
        lines.push(elementIds.map(id => id + " " + percentOf(games.filter(g => (g.hits[id] || 0) > 0).length, n)).join(", "))
        lines.push("")
        lines.push("## Games")
        lines.push("")
        lines.push("| game | length s | balls out | flips | lane resets | stuck | escaped | dead s | missions | first mission s | stairs | end |")
        lines.push("|---|---|---|---|---|---|---|---|---|---|---|---|")
        for (const g of games)
            lines.push("| " + g.index + " | " + g.time.toFixed(0) + " | " + g.drained + " | " + g.flips + " | " + g.laneResets + " | " + g.stuck + " | " + g.escaped
                       + " | " + g.dead.toFixed(1) + " | " + g.missionsDone + "/" + g.missionCount + " | "
                       + (g.firstMission >= 0 ? g.firstMission.toFixed(0) : "-") + " | "
                       + (g.climbs > 0 ? "yes" : "no") + " | " + g.end + " |")
        lines.push("")
        lines.push("Heatmap: " + outDir + "/heatmap-" + skillName + ".png (ball positions, 20 px cells).")
        lines.push("")
        lines.push("Verdict: " + (pass ? "PASS" : "FAIL"))
        return { text: lines.join("\n") + "\n", pass: pass }
    }

    function finish() {
        const result = summary()
        const path = outDir + "/" + skillName + ".md"
        console.log(result.text)
        Tools.writeFile(Qt.resolvedUrl("../../../" + path), result.text, function(saved) {
            console.log(saved ? "report written to " + path : "report not written, run with QML_XHR_ALLOW_FILE_WRITE=1")
            Qt.exit(result.pass ? 0 : 1)
        })
    }

    function runAll() {
        heat = []
        for (let i = 0; i < cols * rows; ++i)
            heat.push(0)
        gameList = []
        gameIndex = 0
        currentGame = null
        gameStepTimer.start()
    }

    function advanceGames() {
        if (!currentGame) {
            if (gameIndex >= gameCount) {
                games = gameList
                heatCanvas.requestPaint()
                grabTimer.start()
                return
            }
            currentGame = playGame(gameIndex)
        }
        const step = currentGame.next()
        if (step.done) {
            gameList.push(step.value)
            gameIndex += 1
            currentGame = null
        }
        gameStepTimer.start()
    }

    FloorHost {
        id: host
    }

    Connections {
        id: drainHandler
        ignoreUnknownSignals: true
        property var game: null

        function onDrained(ball) {
            if (drainHandler.game)
                drainHandler.game()
        }
    }

    Connections {
        id: climbHandler
        ignoreUnknownSignals: true
        property var game: null

        function onClimbed(ball) {
            if (climbHandler.game)
                climbHandler.game()
        }
    }

    Canvas {
        id: heatCanvas
        anchors.fill: parent
        z: 100

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            let peak = 1
            for (const v of root.heat)
                if (v > peak)
                    peak = v
            for (let r = 0; r < root.rows; ++r)
                for (let c = 0; c < root.cols; ++c) {
                    const v = root.heat[r * root.cols + c] || 0
                    if (v === 0)
                        continue
                    ctx.fillStyle = "rgba(255,120,40," + (0.1 + 0.9 * v / peak).toFixed(3) + ")"
                    ctx.fillRect(c * root.cell, r * root.cell, root.cell, root.cell)
                }
        }
    }

    Timer {
        id: gameStepTimer
        interval: 0
        running: false
        onTriggered: root.advanceGames()
    }

    Timer {
        id: grabTimer
        interval: 200
        running: false
        onTriggered: {
            const path = outDir + "/heatmap-" + skillName + ".png"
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
            const probe = host.load()
            if (!probe) {
                console.log("FAIL " + host.floorName + " did not load")
                Qt.exit(2)
                return
            }
            host.unload()
            console.log("PlayBot " + skillName + ", " + gameCount + " games, floor " + host.floorIndex)
            root.runAll()
        }
    }

    Component.onCompleted: startTimer.start()
}

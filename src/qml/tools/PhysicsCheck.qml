import QtQuick
import QtQuick.Window
import Box2D 1.0
import ".."
import "../kit"
import "../game"
import "floortools.js" as Tools

Window {
    id: root

    readonly property var args: Tools.parseArgs(harnessArgs)
    readonly property real stepSeconds: 1 / 60
    readonly property real fineStep: 1 / 240
    readonly property real mmPerPx: 1.125
    readonly property real earthG: 9.81
    readonly property real rollFrom: 360
    readonly property real rollTo: -405
    readonly property real dropHeight: 200
    readonly property real drainY: -485
    readonly property real flipSpeed: Number(args.flip || Physics.flipperUpSpeed)
    readonly property real flipTorque: Number(args.torque || Physics.flipperTorque)
    readonly property real flipDensity: Number(args.density || Physics.flipperDensity)
    readonly property real flipHold: Number(args.hold || Physics.flipperHoldTorque)
    readonly property real flipFold: Number(args.fold || Physics.flipperFoldTorque)
    readonly property real flipJointHertz: Number(args.jointhz || Physics.flipperJointHertz)
    readonly property var leftSpec: ({ side: 1, pivot: floorFrame.flippers[0].pivot, length: floorFrame.flippers[0].length, lower: floorFrame.flippers[0].lower, upper: floorFrame.flippers[0].upper, rest: -Physics.flipperDownSpeed, flip: flipSpeed })
    readonly property var rightSpec: ({ side: -1, pivot: floorFrame.flippers[1].pivot, length: floorFrame.flippers[1].length, lower: floorFrame.flippers[1].lower, upper: floorFrame.flippers[1].upper, rest: Physics.flipperDownSpeed, flip: -flipSpeed })
    readonly property real inlaneDrop: 25
    readonly property var inlaneLanes: [14, 18, 22]
    readonly property var cradleSpeeds: [200, 300, 450, 600]
    readonly property real cradleFraction: 0.5
    readonly property real cradleSeconds: 1
    readonly property real hopLimit: 2
    readonly property real restGap: 1
    readonly property real restSpeed: 15
    readonly property real aimFrom: 0.25
    readonly property real aimTo: 0.95
    readonly property real aimSlack: 1.5
    property var trackedFlipper: null
    property int flipperContacts: 0
    property int failures: 0
    property var rows: []

    width: 420
    height: 420
    visible: true
    color: Theme.night

    function expect(condition, label) {
        console.log((condition ? "ok   " : "FAIL ") + label)
        if (!condition)
            failures += 1
    }

    function row(quantity, real, measured, verdict) {
        rows = rows.concat(["| " + quantity + " | " + real + " | " + measured + " | " + verdict + " |"])
    }

    function fixed(value, digits) {
        return Number(value).toFixed(digits)
    }

    function metres(px) {
        return px * mmPerPx / 1000
    }

    function park(ball, pos, vel) {
        ball.position = pos
        ball.velocity = vel || Qt.vector2d(0, 0)
        ball.angularVelocity = 0
    }

    function rollTime() {
        park(freeBall, Qt.vector2d(0, rollFrom))
        let previous = rollFrom
        for (let i = 1; i < 600; ++i) {
            freeWorld.step()
            const y = freeBall.position.y
            if (y <= rollTo)
                return (i - 1 + (previous - rollTo) / (previous - y)) * stepSeconds
            previous = y
        }
        return -1
    }

    function bounce(world, ball, x, surfaceY) {
        const startY = surfaceY + ball.radius + dropHeight
        park(ball, Qt.vector2d(x, startY))
        let lowest = startY
        let vIn = 0
        let vOut = 0
        let highest = -Infinity
        let rising = false
        for (let i = 0; i < 400; ++i) {
            world.step()
            const y = ball.position.y
            const vy = ball.velocity.y
            if (!rising) {
                lowest = Math.min(lowest, y)
                if (vy < 0)
                    vIn = Math.max(vIn, -vy)
                else if (vIn > 0) {
                    rising = true
                    vOut = vy
                    highest = y
                }
            } else {
                highest = Math.max(highest, y)
                if (vy <= 0)
                    break
            }
        }
        return {
            e: vIn > 0 ? vOut / vIn : 0,
            ratio: (highest - lowest) / (startY - lowest)
        }
    }

    function settleFlippers() {
        leftFlipper.active = false
        rightFlipper.active = false
        park(flipperBall, Qt.vector2d(2000, 0))
        for (let i = 0; i < 240; ++i)
            flipperWorld.step()
    }

    function onFlipper(flipper, spec, fraction) {
        const s = fraction * flipper.tipDistance
        const a = flipper.angle
        const dir = Qt.vector2d(spec.side * Math.cos(a), spec.side * Math.sin(a))
        let n = Qt.vector2d(-dir.y, dir.x)
        if (n.y < 0)
            n = n.times(-1)
        const thickness = flipper.baseRadius + (flipper.tipRadius - flipper.baseRadius) * s / flipper.tipDistance
        return spec.pivot.plus(dir.times(s)).plus(n.times(thickness + flipperBall.radius + 1))
    }

    function strokeTime() {
        settleFlippers()
        const target = leftSpec.upper - 0.02
        let previous = leftFlipper.angle
        let tipSpeed = 0
        leftFlipper.active = true
        for (let i = 1; i < 480; ++i) {
            flipperWorld.step()
            const a = leftFlipper.angle
            tipSpeed = Math.max(tipSpeed, Math.abs(leftFlipper.angularVelocity) * leftFlipper.tipDistance)
            if (a >= target)
                return { t: (i - 1 + (target - previous) / (a - previous)) * fineStep, tip: tipSpeed }
            previous = a
        }
        return { t: -1, tip: tipSpeed }
    }

    function shotSpeed(fraction) {
        settleFlippers()
        park(flipperBall, onFlipper(leftFlipper, leftSpec, fraction))
        leftFlipper.active = true
        let best = 0
        for (let i = 0; i < 120; ++i) {
            flipperWorld.step()
            best = Math.max(best, flipperBall.velocity.length())
        }
        return best
    }

    function hitSpeed(fraction, fallSpeed) {
        settleFlippers()
        const rest = onFlipper(leftFlipper, leftSpec, fraction)
        const lead = fallSpeed * 0.012
        park(flipperBall, rest.plus(Qt.vector2d(0, lead)), Qt.vector2d(0, -fallSpeed))
        leftFlipper.active = true
        let best = 0
        for (let i = 0; i < 120; ++i) {
            flipperWorld.step()
            best = Math.max(best, flipperBall.velocity.length())
        }
        return best
    }

    function drainTime(start, vel) {
        settleFlippers()
        park(flipperBall, start, vel)
        for (let i = 1; i < 1200; ++i) {
            flipperWorld.step()
            if (flipperBall.position.y < drainY)
                return i * fineStep
        }
        return -1
    }

    function countContact(other) {
        if (trackedFlipper && other.body === trackedFlipper)
            flipperContacts += 1
    }

    function paddleFrame(flipper) {
        const a = flipper.angle
        const d = Qt.vector2d(flipper.side * Math.cos(a), flipper.side * Math.sin(a))
        let n = Qt.vector2d(-d.y, d.x)
        if (n.y < 0)
            n = n.times(-1)
        return { d: d, n: n }
    }

    function flipperGap(flipper, ball) {
        const f = paddleFrame(flipper)
        const big = flipper.baseRadius
        const small = flipper.tipRadius
        const length = flipper.tipDistance
        const sinB = (big - small) / length
        const cosB = Math.sqrt(1 - sinB * sinB)
        const normal = f.n.times(cosB).plus(f.d.times(sinB))
        const along = f.d.times(cosB).minus(f.n.times(sinB))
        const pivot = flipper.pivotPosition
        const tip = pivot.plus(f.d.times(length))
        const baseTouch = pivot.plus(normal.times(big))
        const tipTouch = tip.plus(normal.times(small))
        const p = ball.position
        let distance = p.minus(baseTouch).dotProduct(normal)
        if (p.minus(baseTouch).dotProduct(along) < 0)
            distance = p.minus(pivot).length() - big
        else if (p.minus(tipTouch).dotProduct(along) > 0)
            distance = p.minus(tip).length() - small
        return { gap: distance - ball.radius, s: p.minus(pivot).dotProduct(f.d) / length }
    }

    function restingOn(flipper, ball, fraction) {
        const f = paddleFrame(flipper)
        const s = fraction * flipper.tipDistance
        const thickness = flipper.baseRadius + (flipper.tipRadius - flipper.baseRadius) * fraction
        return flipper.pivotPosition.plus(f.d.times(s)).plus(f.n.times(thickness + ball.radius + 0.5))
    }

    function settleFrame(leftUp, rightUp) {
        floorFrame.leftActive = leftUp
        floorFrame.rightActive = rightUp
        park(frameBall, Qt.vector2d(2000, 0))
        for (let i = 0; i < 120; ++i)
            frameWorld.step()
    }

    function followFlipper(flipper) {
        trackedFlipper = flipper
        flipperContacts = 0
        let reached = false
        let hop = 0
        let speed = 0
        for (let i = 0; i < 2400; ++i) {
            frameWorld.step()
            const g = flipperGap(flipper, frameBall)
            if (!reached && g.s >= 0) {
                reached = true
                speed = frameBall.velocity.length()
            }
            if (reached && g.s <= 1)
                hop = Math.max(hop, g.gap)
            if (g.s > 1 || frameBall.position.y < drainY)
                break
        }
        trackedFlipper = null
        return { reached: reached, hop: hop, contacts: flipperContacts, speed: speed }
    }

    function inlaneRoll(index, lane) {
        settleFrame(false, false)
        const flipper = floorFrame.flipperBodies[index]
        const guide = floorFrame.inlaneGuide
        const top = guide[guide.length - 1]
        park(frameBall, Qt.vector2d(flipper.side * (top[0] + lane), top[1] - inlaneDrop))
        return followFlipper(flipper)
    }

    function flipperRoll(index) {
        settleFrame(false, false)
        const flipper = floorFrame.flipperBodies[index]
        park(frameBall, restingOn(flipper, frameBall, 0.08))
        return followFlipper(flipper)
    }

    function smooth(r) {
        return r.reached && r.hop <= hopLimit && r.contacts <= 1
    }

    function rollReport(r) {
        return "podskok " + fixed(r.hop, 1) + " px, styków " + r.contacts + (r.speed > 0 ? ", " + fixed(metres(r.speed), 2) + " m/s na złączu" : "")
    }

    function cradle(index, speed) {
        settleFrame(index === 0, index === 1)
        const flipper = floorFrame.flipperBodies[index]
        const lead = 3
        const start = restingOn(flipper, frameBall, cradleFraction).plus(Qt.vector2d(0, lead))
        const launch = Math.sqrt(Math.max(0, speed * speed - 2 * Physics.gravityPx * lead))
        park(frameBall, start, Qt.vector2d(0, -launch))
        trackedFlipper = flipper
        flipperContacts = 0
        const dt = frameWorld.timeStep
        const steps = Math.round(1.5 * cradleSeconds / dt)
        let touched = false
        let airborne = false
        let bounces = 0
        let highest = 0
        let lastMoving = 0
        for (let i = 1; i <= steps; ++i) {
            frameWorld.step()
            const g = flipperGap(flipper, frameBall)
            const moving = g.gap > restGap || frameBall.velocity.length() > restSpeed
            if (!touched && flipperContacts > 0)
                touched = true
            if (touched) {
                highest = Math.max(highest, g.gap)
                if (!airborne && g.gap > restGap) {
                    airborne = true
                    bounces += 1
                } else if (airborne && g.gap < 0.5) {
                    airborne = false
                }
            }
            if (moving || !touched)
                lastMoving = i * dt
        }
        const g = flipperGap(flipper, frameBall)
        trackedFlipper = null
        settleFrame(false, false)
        return { rest: lastMoving, bounces: bounces, highest: highest, contacts: flipperContacts, s: g.s }
    }

    function settled(c) {
        return c.rest <= cradleSeconds && c.bounces <= 2
    }

    function cradleReport(c) {
        return "spoczynek po " + fixed(c.rest, 2) + " s, odbić " + c.bounces + ", najwyżej " + fixed(c.highest, 1) + " px, styków " + c.contacts + ", s = " + fixed(c.s, 2)
    }

    function setFlipper(index, up) {
        if (index === 0)
            floorFrame.leftActive = up
        else
            floorFrame.rightActive = up
    }

    function aimShot(index, ticks) {
        settleFrame(index === 0, index === 1)
        const flipper = floorFrame.flipperBodies[index]
        park(frameBall, restingOn(flipper, frameBall, 0.35))
        for (let i = 0; i < 180; ++i)
            frameWorld.step()
        setFlipper(index, false)
        for (let i = 0; i < ticks; ++i)
            frameWorld.step()
        const g = flipperGap(flipper, frameBall)
        setFlipper(index, true)
        for (let i = 0; i < 30 && flipperGap(flipper, frameBall).gap < 40; ++i)
            frameWorld.step()
        const v = frameBall.velocity
        const shot = { s: g.s, gap: g.gap, angle: Math.atan2(v.y, flipper.side * v.x) * 180 / Math.PI, speed: v.length() }
        settleFrame(false, false)
        return shot
    }

    function aimSweep(index) {
        const shots = []
        for (let ticks = 0; ticks <= 60; ++ticks) {
            const shot = aimShot(index, ticks)
            if (shot.gap < 1 && shot.s >= aimFrom && shot.s <= aimTo)
                shots.push(shot)
        }
        shots.sort((a, b) => a.s - b.s)
        let monotonic = shots.length >= 6
        for (let i = 1; i < shots.length; ++i)
            monotonic = monotonic && shots[i].angle <= shots[i - 1].angle + aimSlack
        const capped = shots.some(shot => shot.speed >= Physics.maxSpeed * 0.97)
        return { shots: shots, monotonic: monotonic, capped: capped }
    }

    function slopeAcceleration(degrees, rolling) {
        return earthG * Math.sin(degrees * Math.PI / 180) * (rolling ? 5 / 7 : 1)
    }

    function fallTime(distance, accel) {
        return Math.sqrt(2 * distance / accel)
    }

    function tuneFrameFlippers() {
        for (const body of floorFrame.flipperBodies) {
            const flipper = body
            flipper.density = flipDensity
            flipper.powerTorque = flipTorque
            flipper.upSpeed = flipSpeed
            flipper.holdTorque = flipHold
            flipper.foldTorque = flipFold
            flipper.jointHertz = flipJointHertz
        }
    }

    function run() {
        tuneFrameFlippers()
        const distance = metres(rollFrom - rollTo)
        const roll7 = fallTime(distance, slopeAcceleration(7, true))
        const roll65 = fallTime(distance, slopeAcceleration(6.5, true))
        const slide7 = fallTime(distance, slopeAcceleration(7, false))
        const engineAccel = metres(-Physics.gravityY * Physics.pixelsPerMeter)
        const measuredRoll = rollTime()
        expect(Math.abs(measuredRoll - roll7) / roll7 < 0.03, "roll time " + fixed(measuredRoll, 3) + " s matches rolling at 7° " + fixed(roll7, 3) + " s")
        row("przyspieszenie wzdłuż stołu", "toczenie 5/7·g·sin θ [3], θ = 6,5–7° [2]: " + fixed(slopeAcceleration(6.5, true), 3) + "–" + fixed(slopeAcceleration(7, true), 3) + " m/s² (ślizg 7°: " + fixed(slopeAcceleration(7, false), 3) + ")",
            fixed(engineAccel, 3) + " m/s²", "toczenie 7°")
        row("czas staczania " + fixed(distance, 3) + " m (góra pola → flippery)", "toczenie 7°: " + fixed(roll7, 2) + " s, 6,5°: " + fixed(roll65, 2) + " s; ślizg 7°: " + fixed(slide7, 2) + " s",
            fixed(measuredRoll, 2) + " s", Math.abs(measuredRoll - roll7) / roll7 < 0.03 ? "zgodne (< 3%)" : "NIEZGODNE")

        const surfaces = [
            { name: "ściana (prowadnica stalowa)", real: "stal o stal e ≈ 0,40–0,44 [5]", world: wallWorld, ball: wallBall, x: 0, top: wallTop, e: Physics.wallRestitution },
            { name: "gumka (słupek)", real: "guma e ≈ 0,77–0,9, maleje z prędkością [6]", world: rubberWorld, ball: rubberBall, x: 0, top: rubberTop, e: Physics.rubberRestitution },
            { name: "guma flippera", real: "ta sama guma co gumki; flipper odskakuje", world: batWorld, ball: batBall, x: 20, top: batTop, e: Physics.flipperRestitution, moving: true }
        ]
        for (const s of surfaces) {
            const expected = s.e * Physics.steelRestitution
            const b = bounce(s.world, s.ball, s.x, s.top)
            if (s.moving)
                expect(b.e > 0.6 * expected && b.e <= expected + 0.02, s.name + " restitution " + fixed(b.e, 3) + " below set " + fixed(expected, 2) + " because the flipper recoils")
            else
                expect(Math.abs(b.e - expected) < 0.05, s.name + " restitution " + fixed(b.e, 3) + " vs set " + fixed(expected, 2))
            expect(Math.abs(b.ratio - b.e * b.e) < 0.04, s.name + " bounce height ratio " + fixed(b.ratio, 3) + " vs e² " + fixed(b.e * b.e, 3))
            row("odbicie: " + s.name, s.real, "e = " + fixed(b.e, 2) + (s.moving ? " (ustawione " + fixed(expected, 2) + ")" : "") + ", h₁/h₀ = " + fixed(b.ratio, 3) + " (e² = " + fixed(b.e * b.e, 3) + ")",
                Math.abs(b.ratio - b.e * b.e) < 0.04 ? "h₁/h₀ = e²" : "NIEZGODNE")
        }

        const stroke = strokeTime()
        expect(stroke.t > 0.015 && stroke.t < 0.09, "flipper stroke " + fixed(stroke.t * 1000, 0) + " ms")
        row("czas ruchu flippera bez kulki (dół → góra)", "ok. 20 ms, nagranie 240 kl./s [14]", fixed(stroke.t * 1000, 0) + " ms",
            stroke.t > 0.015 && stroke.t < 0.03 ? "zgodne" : "INNE")
        row("prędkość końca flippera", "–", fixed(stroke.tip, 0) + " px/s = " + fixed(metres(stroke.tip), 2) + " m/s", "–")

        for (const fraction of [0.5, 0.75, 0.9]) {
            const speed = shotSpeed(fraction)
            expect(speed > 1200, "shot speed at " + fraction + " of the flipper " + fixed(speed, 0) + " px/s")
            row("prędkość kulki po uderzeniu z " + Math.round(fraction * 100) + "% długości (kulka leży na flipperze)", "pomiar z wideo: zwykle < 1,8 m/s, w górę stołu do 2,2 m/s [7]",
                fixed(speed, 0) + " px/s = " + fixed(metres(speed), 2) + " m/s", metres(speed) < 2.5 ? "zgodne" : "ZA SZYBKO")
        }
        const incoming = hitSpeed(0.75, 1000)
        expect(incoming > 1200, "incoming ball hit at 0.75 of the flipper " + fixed(incoming, 0) + " px/s")
        row("prędkość po uderzeniu kulki nadlatującej 1,1 m/s (75% długości)", "pomiar z wideo: zwykle < 1,8 m/s, w górę stołu do 2,2 m/s [7]",
            fixed(incoming, 0) + " px/s = " + fixed(metres(incoming), 2) + " m/s", metres(incoming) < 2.5 ? "zgodne" : "ZA SZYBKO")

        settleFlippers()
        const leftStart = onFlipper(leftFlipper, leftSpec, 0.3)
        const rightStart = onFlipper(rightFlipper, rightSpec, 0.3)
        const drainLeft = drainTime(leftStart)
        const drainRight = drainTime(rightStart)
        const drainCentre = drainTime(Qt.vector2d(0, -420), Qt.vector2d(0, -250))
        expect(drainLeft > 0, "dead ball on the lowered left flipper drains: " + fixed(drainLeft, 2) + " s")
        expect(drainRight > 0, "dead ball on the lowered right flipper drains: " + fixed(drainRight, 2) + " s")
        expect(drainCentre > 0 && drainCentre < 1.2, "ball dropped between the flippers drains: " + fixed(drainCentre, 2) + " s")
        row("martwa kulka na opuszczonym flipperze", "stacza się po flipperze i spada środkiem",
            "lewy " + fixed(drainLeft, 2) + " s, prawy " + fixed(drainRight, 2) + " s, środek " + fixed(drainCentre, 2) + " s",
            drainLeft > 0 && drainRight > 0 && drainCentre > 0 ? "spada" : "UTYKA")
        settleFlippers()
        const gap = Math.abs(onFlipperTip(rightFlipper, rightSpec).x - onFlipperTip(leftFlipper, leftSpec).x) - 2 * leftFlipper.tipRadius
        expect(gap >= 30, "free gap between lowered tips " + fixed(gap, 1) + " px")
        row("wolna szczelina między opuszczonymi końcami", "ok. 1 średnica kulki", fixed(gap, 1) + " px (kulka 24 px)", gap >= 30 ? "kulka przechodzi" : "ZA WĄSKO")

        const sideNames = ["lewy", "prawy"]
        for (let index = 0; index < 2; ++index) {
            const parts = []
            let allSmooth = true
            for (const lane of inlaneLanes) {
                const r = inlaneRoll(index, lane)
                expect(smooth(r), sideNames[index] + " inlane " + lane + " px from the guide: hop " + fixed(r.hop, 1) + " px, contacts " + r.contacts + ", speed " + fixed(r.speed, 0) + " px/s")
                allSmooth = allSmooth && smooth(r)
                parts.push(lane + " px od prowadnicy: " + rollReport(r))
            }
            row("inlane → " + sideNames[index] + " opuszczony flipper", "kulka przechodzi z prowadnicy na flipper bez podskoku, jeden styk",
                parts.join("; "), allSmooth ? "gładko" : "PODSKAKUJE")
            const slide = flipperRoll(index)
            expect(smooth(slide), sideNames[index] + " flipper base to tip: hop " + fixed(slide.hop, 1) + " px, contacts " + slide.contacts)
            row("kulka od nasady do końca " + (index === 0 ? "lewego" : "prawego") + " opuszczonego flippera", "toczy się po gumie bez odrywania",
                rollReport(slide), smooth(slide) ? "gładko" : "PODSKAKUJE")
        }

        for (let index = 0; index < 2; ++index) {
            const parts = []
            let allSettled = true
            for (const speed of cradleSpeeds) {
                const c = cradle(index, speed)
                console.log((settled(c) ? "info " : "slow ") + sideNames[index] + " cradle at " + speed + " px/s: rest after " + fixed(c.rest, 2) + " s, bounces " + c.bounces + ", highest " + fixed(c.highest, 1) + " px, contacts " + c.contacts + ", s " + fixed(c.s, 2))
                allSettled = allSettled && settled(c)
                parts.push(fixed(metres(speed), 2) + " m/s: " + cradleReport(c))
            }
            row("kulka spada na podniesiony " + sideNames[index] + " flipper (" + Math.round(cradleFraction * 100) + "% długości)", "zatrzymuje się w zgięciu w ok. " + cradleSeconds + " s, najwyżej 1–2 małe odbicia",
                parts.join("; "), allSettled ? "łapie" : "ODBIJA")
        }

        for (let index = 0; index < 2; ++index) {
            const sweep = aimSweep(index)
            const shots = sweep.shots
            const speeds = shots.map(shot => shot.speed)
            const parts = shots.length === 0 ? [] : [shots[0], shots[Math.floor(shots.length / 2)], shots[shots.length - 1]].map(shot => "s " + fixed(shot.s, 2) + ": " + fixed(shot.angle, 0) + "°")
            const summary = shots.length + " strzałów; " + parts.join(", ") + (shots.length > 0 ? "; " + fixed(Math.min.apply(null, speeds), 0) + "–" + fixed(Math.max.apply(null, speeds), 0) + " px/s" : "")
            expect(sweep.monotonic, sideNames[index] + " aim angle falls steadily from base to tip: " + summary)
            expect(!sweep.capped, sideNames[index] + " no shot from the paddle reaches the world speed cap " + Physics.maxSpeed)
            row("kąt strzału wzdłuż " + (index === 0 ? "lewego" : "prawego") + " flippera (cradle, puszczenie, strzał po 0–1 s)", "im bliżej końca, tym bardziej w poprzek stołu; kąt maleje płynnie",
                summary, sweep.monotonic && !sweep.capped ? "płynnie" : (sweep.capped ? "LIMIT PRĘDKOŚCI" : "SKACZE"))
        }

        const rampParts = []
        let rampFits = true
        for (const r of [plainRamp, mirroredRamp]) {
            const b = rampBoundary(r)
            const off = Math.abs(b.entry - r.threshold) / r.threshold
            const name = r.mirror < 0 ? "mirrored" : "plain"
            expect(off < 0.05, name + " ramp made/rejected boundary at entry " + fixed(b.entry, 1) + " px/s vs threshold " + fixed(r.threshold, 1) + " (launch " + fixed(b.launch, 1) + ")")
            expect(b.clean, name + " ramp returns the ball to the playfield layer")
            rampFits = rampFits && off < 0.05 && b.clean
            rampParts.push((r.mirror < 0 ? "lustrzana: " : "zwykła: ") + fixed(b.entry, 0) + " px/s = " + fixed(metres(b.entry), 2) + " m/s (" + (b.entry >= r.threshold ? "+" : "") + fixed(100 * (b.entry - r.threshold) / r.threshold, 1) + "%)")
        }
        row("rampa: najmniejsza prędkość wjazdu (próg " + fixed(plainRamp.threshold, 0) + " px/s = " + fixed(metres(plainRamp.threshold), 2) + " m/s)", "za wolna kulka nie przejeżdża szczytu i zjeżdża z powrotem przez wlot",
            rampParts.join("; "), rampFits ? "zgodne z progiem" : "ROZJAZD")

        report()
    }

    function rampTrial(ramp, speed) {
        const g = ramp.geo
        park(rampBall, Qt.vector2d(g.entry.x - g.heading.x * 40, g.entry.y - g.heading.y * 40), Qt.vector2d(g.heading.x * speed, g.heading.y * speed))
        const made = ramp.madeCount
        const rejected = ramp.rejectedCount
        for (let i = 0; i < 900; ++i) {
            rampWorld.step()
            if (ramp.madeCount !== made)
                return true
            if (ramp.rejectedCount !== rejected)
                return false
        }
        return false
    }

    function rampBoundary(ramp) {
        let low = 100
        let high = 2000
        let made = 0
        let rejected = 0
        let clean = true
        for (let k = 0; k < 16; ++k) {
            const mid = (low + high) / 2
            if (rampTrial(ramp, mid)) {
                high = mid
                made = ramp.entrySpeed
            } else {
                low = mid
                rejected = ramp.entrySpeed
            }
            const fixture = rampBall.fixtures[0]
            clean = clean && fixture.categories === 1 && fixture.collidesWith === -1 && ramp.riders.length === 0
        }
        return { entry: (made + rejected) / 2, launch: (low + high) / 2, clean: clean }
    }

    function onFlipperTip(flipper, spec) {
        const a = flipper.angle
        return spec.pivot.plus(Qt.vector2d(spec.side * Math.cos(a), spec.side * Math.sin(a)).times(flipper.tipDistance))
    }

    function report() {
        const header = ["| Wielkość | Prawdziwy stół | Zmierzone w silniku | Wynik |", "|---|---|---|---|"]
        const text = header.concat(rows).join("\n") + "\n"
        for (const line of header.concat(rows))
            console.log(line)
        console.log(failures === 0 ? "ALL OK" : failures + " FAILURES")
        if (args.out)
            Tools.writeFile(Qt.resolvedUrl("../../../" + args.out), text, function(saved) {
                if (!saved)
                    console.log("FAIL could not write " + args.out)
                Qt.exit(root.failures === 0 ? 0 : 1)
            })
        else
            Qt.exit(failures === 0 ? 0 : 1)
    }

    readonly property real wallTop: 4
    readonly property real rubberTop: 5
    readonly property real batTop: 11.9

    World {
        id: freeWorld
        running: false
        pixelsPerMeter: Physics.pixelsPerMeter
        maximumLinearSpeed: Physics.maxSpeed
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing

        Ball { id: freeBall }
    }

    World {
        id: wallWorld
        running: false
        pixelsPerMeter: Physics.pixelsPerMeter
        maximumLinearSpeed: Physics.maxSpeed
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing

        Wall { positionA: Qt.vector2d(-100, 0); positionB: Qt.vector2d(100, 0) }
        Ball { id: wallBall }
    }

    World {
        id: rubberWorld
        running: false
        pixelsPerMeter: Physics.pixelsPerMeter
        maximumLinearSpeed: Physics.maxSpeed
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing

        RubberPost { position: Qt.vector2d(0, 0) }
        Ball { id: rubberBall }
    }

    World {
        id: batWorld
        running: false
        pixelsPerMeter: Physics.pixelsPerMeter
        maximumLinearSpeed: Physics.maxSpeed
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing

        Flipper {
            side: 1
            pivotPosition: Qt.vector2d(-42, 0)
            flipperLength: 84
            lowerAngle: 0
            upperAngle: 0
            motorSpeed: 0
            density: 9
        }
        Ball { id: batBall }
    }

    World {
        id: flipperWorld
        running: false
        pixelsPerMeter: Physics.pixelsPerMeter
        maximumLinearSpeed: Physics.maxSpeed
        timeStep: root.fineStep
        stepsPerTick: Physics.stepsPerTick / 4
        gravity: Physics.gravity
        materialMixing: World.ProductMixing

        Flipper {
            id: leftFlipper
            side: root.leftSpec.side
            pivotPosition: root.leftSpec.pivot
            flipperLength: root.leftSpec.length
            lowerAngle: root.leftSpec.lower
            upperAngle: root.leftSpec.upper
            powerTorque: root.flipTorque
            upSpeed: root.flipSpeed
            holdTorque: root.flipHold
            foldTorque: root.flipFold
            jointHertz: root.flipJointHertz
            density: root.flipDensity
        }
        Flipper {
            id: rightFlipper
            side: root.rightSpec.side
            pivotPosition: root.rightSpec.pivot
            flipperLength: root.rightSpec.length
            lowerAngle: root.rightSpec.lower
            upperAngle: root.rightSpec.upper
            powerTorque: root.flipTorque
            upSpeed: root.flipSpeed
            holdTorque: root.flipHold
            foldTorque: root.flipFold
            jointHertz: root.flipJointHertz
            density: root.flipDensity
        }
        Ball { id: flipperBall }
    }

    World {
        id: frameWorld
        running: false
        pixelsPerMeter: Physics.pixelsPerMeter
        maximumLinearSpeed: Physics.maxSpeed
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing

        FloorFrame {
            id: floorFrame
            floorIndex: 1
        }
        Ball {
            id: frameBall
            onBeginContact: (own, other) => root.countContact(other)
        }
    }

    World {
        id: rampWorld
        running: false
        pixelsPerMeter: Physics.pixelsPerMeter
        maximumLinearSpeed: Physics.maxSpeed
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing

        Ramp {
            id: plainRamp
            minSpeed: 800
            path: [[60, -300], [60, -150], [30, -60], [-40, -30]]
        }
        Ramp {
            id: mirroredRamp
            mirror: -1
            minSpeed: 800
            path: [[60, 100], [60, 250], [30, 340], [-40, 370]]
        }
        Ball { id: rampBall }
    }

    Timer {
        interval: 100
        running: true
        onTriggered: root.run()
    }
}

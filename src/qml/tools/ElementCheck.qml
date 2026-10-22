import QtQuick
import QtQuick.Window
import Box2D 1.0
import ".."
import "../kit"
import "../game"

Window {
    id: root

    width: 420
    height: 840
    visible: true
    color: Theme.night

    property int failures: 0
    property int step: 0
    property int bumperHits: 0
    property real bumperExitSpeed: 0
    property int holeCaptures: 0
    property int holeEjects: 0
    property int lockedTouches: 0
    property int spins: 0
    property int pointsTotal: 0
    property var reported: []

    function expect(condition, label) {
        console.log((condition ? "ok   " : "FAIL ") + label)
        if (!condition)
            failures += 1
    }

    QtObject {
        id: fake

        property var elements: ({})

        function reportHit(questId) {
            root.reported = root.reported.concat([questId])
        }

        function register(questId, element) {
            elements[questId] = element
        }

        function points(score, pos) {
            root.pointsTotal += score
        }
    }

    World {
        id: elementWorld

        x: 210
        y: 800
        pixelsPerMeter: 100
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing
        running: true
        transform: Scale { yScale: -1 }

        Wall { positionA: Qt.vector2d(-200, 0); positionB: Qt.vector2d(200, 0) }
        Wall { positionA: Qt.vector2d(-200, 0); positionB: Qt.vector2d(-200, 700) }
        Wall { positionA: Qt.vector2d(200, 0); positionB: Qt.vector2d(200, 700) }

        Bumper {
            id: bumper
            floor: fake
            questId: "t.bumper"
            symbol: "bell"
            position: Qt.vector2d(-100, 300)
            onHit: {
                root.bumperHits += 1
                root.bumperExitSpeed = Math.max(root.bumperExitSpeed, ball.velocity.length())
            }
        }

        KickoutHole {
            id: hole
            floor: fake
            questId: "t.hole"
            symbol: "lamp"
            position: Qt.vector2d(100, 300)
            holdMs: 200
            ejectVelocity: Qt.vector2d(0, 300)
            onCaptured: root.holeCaptures += 1
            onEjected: root.holeEjects += 1
            onLockedTouched: root.lockedTouches += 1
        }

        Spinner {
            id: spinner
            floor: fake
            questId: "t.spinner"
            pivotPosition: Qt.vector2d(0, 500)
            onSpun: root.spins += 1
        }

        Ball {
            id: ball
            position: Qt.vector2d(-100, 480)
        }
    }

    World {
        id: rampWorld

        x: 210
        y: 800
        pixelsPerMeter: 100
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing
        running: false
        transform: Scale { yScale: -1 }

        Ramp {
            id: ramp
            floor: fake
            questId: "t.ramp"
            minSpeed: 500
            path: [[0, 100], [0, 250], [-40, 330], [-120, 350]]
        }

        Ball {
            id: rampBall
            position: Qt.vector2d(150, 40)
        }
    }

    World {
        id: propWorld

        x: 210
        y: 800
        pixelsPerMeter: 100
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing
        running: false
        transform: Scale { yScale: -1 }

        TableProp {
            id: prop
            floor: fake
            questId: "t.prop"
            position: Qt.vector2d(0, 200)
            artWidth: 44
            artHeight: 54
            art: ["barrel", "barrel_cracked", "barrel_broken"]
            stageAt: [1, 3]
            parts: [{ points: [[-20, 25], [20, 25], [20, -25], [-20, -25]] }]
            kickSpeed: 600
            needed: 3
        }

        Ball {
            id: propBall
            position: Qt.vector2d(150, 40)
        }
    }

    QtObject {
        id: kitLog

        property int blocked: 0
        property int struck: 0
        property int toggles: 0
        property bool lastToggle: false
        property int entered: 0
        property int ejected: 0
        property int stored: 0
        property int released: 0
        property int plugHits: 0
        property int slideBlocked: 0
        property int slideDone: 0
        property int lifted: 0
        property int hoistDone: 0
        property var first: null
        property var second: null
        property var third: null
    }

    World {
        id: kitWorld

        x: 210
        y: 800
        pixelsPerMeter: 100
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing
        running: false
        transform: Scale { yScale: -1 }

        Wall { positionA: Qt.vector2d(-200, 0); positionB: Qt.vector2d(200, 0) }

        BallManager {
            id: kitBalls
        }

        TableProp {
            id: angled
            floor: fake
            questId: "t.angled"
            position: Qt.vector2d(-120, 150)
            angle: 0.5
            artWidth: 60
            artHeight: 20
            art: ["f1_crate"]
            parts: [{ points: [[-28, 8], [28, 8], [28, -8], [-28, -8]] }]
            needed: 2
            active: false
            showLamps: false
            onBlocked: kitLog.blocked += 1
            onStruck: kitLog.struck += 1
        }

        TableProp {
            id: lever
            floor: fake
            questId: "t.lever"
            mode: "toggle"
            position: Qt.vector2d(120, 150)
            artWidth: 64
            artHeight: 80
            art: ["f1_lamp_dark", "f1_lamp_lit"]
            parts: []
            onToggled: on => {
                kitLog.toggles += 1
                kitLog.lastToggle = on
            }
        }

        PropInlet {
            id: inlet
            floor: fake
            balls: kitBalls
            questId: "t.inlet"
            position: Qt.vector2d(0, 300)
            artWidth: 64
            artHeight: 80
            art: ["f1_lamp_dark", "f1_lamp_lit"]
            stageAt: [1]
            parts: [
                { points: [[-14, 40], [14, 40], [26, 22], [26, 10], [-26, 10], [-26, 22]] },
                { points: [[-26, 10], [-18, 10], [-18, -40], [-30, -40], [-30, -20]] },
                { points: [[18, 10], [26, 10], [30, -20], [30, -40], [18, -40]] }
            ]
            closedParts: [{ points: [[-18, -26], [18, -26], [18, -40], [-18, -40]] }]
            mouth: Qt.vector2d(0, -12)
            needed: 2
            holdMs: 600
            capacity: 2
            servePoint: Qt.vector2d(150, 60)
            ejectVelocity: Qt.vector2d(0, -300)
            showLamps: false
            onEntered: kitLog.entered += 1
            onEjected: kitLog.ejected += 1
            onStored: kitLog.stored += 1
            onReleased: kitLog.released += 1
            onBlocked: kitLog.plugHits += 1
        }

        PropSlide {
            id: slide
            floor: fake
            questId: "t.slide"
            from: Qt.vector2d(-150, 500)
            to: Qt.vector2d(-50, 500)
            steps: 4
            stepMs: 200
            artWidth: 48
            artHeight: 48
            art: ["f1_crate"]
            parts: [{ points: [[-20, 20], [20, 20], [20, -20], [-20, -20]] }]
            onBlocked: kitLog.slideBlocked += 1
            onCompleted: kitLog.slideDone += 1
        }

        PropHoist {
            id: hoist
            floor: fake
            questId: "t.hoist"
            anchor: Qt.vector2d(120, 650)
            pick: Qt.vector2d(120, 450)
            path: [Qt.vector2d(60, 600)]
            travelMs: 400
            art: ["f1_crate"]
            onLifted: kitLog.lifted += 1
            onCompleted: kitLog.hoistDone += 1
        }
    }

    function near(a, b, tolerance) {
        return a.minus(b).length() <= tolerance
    }

    function propTrial(steps) {
        propBall.position = Qt.vector2d(0, 330)
        propBall.velocity = Qt.vector2d(0, 0)
        const before = prop.hits
        let lowest = propBall.position.y
        let rebound = 0
        for (let i = 0; i < steps; ++i) {
            propWorld.step()
            lowest = Math.min(lowest, propBall.position.y)
            if (prop.hits !== before)
                rebound = Math.max(rebound, propBall.velocity.y)
        }
        return { hits: prop.hits - before, lowest: lowest, rebound: rebound }
    }

    function rampTrial(speed) {
        const g = ramp.geo
        rampBall.position = Qt.vector2d(g.entry.x - g.heading.x * 40, g.entry.y - g.heading.y * 40)
        rampBall.velocity = Qt.vector2d(g.heading.x * speed, g.heading.y * speed)
        const made = ramp.madeCount
        const rejected = ramp.rejectedCount
        for (let i = 0; i < 600; ++i) {
            rampWorld.step()
            if (ramp.madeCount !== made)
                return "made"
            if (ramp.rejectedCount !== rejected)
                return "rejected"
        }
        return "stuck"
    }

    readonly property var steps: [
        { wait: 300, run: function() {
            expect(fake.elements["t.bumper"] === bumper && fake.elements["t.hole"] === hole
                   && fake.elements["t.spinner"] === spinner, "elements register with the floor")
            bumper.simulateHit()
            hole.simulateHit()
            spinner.simulateHit()
            expect(root.reported.join(",") === "t.bumper,t.hole,t.spinner", "simulateHit reports quest ids: " + root.reported.join(","))
            expect(root.pointsTotal === 650, "simulateHit gives points: " + root.pointsTotal)
            root.bumperHits = 0
            root.bumperExitSpeed = 0
            root.holeCaptures = 0
            root.spins = 0
        } },
        { wait: 1200, run: function() {
            expect(root.bumperHits >= 1, "falling ball hits the bumper")
            expect(root.bumperExitSpeed >= Physics.bumperKickSpeed - 1, "hard bumper kicks the ball out: " + root.bumperExitSpeed.toFixed(0))
            bumper.soft = true
            expect(bumper.kickSpeed === Physics.softBumperKickSpeed, "soft bumper kick")
            ball.position = Qt.vector2d(100, 480)
            ball.velocity = Qt.vector2d(0, 0)
            hole.holdWhile = true
        } },
        { wait: 700, run: function() {
            expect(root.holeCaptures >= 1 && hole.holding, "hole captured the ball")
        } },
        { wait: 600, run: function() {
            expect(hole.holding && root.holeEjects === 0, "holdWhile keeps the ball past holdMs")
            hole.holdWhile = false
        } },
        { wait: 100, run: function() {
            expect(!hole.holding && root.holeEjects === 1, "ball ejected when holdWhile ends")
            hole.locked = true
        } },
        { wait: 1200, run: function() {
            const before = root.holeCaptures
            ball.position = Qt.vector2d(100, 400)
            ball.velocity = Qt.vector2d(0, 0)
            root.holeCaptures = 0
            root.lockedTouches = 0
            expect(before >= 1, "capture count kept")
        } },
        { wait: 800, run: function() {
            expect(root.lockedTouches >= 1 && root.holeCaptures === 0 && !hole.holding, "locked hole only reports a touch")
            hole.locked = false
            hole.active = false
            ball.position = Qt.vector2d(100, 400)
            ball.velocity = Qt.vector2d(0, 0)
        } },
        { wait: 800, run: function() {
            expect(root.holeCaptures === 0 && !hole.holding, "inactive hole does not capture")
        } },
        { wait: 100, run: function() {
            root.reported = []
            root.pointsTotal = 0
            expect(fake.elements["t.ramp"] === ramp, "ramp registers with the floor")
            ramp.simulateHit()
            expect(root.reported.join(",") === "t.ramp" && root.pointsTotal === ramp.score, "ramp simulateHit reports and scores: " + root.reported.join(",") + " " + root.pointsTotal)
            root.reported = []
            const fast = rampTrial(900)
            const fixture = rampBall.fixtures[0]
            expect(fast === "made" && root.reported.join(",") === "t.ramp", "fast ball makes the ramp: " + fast + ", entry " + ramp.entrySpeed.toFixed(0))
            expect(fixture.categories === 1 && fixture.collidesWith === -1 && ramp.riders.length === 0, "made ball leaves the ramp layer")
            root.reported = []
            const slow = rampTrial(420)
            expect(slow === "rejected" && root.reported.length === 0, "slow ball rolls back out unreported: " + slow + ", entry " + ramp.entrySpeed.toFixed(0))
            expect(fixture.categories === 1 && fixture.collidesWith === -1 && ramp.riders.length === 0, "rejected ball leaves the ramp layer")
        } },
        { wait: 100, run: function() {
            root.reported = []
            expect(fake.elements["t.prop"] === prop, "prop registers with the floor")
            expect(prop.stage === 0 && prop.solid && prop.lampPoints.length === 3, "prop starts whole with one lamp per hit")
            const hit = propTrial(300)
            expect(hit.hits >= 1 && root.reported.indexOf("t.prop") >= 0, "falling ball hits the prop: " + hit.hits)
            expect(hit.lowest > 225, "ball stops on the collider: " + hit.lowest.toFixed(1))
            expect(hit.rebound >= 590, "prop kicks the ball out: " + hit.rebound.toFixed(0))
            expect(prop.stage === 1 && !prop.complete, "first hit swaps the art")
            while (!prop.complete)
                prop.simulateHit()
            expect(prop.stage === 2 && !prop.solid, "last hit breaks the prop")
            const through = propTrial(400)
            expect(through.hits === 0 && through.lowest < 150, "ball falls through the broken prop: " + through.lowest.toFixed(1))
        } },
        { wait: 100, run: function() {
            elementWorld.running = false
            kitWorld.running = true
            root.reported = []
            expect(Math.abs(angled.artItem.rotation - 0.5 * 180 / Math.PI) < 0.01, "angled prop rotates its art: " + angled.artItem.rotation.toFixed(2))
            const clearance = 30 * Math.sin(0.5) + 10 * Math.cos(0.5) + 4
            expect(Math.abs(angled.symbolClearance - clearance) < 0.01, "angled prop symbol clearance: " + angled.symbolClearance.toFixed(2))
            angled.simulateHit()
            expect(kitLog.blocked === 1 && angled.progress === 0 && root.reported.length === 0, "inactive prop only reports blocked")
            angled.active = true
            angled.external = 1
            angled.simulateHit()
            expect(angled.progress === 1 && angled.hits === 0 && kitLog.struck === 1 && root.reported.join(",") === "t.angled", "external prop reports without counting")
            angled.present = false
            expect(!angled.solid, "absent prop is not solid")
            root.reported = []
            lever.simulateHit()
            expect(lever.on && lever.stage === 1 && kitLog.toggles === 1 && kitLog.lastToggle && root.reported.join(",") === "t.lever", "toggle prop switches on")
            lever.simulateHit()
            expect(!lever.on && lever.stage === 0 && kitLog.toggles === 2 && !lever.complete, "toggle prop switches off")
            root.reported = []
            kitLog.first = kitBalls.spawn(inlet.mouthPosition, Qt.vector2d(0, 0))
        } },
        { wait: 400, run: function() {
            const ball = kitLog.first
            expect(inlet.holding && ball.held && kitLog.entered === 1, "inlet pulls the ball in")
            expect(inlet.progress === 1 && inlet.stage === 1 && root.reported.join(",") === "t.inlet", "inlet counts and reports: " + root.reported.join(","))
            expect(ball.opacity < 0.05, "captured ball fades out: " + ball.opacity.toFixed(2))
        } },
        { wait: 700, run: function() {
            const ball = kitLog.first
            expect(!inlet.holding && !ball.held && kitLog.ejected === 1, "inlet ejects after holdMs")
        } },
        { wait: 600, run: function() {
            const ball = kitLog.first
            expect(ball.opacity > 0.99 && ball.fixtures[0].collidesWith === -1, "ejected ball is solid and visible again")
            kitBalls.remove(ball)
            inlet.active = false
            kitLog.second = kitBalls.spawn(Qt.vector2d(0, 230), Qt.vector2d(0, 500))
        } },
        { wait: 400, run: function() {
            expect(inlet.plugged && kitLog.plugHits >= 1 && kitLog.entered === 1 && !inlet.holding, "closed inlet blocks the ball: " + kitLog.plugHits)
            kitBalls.remove(kitLog.second)
            inlet.active = true
            inlet.keep = true
            kitLog.first = kitBalls.spawn(inlet.mouthPosition, Qt.vector2d(0, 0))
        } },
        { wait: 400, run: function() {
            expect(kitLog.stored === 1 && inlet.storedCount === 1 && !inlet.holding, "inlet stores the first ball")
            expect(kitBalls.count === 1 && kitBalls.balls[0] !== kitLog.first, "stored ball is replaced by a served one: " + kitBalls.count)
            expect(inlet.complete, "second entry completes the inlet")
            kitLog.second = kitBalls.spawn(inlet.mouthPosition, Qt.vector2d(0, 0))
        } },
        { wait: 800, run: function() {
            expect(kitLog.stored === 2 && inlet.storedCount === 0 && kitLog.released === 1, "full inlet releases: " + kitLog.stored + " " + kitLog.released)
            expect(kitBalls.count === 3 && !inlet.holding && !inlet.releasing, "stored ball comes back with the last one: " + kitBalls.count)
            inlet.keep = false
            root.reported = []
            expect(near(slide.position, slide.from, 1) && slide.progress === 0, "slide starts at its first step")
            slide.simulateHit()
            expect(slide.progress === 1 && root.reported.join(",") === "t.slide", "slide hit counts and reports")
        } },
        { wait: 400, run: function() {
            expect(near(slide.position, Qt.vector2d(-125, 500), 2), "slide moves one step: " + slide.position.x.toFixed(1))
            for (let i = 0; i < 3; ++i)
                slide.simulateHit()
            expect(slide.complete && kitLog.slideDone === 1, "slide completes at the last step")
        } },
        { wait: 500, run: function() {
            expect(near(slide.position, slide.to, 2), "slide reaches its end: " + slide.position.x.toFixed(1))
            slide.active = false
            slide.simulateHit()
            expect(kitLog.slideBlocked === 1, "inactive slide reports blocked")
            root.reported = []
            kitLog.third = kitBalls.spawn(hoist.pick, Qt.vector2d(0, 0))
        } },
        { wait: 300, run: function() {
            expect(hoist.loaded && kitLog.third.held && kitLog.lifted === 0, "hoist picks the ball up")
        } },
        { wait: 600, run: function() {
            const ball = kitLog.third
            expect(!hoist.loaded && !ball.held && kitLog.lifted === 1 && kitLog.hoistDone === 1, "hoist drops the ball at the end")
            expect(root.reported.join(",") === "t.hoist" && ball.position.y < 600 && ball.position.x < 70, "hoist reports and drops at the path end: " + ball.position.x.toFixed(0) + "," + ball.position.y.toFixed(0))
        } },
        { wait: 600, run: function() {
            expect(hoist.travelled < 0.5 && !hoist.busy, "hoist returns to the pick point: " + hoist.travelled.toFixed(1))
            expect(kitLog.third.fixtures[0].collidesWith === -1, "dropped ball collides again")
            kitWorld.running = false
        } }
    ]

    Timer {
        id: runner
        running: true
        repeat: false
        interval: root.steps[0].wait
        onTriggered: {
            root.steps[root.step].run()
            root.step += 1
            if (root.step < root.steps.length) {
                interval = root.steps[root.step].wait
                restart()
            } else {
                console.log(root.failures === 0 ? "ALL OK" : root.failures + " FAILURES")
                Qt.exit(root.failures === 0 ? 0 : 1)
            }
        }
    }
}

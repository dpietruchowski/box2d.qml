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
        x: 210
        y: 800
        pixelsPerMeter: 100
        stepsPerTick: 4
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
        stepsPerTick: 4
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
        stepsPerTick: 4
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

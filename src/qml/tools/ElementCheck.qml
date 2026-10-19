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

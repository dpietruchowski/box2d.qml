import QtQuick
import Box2D 1.0
import Pinball 1.0

// Playable portrait pinball for phones (and desktop).
//
// Touch: left half = left flipper, right half = right flipper. While the
// ball sits in the plunger lane, hold anywhere to pull the plunger and
// release to launch; the longer the hold, the stronger the shot.
// Keys: A/Left, D/Right flippers, Space plunger.
//
// The table is one tall board of three sections stacked on top of each
// other. A shot up the open top corner of a section carries the ball into
// the section above; a ball lost between the flippers of an upper section
// just falls into the section below. Only a drain in the bottom section
// costs a ball. The view jumps to whichever section the ball is in.
//
// Scoring: every hit is multiplied by the current multiplier (x1..x5).
// Light all three top rollovers of the bottom section to raise the
// multiplier; reaching a higher section pays a bonus once per ball.
// Three balls per game.
Rectangle {
    id: root
    color: "#07070F"
    focus: true

    readonly property real tableWidth: 440
    readonly property real tableHeight: 880
    readonly property real hudHeight: 64
    readonly property int sectionCount: 3

    readonly property var plunger: bottomSection.plunger

    // Section the ball is in (0 = bottom) and the highest one this ball reached.
    readonly property int ballSection: Math.max(0, Math.min(sectionCount - 1,
        Math.floor((ball.position.y + tableHeight / 2) / tableHeight)))
    property int reachedSection: 0
    // Ball height within its own section, same range as a single table.
    readonly property real ballLocalY: ball.position.y - ballSection * tableHeight

    // Section on screen. It moves up only once the ball is out of the entry
    // lane of the section above (a weak shot falls straight back), and
    // down as soon as the ball drops below the section.
    property int viewSection: 0
    readonly property real laneExitY: -110
    property real cameraY: viewSection * tableHeight
    Behavior on cameraY { NumberAnimation { duration: 350; easing.type: Easing.InOutQuad } }

    function updateView() {
        if (ballSection < viewSection)
            viewSection = ballSection
        else if (ballSection > viewSection && ballLocalY > laneExitY)
            viewSection = ballSection
    }

    Connections {
        target: ball
        function onPositionChanged() { root.updateView() }
    }

    onViewSectionChanged: {
        if (phase !== "playing" || viewSection <= reachedSection)
            return
        reachedSection = viewSection
        addPoints(2500 * viewSection, Qt.vector2d(0, ball.position.y))
        GameHaptics.levelUp()
        GameSound.levelUp()
        showMessage("LEVEL " + (viewSection + 1))
    }

    property string phase: "ready"      // ready | playing | over
    property int score: 0
    property int ballNumber: 1
    readonly property int ballsPerGame: 3
    property int multiplier: 1
    readonly property int maxMultiplier: 5

    property bool keyLeft: false
    property bool keyRight: false

    readonly property bool ballInLane: ball.position.x > 182 && ball.position.y < 280
    readonly property bool leftActive: phase === "playing" && (keyLeft || (touch.leftPressed && !ballInLane))
    readonly property bool rightActive: phase === "playing" && (keyRight || (touch.rightPressed && !ballInLane))

    function addPoints(points, worldPos) {
        const gained = points * multiplier
        score += gained
        popupComponent.createObject(popupLayer, {
            text: "+" + gained,
            x: worldPos.x + tableWidth / 2 - 16,
            y: tableHeight / 2 - (worldPos.y - cameraY) - 20
        })
    }

    function sectionScored(points, worldPos) {
        GameHaptics.scored(points)
        GameSound.scored(points)
        addPoints(points, worldPos)
    }

    function flipperMoved(active) {
        if (active) {
            GameHaptics.flipper()
            GameSound.flipperUp()
        } else {
            GameSound.flipperDown()
        }
    }

    onLeftActiveChanged: flipperMoved(leftActive)
    onRightActiveChanged: flipperMoved(rightActive)

    Connections {
        target: root.plunger
        function onLaunched() {
            GameHaptics.launched()
            GameSound.launched()
        }
    }

    function showMessage(text) {
        message.text = text
        messageAnim.restart()
    }

    function placeBall() {
        ball.position = Qt.vector2d(200, -358)
        ball.velocity = Qt.vector2d(0, 0)
        ball.angularVelocity = 0
        reachedSection = 0
    }

    function resetTable() {
        bottomSection.reset()
        middleSection.reset()
        topSection.reset()
    }

    function startGame() {
        score = 0
        ballNumber = 1
        multiplier = 1
        resetTable()
        placeBall()
        phase = "playing"
        showMessage("BALL 1")
    }

    function loseBall() {
        if (ballNumber < ballsPerGame) {
            ballNumber++
            multiplier = 1
            placeBall()
            GameHaptics.ballLost()
            GameSound.ballLost()
            showMessage("BALL " + ballNumber)
            return
        }
        phase = "over"
        if (score > GameSettings.highScore) {
            GameSettings.highScore = score
            newRecord = true
        } else {
            newRecord = false
        }
        GameHaptics.gameOver(newRecord)
        GameSound.gameOver(newRecord)
        placeBall()
    }

    property bool newRecord: false

    function raiseMultiplier() {
        if (multiplier < maxMultiplier) {
            multiplier++
            GameHaptics.multiplierRaised()
            GameSound.multiplierRaised()
            showMessage("MULTIPLIER x" + multiplier)
        } else {
            showMessage("MAX MULTIPLIER")
        }
    }

    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_A || event.key === Qt.Key_Left)
            keyLeft = true
        if (event.key === Qt.Key_D || event.key === Qt.Key_Right)
            keyRight = true
        if (event.isAutoRepeat)
            return
        if (event.key === Qt.Key_Space) {
            if (phase !== "playing")
                startGame()
            else
                plunger.pull()
        }
    }
    Keys.onReleased: function(event) {
        if (event.key === Qt.Key_A || event.key === Qt.Key_Left)
            keyLeft = false
        if (event.key === Qt.Key_D || event.key === Qt.Key_Right)
            keyRight = false
        if (event.isAutoRepeat)
            return
        if (event.key === Qt.Key_Space)
            plunger.release()
    }

    // ---- HUD ----
    Item {
        id: hud
        width: parent.width
        height: root.hudHeight

        Column {
            anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
            Text { text: "BALL"; color: "#8888AA"; font.pixelSize: 11; font.bold: true }
            Text {
                text: root.ballNumber + "/" + root.ballsPerGame
                color: "#FFFFFF"; font.pixelSize: 20; font.bold: true
            }
        }

        Column {
            anchors.centerIn: parent
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.score.toLocaleString(Qt.locale("en_US"), "f", 0)
                color: "#FFE082"; font.pixelSize: 30; font.bold: true
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10
                Text {
                    text: "LEVEL " + (root.viewSection + 1) + "/" + root.sectionCount
                    color: "#80DEEA"
                    font.pixelSize: 13; font.bold: true
                }
                Text {
                    text: "x" + root.multiplier
                    color: root.multiplier > 1 ? "#FF7043" : "#666688"
                    font.pixelSize: 13; font.bold: true
                }
            }
        }

        Column {
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            Text {
                anchors.right: parent.right
                text: "HIGH"; color: "#8888AA"; font.pixelSize: 11; font.bold: true
            }
            Text {
                anchors.right: parent.right
                text: GameSettings.highScore.toLocaleString(Qt.locale("en_US"), "f", 0)
                color: "#FFFFFF"; font.pixelSize: 20; font.bold: true
            }
        }
    }

    // ---- Table, scaled to fit below the HUD ----
    Item {
        id: table
        width: root.tableWidth
        height: root.tableHeight
        anchors.horizontalCenter: parent.horizontalCenter
        y: hud.height
        transformOrigin: Item.Top
        scale: Math.min(root.width / root.tableWidth,
                        (root.height - hud.height) / root.tableHeight)

        clip: true

        World {
            id: physics
            x: root.tableWidth / 2
            y: root.tableHeight / 2 + root.cameraY
            pixelsPerMeter: 100
            stepsPerTick: 4     // fast flippers would tunnel through the ball at 60 Hz
            gravity: Qt.vector2d(0, -12)
            running: Qt.application.state !== Qt.ApplicationSuspended
                     && Qt.application.state !== Qt.ApplicationHidden
            transform: Scale { yScale: -1 }

            SectionClassic {
                id: bottomSection
                oy: 0
                leftActive: root.leftActive
                rightActive: root.rightActive
                onPoints: (s, pos) => root.sectionScored(s, pos)
                onMessage: (text) => root.showMessage(text)
                onRolloversLit: root.raiseMultiplier()
            }
            SectionIce {
                id: middleSection
                oy: root.tableHeight
                leftActive: root.leftActive
                rightActive: root.rightActive
                onPoints: (s, pos) => root.sectionScored(s, pos)
                onMessage: (text) => root.showMessage(text)
            }
            SectionFire {
                id: topSection
                oy: 2 * root.tableHeight
                leftActive: root.leftActive
                rightActive: root.rightActive
                onPoints: (s, pos) => root.sectionScored(s, pos)
                onMessage: (text) => root.showMessage(text)
            }

            Ball {
                id: ball
                objectName: "ball"
                position: Qt.vector2d(200, -358)
            }
        }

        Item {
            id: popupLayer
            anchors.fill: parent
        }

        Text {
            id: message
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -60
            color: "#FFFFFF"
            font.pixelSize: 34
            font.bold: true
            style: Text.Outline
            styleColor: "#E64A19"
            opacity: 0

            SequentialAnimation {
                id: messageAnim
                NumberAnimation { target: message; property: "opacity"; to: 1; duration: 120 }
                PauseAnimation { duration: 1100 }
                NumberAnimation { target: message; property: "opacity"; to: 0; duration: 400 }
            }
        }

        Text {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 50 }
            visible: root.phase === "playing" && root.ballInLane
            text: plunger.armed ? "RELEASE TO LAUNCH" : "HOLD TO PULL"
            color: "#FFB300"
            font.pixelSize: 15
            font.bold: true
            opacity: 0.85
        }
    }

    Component {
        id: popupComponent
        ScorePopup {}
    }

    // Drain watcher: only the bottom section can lose the ball; the upper
    // ones drop it through their floor into the section below.
    Timer {
        interval: 50
        repeat: true
        running: root.phase === "playing"
        onTriggered: {
            const p = ball.position
            if (p.y < -420 && p.x < 175)
                root.loseBall()
            else if (Math.abs(p.x) > 240 || p.y > root.sectionCount * root.tableHeight)
                root.loseBall()     // escaped the table through a wall
        }
    }

    // Nudges a ball that came to rest somewhere on the playfield.
    Timer {
        property int stillMs: 0
        interval: 250
        repeat: true
        running: root.phase === "playing"
        onTriggered: {
            const v = ball.velocity
            const onPiston = root.ballInLane && ball.position.y < plunger.position.y + 30
            if (onPiston || v.x * v.x + v.y * v.y > 25) {
                stillMs = 0
                return
            }
            stillMs += interval
            if (stillMs >= 2500) {
                stillMs = 0
                ball.velocity = root.ballInLane
                    ? Qt.vector2d(0, -200)
                    : Qt.vector2d((Math.random() - 0.5) * 300, 250)
            }
        }
    }

    // ---- Input ----
    MultiPointTouchArea {
        id: touch
        anchors.fill: parent
        maximumTouchPoints: 4
        touchPoints: [
            TouchPoint { id: tp0 },
            TouchPoint { id: tp1 },
            TouchPoint { id: tp2 },
            TouchPoint { id: tp3 }
        ]

        readonly property var points: [tp0, tp1, tp2, tp3]
        readonly property bool leftPressed: (tp0.pressed && tp0.x < width / 2) || (tp1.pressed && tp1.x < width / 2)
                                     || (tp2.pressed && tp2.x < width / 2) || (tp3.pressed && tp3.x < width / 2)
        readonly property bool rightPressed: (tp0.pressed && tp0.x >= width / 2) || (tp1.pressed && tp1.x >= width / 2)
                                      || (tp2.pressed && tp2.x >= width / 2) || (tp3.pressed && tp3.x >= width / 2)

        // Points still held, not counting the ones in the event being handled:
        // those can still report pressed while their own release is delivered.
        function anyPressed(ending) {
            return points.some(p => p.pressed && ending.indexOf(p) < 0)
        }

        function endTouch(ending) {
            if (!anyPressed(ending))
                plunger.release()
        }

        onPressed: {
            if (root.phase !== "playing") {
                if (!startDelay.running)
                    root.startGame()
                return
            }
            if (root.ballInLane)
                plunger.pull()
        }
        onReleased: function(touchPoints) { endTouch(touchPoints) }
        onCanceled: function(touchPoints) { endTouch(touchPoints) }
    }

    // Keeps a flipper tap that ended the game from starting the next one at once.
    Timer {
        id: startDelay
        interval: 800
    }
    onPhaseChanged: if (phase === "over") startDelay.restart()

    // ---- Overlays ----
    Rectangle {
        anchors.fill: parent
        visible: root.phase !== "playing"
        color: "#B0000000"

        Column {
            anchors.centerIn: parent
            spacing: 14

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.phase === "over" ? "GAME OVER" : "PINBALL"
                color: "#FFE082"
                font.pixelSize: 44
                font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.phase === "over"
                text: (root.newRecord ? "NEW RECORD!  " : "SCORE  ")
                      + root.score.toLocaleString(Qt.locale("en_US"), "f", 0)
                color: root.newRecord ? "#FF7043" : "#FFFFFF"
                font.pixelSize: 22
                font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Tap to play"
                color: "#FFFFFF"
                font.pixelSize: 18
                opacity: startDelay.running ? 0.3 : 1
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                text: "Left / right half of the screen: flippers\nBall in the lane: hold and release to launch"
                color: "#8888AA"
                font.pixelSize: 13
            }
        }
    }

    FrameAnimation {
        id: frameCounter
        running: true
    }

    Text {
        anchors { left: parent.left; bottom: parent.bottom; margins: 4 }
        color: "#555566"
        font.pixelSize: 10
        text: "FPS " + (frameCounter.smoothFrameTime > 0
                        ? Math.round(1 / frameCounter.smoothFrameTime) : 0)
    }
}

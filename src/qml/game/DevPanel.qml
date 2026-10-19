import QtQuick
import Pinball 1.0
import "."

Item {
    id: root

    property var flow: null
    property var stage: null
    property bool shown: false

    readonly property var digitKeys: [Qt.Key_1, Qt.Key_2, Qt.Key_3, Qt.Key_4, Qt.Key_5, Qt.Key_6, Qt.Key_7, Qt.Key_8, Qt.Key_9, Qt.Key_0]

    function jump(index) {
        flow.devJump(index)
    }

    function addBalls(count) {
        if (!flow || !flow.mainBall)
            return
        for (let i = 0; i < count; ++i)
            stage.balls.spawn(stage.worldPoint((i - count / 2) * 40, 100),Qt.vector2d((Math.random() - 0.5) * 200, 100))
    }

    function resetNight() {
        Quest.resetNight()
        stage.reload()
        flow.devJump(1)
    }

    function grant(kind) {
        Quest.devGrant(kind)
    }

    function collectBumpers(item, out) {
        const kids = item.children || []
        for (let i = 0; i < kids.length; ++i) {
            const child = kids[i]
            if (child.kickSpeed !== undefined && typeof child.simulateHit === "function")
                out.push(child)
            collectBumpers(child, out)
        }
        return out
    }

    function hitBumpers() {
        if (!stage || !stage.floorItem)
            return
        for (const bumper of collectBumpers(stage.floorItem, []))
            bumper.simulateHit()
    }

    function hitRandomBumper() {
        const bumpers = stress.bumpers.filter(bumper => bumper && typeof bumper.simulateHit === "function")
        if (bumpers.length > 0)
            bumpers[Math.floor(Math.random() * bumpers.length)].simulateHit()
    }

    function toggleStress() {
        stress.ticks = 0
        stress.bumpers = stage && stage.floorItem ? collectBumpers(stage.floorItem, []) : []
        stress.running = !stress.running
        console.info("PERF stress " + (stress.running ? "start" : "stop") + " floor " + (flow ? flow.floor : 0))
    }

    function button(action) {
        switch (action) {
        case "rec": TapSensor.recording = !TapSensor.recording; break
        case "less": GameSettings.tapSensitivity = Math.max(1.5, GameSettings.tapSensitivity - 0.5); break
        case "more": GameSettings.tapSensitivity = Math.min(6, GameSettings.tapSensitivity + 0.5); break
        case "toggle": GameSettings.tapEnabled = !GameSettings.tapEnabled; break
        case "reset": resetNight(); break
        case "nudge": stage.balls.nudge(0, 1); break
        }
    }

    function handleKey(event) {
        if (!devBuild || event.isAutoRepeat)
            return
        event.accepted = perform(event.key)
    }

    function runCommand(command) {
        if (command === "start")
            flow.start()
        else
            perform(command.toUpperCase().charCodeAt(0))
    }

    function perform(key) {
        const digit = digitKeys.indexOf(key)
        if (digit >= 0) {
            jump(digit + 1)
            return true
        }
        const floor = flow.floor
        switch (key) {
        case Qt.Key_I: grant("items"); break
        case Qt.Key_L: grant("lit." + floor); break
        case Qt.Key_S: grant("stairs." + floor); break
        case Qt.Key_G: grant("done." + floor); break
        case Qt.Key_F: grant("finale"); break
        case Qt.Key_B: addBalls(1); break
        case Qt.Key_M: addBalls(2); break
        case Qt.Key_K: flow.kettleCharge = true; break
        case Qt.Key_R: resetNight(); break
        case Qt.Key_P: shown = !shown; break
        case Qt.Key_T: TapSensor.recording = !TapSensor.recording; break
        case Qt.Key_N: stage.balls.nudge(0, 1); break
        case Qt.Key_J: flow.jackpot(); break
        case Qt.Key_H: hitBumpers(); break
        case Qt.Key_X: toggleStress(); break
        case Qt.Key_U: flow.climb(flow.mainBall, floor); break
        case Qt.Key_D: if (flow.mainBall) flow.dropThroughHatch(flow.mainBall); break
        default: return false
        }
        return true
    }

    Keys.onPressed: function(event) { handleKey(event) }

    Connections {
        target: DevCommands
        enabled: devBuild

        function onReceived(command) {
            root.runCommand(command)
        }
    }

    Timer {
        id: stress
        property int ticks: 0
        property var bumpers: []
        interval: 250
        repeat: true
        onTriggered: {
            ticks += 1
            root.hitRandomBumper()
            if (ticks % 8 === 0)
                root.flow.jackpot()
            if (ticks >= 80)
                root.toggleStress()
        }
    }

    FrameAnimation {
        id: frames
        running: root.shown
    }

    Rectangle {
        visible: root.shown
        x: 4
        y: 4
        width: Math.max(info.width, buttons.width) + 8
        height: info.height + buttons.height + 12
        color: Theme.night
        opacity: 0.85

        Text {
            id: info
            x: 4
            y: 4
            color: Theme.text
            font.pixelSize: 10
            text: "fps " + (frames.smoothFrameTime > 0 ? Math.round(1 / frames.smoothFrameTime) : 0)
                  + "  floor " + (root.flow ? root.flow.floor : 0)
                  + "  " + (root.flow ? root.flow.phase : "")
                  + "  balls " + (root.stage ? root.stage.balls.count : 0)
                  + "\ntap " + (TapSensor.available ? "sensor " + TapSensor.sampleRate + " Hz" : "no sensor")
                  + "  sens " + TapSensor.sensitivity.toFixed(1)
                  + (TapSensor.enabled ? "" : "  OFF")
                  + (TapSensor.recording ? "  REC" : "")
                  + "\n1-0 floor  I items  L light  S stairs  G done  F finale\nB ball  M multiball  K kettle  R reset  P panel  T record taps  N nudge\nJ jackpot  H hit bumpers  X stress 20 s"
        }

        Flow {
            id: buttons
            x: 4
            y: info.y + info.height + 4
            width: Math.min(root.width - 16, 5 * 68)
            spacing: 4

            Repeater {
                model: [
                    { label: TapSensor.recording ? "STOP" : "REC", action: "rec" },
                    { label: "SENS -", action: "less" },
                    { label: "SENS +", action: "more" },
                    { label: TapSensor.enabled ? "TAP ON" : "TAP OFF", action: "toggle" },
                    { label: "NIGHT", action: "reset" },
                    { label: "NUDGE", action: "nudge" }
                ]

                Rectangle {
                    required property var modelData
                    width: 64
                    height: 44
                    color: Theme.ochre
                    radius: 4

                    Text {
                        anchors.centerIn: parent
                        text: parent.modelData.label
                        color: Theme.night
                        font.pixelSize: 12
                        font.bold: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.button(parent.modelData.action)
                    }
                }
            }
        }
    }
}

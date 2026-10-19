import QtQuick
import Box2D 1.0
import Pinball 1.0
import "."

Item {
    id: root

    property var flow: null
    property real sideWidth: 60
    property real now: SimClock.now
    property bool blinkOn: true

    readonly property int revision: Quest.revision
    readonly property real saveFraction: flow && flow.ballSaveUntil > now
        ? Math.min(1, (flow.ballSaveUntil - now) / flow.saveSpan) : 0
    readonly property string phase: flow ? flow.phase : ""
    readonly property int floor: flow ? flow.floor : 1
    readonly property int ballsLeft: flow ? flow.ballsLeft : 0
    readonly property int ballsPerShift: flow ? flow.ballsPerShift : 0
    property int wave: 0

    readonly property var ballOn: [".###.", "#####", "#####", "#####", ".###."]
    readonly property var ballOff: [".+++.", "+...+", "+...+", "+...+", ".+++."]

    onPhaseChanged: {
        if (phase === "finale") {
            wave = 0
            waveTimer.restart()
        } else if (phase === "attract") {
            wave = 0
        }
    }

    function header(number) {
        return "dmd 1\nsize 28x32\ntext \"" + number + "\" font=5x7 color=# x=center y=3\n"
    }

    function sprite(x, y, lines) {
        return "frame x=" + x + " y=" + y + "\n" + lines.join("\n") + "\nend\n"
    }

    function floorScene() {
        if (revision < 0)
            return ""
        const rows = []
        for (let r = 0; r < 8; ++r)
            rows.push([])
        for (let i = 0; i < 10; ++i) {
            const lit = Quest.lightOn(i + 1) || i < wave
            const done = Quest.floorDone(i + 1)
            const here = floor === i + 1
            const fill = here && !blinkOn ? "." : lit ? "#" : done ? "+" : null
            const top = (i < 5 ? 0 : 5)
            for (let dy = 0; dy < 3; ++dy) {
                let cell = ""
                for (let dx = 0; dx < 3; ++dx) {
                    const edge = dx !== 1 || dy !== 1
                    cell += fill !== null ? fill : (edge ? "+" : ".")
                }
                rows[top + dy].push(cell)
            }
        }
        const lines = rows.map(parts => parts.length ? parts.join("..") : ".".repeat(23))
        return header(floor) + sprite(3, 16, lines)
    }

    function ballScene() {
        const count = Math.max(1, ballsPerShift)
        const lines = []
        for (let dy = 0; dy < 5; ++dy) {
            const parts = []
            for (let i = 0; i < count; ++i)
                parts.push(i < ballsLeft ? ballOn[dy] : ballOff[dy])
            lines.push(parts.join(".."))
        }
        const width = lines[0].length
        let scene = header(ballsLeft) + sprite(Math.max(0, Math.floor((28 - width) / 2)), 16, lines)
        const bar = Math.round(saveFraction * 24)
        if (bar > 0)
            scene += sprite(2, 26, ["#".repeat(bar)])
        return scene
    }

    DmdSide {
        width: root.sideWidth
        height: root.height
        scene: root.floorScene()
    }

    DmdSide {
        x: root.width - width
        width: root.sideWidth
        height: root.height
        scene: root.ballScene()
    }

    SimTimer {
        interval: 450
        repeat: true
        running: root.phase === "play" || root.phase === "launch"
        onTriggered: root.blinkOn = !root.blinkOn
        onRunningChanged: root.blinkOn = true
    }

    SimTimer {
        id: waveTimer
        interval: 110
        repeat: true
        onTriggered: {
            root.wave += 1
            if (root.wave >= 10)
                stop()
        }
    }

    SimTimer {
        interval: 100
        repeat: true
        running: root.flow !== null && root.flow.ballSaveUntil > 0
        onTriggered: root.now = SimClock.now
    }
}

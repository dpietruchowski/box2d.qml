import QtQuick
import Box2D 1.0
import Pinball 1.0

Item {
    id: ladder

    property int step: 0
    property int windowMs: 2500

    signal completed()

    function hit(kind) {
        ladder.step += 1
        windowTimer.restart()
        const current = ladder.step
        if (current === 8) {
            ladder.step = 0
            windowTimer.stop()
            ladder.completed()
            GameSound.play("chime_chord")
        } else {
            GameSound.play("chime_" + current)
        }
        return kind === "bumper"
    }

    function reset() {
        ladder.step = 0
        windowTimer.stop()
    }

    SimTimer {
        id: windowTimer
        interval: ladder.windowMs
        onTriggered: ladder.step = 0
    }
}

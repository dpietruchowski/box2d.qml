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
            stage.balls.spawn(Qt.vector2d((i - count / 2) * 40, 100), Qt.vector2d((Math.random() - 0.5) * 200, 100))
    }

    function resetNight() {
        Quest.resetNight()
        stage.reload()
        flow.devJump(1)
    }

    function grant(kind) {
        Quest.devGrant(kind)
    }

    function handleKey(event) {
        if (!devBuild || event.isAutoRepeat)
            return
        const digit = digitKeys.indexOf(event.key)
        if (digit >= 0) {
            jump(digit + 1)
            event.accepted = true
            return
        }
        const floor = flow.floor
        event.accepted = true
        switch (event.key) {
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
        default: event.accepted = false
        }
    }

    Keys.onPressed: function(event) { handleKey(event) }

    FrameAnimation {
        id: frames
        running: root.shown
    }

    Rectangle {
        visible: root.shown
        x: 4
        y: 4
        width: info.width + 8
        height: info.height + 8
        color: Theme.night
        opacity: 0.8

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
                  + "\n1-0 floor  I items  L light  S stairs  G done  F finale\nB ball  M multiball  K kettle  R reset  P panel"
        }
    }
}

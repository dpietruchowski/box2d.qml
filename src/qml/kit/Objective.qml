import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"

Item {
    id: root

    property string step
    property vector2d at: Qt.vector2d(0, 0)
    property color color: Theme.amber
    property int arrowSide: 0
    property vector2d aim: at
    property real along: 0.8
    property bool shown: true
    property string lockText: info.hint || ""
    property int lockRepeatMs: 20000
    property real lockSaidAt: 0
    readonly property var info: {
        Quest.revision
        return Quest.step(step)
    }
    readonly property bool done: info.done === true
    readonly property bool ready: info.ready === true
    readonly property bool wanted: ready && !done

    function sayLock() {
        if (ready || lockText === "")
            return false
        const now = SimClock.now
        if (lockSaidAt > 0 && now - lockSaidAt < lockRepeatMs)
            return true
        lockSaidAt = now
        Narrator.say(lockText)
        return true
    }

    z: Theme.zArt

    ShotArrow {
        visible: root.arrowSide !== 0 && root.shown && !root.done
        flipperSide: root.arrowSide
        to: root.aim
        along: root.along
        tint: root.color
        wanted: root.wanted && visible
    }
}

import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"

Item {
    id: root

    property string step
    property string symbol
    property real size: 40
    property vector2d at: Qt.vector2d(0, 0)
    property color color: Theme.amber
    property int arrowSide: 0
    property vector2d aim: at
    property var owners: []
    property real along: 0.8
    property int discSide: 1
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
    readonly property string insertState: done ? "lit" : (ready ? "ready" : "off")
    readonly property alias insert: icon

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

    z: icon.disc ? Theme.zElements + 1 : Theme.zArt

    Insert {
        id: icon
        visible: root.shown
        symbol: root.symbol
        size: root.size
        owners: root.owners
        discSide: root.discSide
        cx: root.at.x
        cy: root.at.y
        insertState: root.insertState
        paintColor: root.color
        lightColor: root.color
    }

    ShotArrow {
        visible: root.arrowSide !== 0 && root.shown && !root.done
        flipperSide: root.arrowSide
        to: root.aim
        along: root.along
        tint: root.color
        wanted: root.wanted && visible
    }
}

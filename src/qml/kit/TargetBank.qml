import QtQuick
import Pinball 1.0
import "../game"
import ".."
import "kit.js" as Kit

Item {
    id: root

    property vector2d position: Qt.vector2d(0, 0)
    property real angle: 0
    property real spacing: 40
    property string letters
    property var symbols: []
    property string persistPrefix
    property string questPrefix
    property bool active: true
    property real targetWidth: 30
    property real targetHeight: 10
    property real symbolSize: 30
    property real symbolOffset: 26
    property color lightColor: Theme.amber
    property color paintColor: Theme.imprint
    property string soundName: "wood_knock"
    property int score: 50
    property var floor: null
    readonly property var keys: symbols.length > 0 ? symbols : letters.split("")
    readonly property int count: keys.length
    property int downCount: 0
    readonly property bool allDown: count > 0 && downCount === count

    signal targetDown(int index)
    signal completed()

    function symbolOf(key) {
        return symbols.length > 0 ? key : "letter_" + key
    }

    function flagOf(index) {
        return persistPrefix ? persistPrefix + "." + keys[index] : ""
    }

    function questOf(index) {
        return questPrefix ? questPrefix + "." + keys[index] : ""
    }

    function slot(index) {
        return repeater.itemAt(index)
    }

    function isDown(index) {
        const s = slot(index)
        return !!s && s.target.down
    }

    function knock(index) {
        const s = slot(index)
        if (s && !s.target.down)
            s.target.knock()
    }

    function reset() {
        for (let i = 0; i < count; ++i) {
            const s = slot(i)
            if (s)
                s.target.reset()
            if (flagOf(i))
                Quest.clear(flagOf(i))
        }
        recount()
    }

    function recount() {
        let n = 0
        for (let i = 0; i < count; ++i)
            if (isDown(i))
                n += 1
        downCount = n
    }

    function handleKnock(index) {
        if (flagOf(index))
            Quest.set(flagOf(index))
        recount()
        GameSound.play(soundName)
        GameHaptics.play("hit")
        const f = Kit.floorOf(root)
        if (f)
            f.points(score, root.position)
        targetDown(index)
        if (allDown)
            completed()
    }

    Repeater {
        id: repeater
        model: root.count

        Item {
            id: cell

            required property int index
            readonly property string questId: root.questOf(index)
            readonly property vector2d at: root.position.plus(Kit.rotate((index - (root.count - 1) / 2) * root.spacing, 0, root.angle))
            property alias target: drop

            function simulateHit() { root.knock(index) }

            Component.onCompleted: {
                if (root.flagOf(index))
                    drop.down = Quest.has(root.flagOf(index))
                root.recount()
                Kit.enroll(cell)
            }

            Item {
                x: cell.at.x
                y: cell.at.y
                rotation: root.angle * 180 / Math.PI

                Insert {
                    symbol: root.symbolOf(root.keys[cell.index])
                    size: root.symbolSize
                    cx: 0
                    cy: root.symbolOffset
                    lightColor: root.lightColor
                    paintColor: root.paintColor
                    insertState: drop.down ? "lit" : (root.active ? "ready" : "off")
                }
            }

            DropTarget {
                id: drop

                function knock() {
                    down = true
                    knockedDown(score)
                }

                position: cell.at
                angle: root.angle
                targetWidth: root.targetWidth
                targetHeight: root.targetHeight
                score: root.score
                minHitSpeed: root.active ? 100 : 1e9
                onKnockedDown: {
                    Kit.report(cell)
                    root.handleKnock(cell.index)
                }
            }
        }
    }
}

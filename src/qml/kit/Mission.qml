import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: root

    property var elements: []
    property var memberIds: []
    property string mode: "all"
    property int hitsNeeded: 1
    property string questKey
    property string symbol
    property real insertSize: 44
    property color lightColor: Theme.amber
    property color paintColor: Theme.imprint
    property bool showOff: false
    property int score: 0
    property var floor: null

    readonly property int total: mode === "count" ? hitsNeeded : memberIds.length
    readonly property bool done: total > 0 && progress >= total
    property int hits: 0
    property int progress: 0
    property var seen: ({})
    property bool flashing: false
    property bool pulsing: false
    property int sceneCount: 0

    signal completed()

    function recordHit(id) {
        if (done || memberIds.indexOf(id) < 0)
            return
        hits += 1
        const before = progress
        if (mode !== "count" && !seen[id]) {
            const next = Object.assign({}, seen)
            next[id] = true
            seen = next
            progress = Object.keys(seen).length
        } else if (mode === "count") {
            progress = Math.min(hits, hitsNeeded)
        }
        if (done) {
            finish()
            return
        }
        if (showOff && progress > before) {
            pulsing = true
            pulse.restart()
            GameSound.play("tick")
        }
    }

    function restore(ids) {
        let n = 0
        const next = {}
        for (const id of ids) {
            if (memberIds.indexOf(id) < 0)
                continue
            n += 1
            next[id] = true
        }
        hits = n
        seen = mode === "count" ? ({}) : next
        progress = mode === "count" ? Math.min(n, hitsNeeded) : Object.keys(next).length
    }

    function finish() {
        if (questKey)
            Quest.set(questKey)
        if (score > 0 && floor)
            floor.points(score, Qt.vector2d(symbolInsert.anchor.x, symbolInsert.anchor.y))
        if (showOff) {
            GameSound.play("chime_chord")
            GameHaptics.play("item_get")
            sceneCount = elements.length
            sceneEnd.interval = elements.length * 80 + 250
            sceneEnd.restart()
        } else {
            GameSound.play("bong")
            GameHaptics.play("hit")
            flashing = true
            flash.restart()
        }
        completed()
    }

    function reset() {
        flash.stop()
        pulse.stop()
        sceneEnd.stop()
        flashing = false
        pulsing = false
        sceneCount = 0
        hits = 0
        progress = 0
        seen = ({})
        if (questKey)
            Quest.clear(questKey)
    }

    Component.onCompleted: {
        if (!root.floor)
            root.floor = Kit.floorOf(root)
        if (root.questKey && Quest.has(root.questKey))
            root.progress = root.total
    }

    Connections {
        target: root.floor
        function onQuestHit(questId) {
            root.recordHit(questId)
        }
    }

    SimTimer {
        id: flash
        interval: 600
        onTriggered: root.flashing = false
    }

    SimTimer {
        id: pulse
        interval: 260
        onTriggered: root.pulsing = false
    }

    SimTimer {
        id: sceneEnd
        onTriggered: {
            root.sceneCount = 0
            root.flashing = true
            flash.restart()
        }
    }

    Repeater {
        model: root.sceneCount

        LightPool {
            required property int index
            readonly property point start: Kit.anchorOf([root.elements[index]], root)
            readonly property point goal: symbolInsert.anchor
            property real t: 0

            radius: 12
            color: root.lightColor
            strength: 0.6
            x: start.x + (goal.x - start.x) * t - radius
            y: start.y + (goal.y - start.y) * t - radius
            opacity: t < 1 ? 1 : 0

            SequentialAnimation on t {
                PauseAnimation { duration: index * 80 }
                NumberAnimation { to: 1; duration: 250; easing.type: Easing.InQuad }
            }
        }
    }

    Insert {
        id: symbolInsert
        symbol: root.symbol
        size: root.insertSize
        targets: root.elements
        paintColor: root.paintColor
        lightColor: root.lightColor
        insertState: root.flashing || root.pulsing
            ? "lit"
            : (root.done && root.sceneCount === 0 ? "done" : (root.progress > 0 ? "ready" : "off"))
    }
}

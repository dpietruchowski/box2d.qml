import QtQuick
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
    property var floor: null

    readonly property int total: mode === "count" ? hitsNeeded : memberIds.length
    readonly property bool done: total > 0 && progress >= total
    property int hits: 0
    property int progress: 0
    property var seen: ({})
    property bool flashing: false

    signal completed()

    function recordHit(id) {
        if (done || memberIds.indexOf(id) < 0)
            return
        hits += 1
        if (mode !== "count" && !seen[id]) {
            const next = Object.assign({}, seen)
            next[id] = true
            seen = next
            progress = Object.keys(seen).length
        } else if (mode === "count") {
            progress = Math.min(hits, hitsNeeded)
        }
        if (done)
            finish()
    }

    function finish() {
        if (questKey)
            Quest.set(questKey)
        GameSound.play("bong")
        GameHaptics.play("hit")
        flashing = true
        flash.restart()
        completed()
    }

    function reset() {
        flash.stop()
        flashing = false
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

    Timer {
        id: flash
        interval: 600
        onTriggered: root.flashing = false
    }

    Insert {
        symbol: root.symbol
        size: root.insertSize
        targets: root.elements
        insertState: root.flashing ? "lit" : (root.done ? "done" : (root.progress > 0 ? "ready" : "off"))
    }
}

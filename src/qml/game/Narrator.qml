pragma Singleton
import QtQuick
import Box2D 1.0
import Pinball 1.0
import "dmdicons.js" as DmdIcons

QtObject {
    id: root

    property var panel: null
    property bool beatActive: false
    property string currentId: ""

    readonly property string font: "5x7"
    readonly property int panelWidth: 128
    readonly property int panelHeight: 32
    readonly property int iconWidth: 32
    readonly property int margin: 2
    readonly property int linesPerPage: 2
    readonly property int minPageMs: 1600
    readonly property int maxPageMs: 4500
    readonly property int flashMs: 600
    readonly property int meterMs: 1200
    readonly property int cutsceneGuardMs: 8000
    readonly property int maxQueued: 4
    readonly property string storyRoot: "qrc:/dmd/story/"

    readonly property int goalSwapMs: 3500

    property var active: null
    property var queue: []
    property string statusFloor: ""
    property string statusScore: "0"
    property string statusGoal: ""
    property bool goalShown: false
    property string statusItemsKey: ""
    property bool statusDirty: false
    readonly property int statusIntervalMs: 100

    signal finished(string textId)

    function pageMs(page, slow) {
        const chars = page.replace(/\n/g, "").length
        const base = Math.min(maxPageMs, Math.max(minPageMs, 900 + 45 * chars))
        return slow ? Math.round(base * 1.5) : base
    }

    function quote(text) {
        return "\"" + text.replace(/\\/g, "\\\\").replace(/"/g, "\\\"") + "\""
    }

    function pageScene(page, icon) {
        const lines = page.split("\n")
        const left = icon ? iconWidth + margin : 0
        const x = icon ? String(left) : "center"
        const ys = lines.length > 1 ? [6, 19] : [12]
        let script = "dmd 1\nsize " + panelWidth + "x" + panelHeight + "\n"
        if (icon)
            script += "include " + storyRoot + "icons/" + icon + ".dmd\n"
        for (let i = 0; i < lines.length; ++i)
            script += "text " + quote(lines[i]) + " font=" + font + " color=# x=" + x + " y=" + ys[i] + "\n"
        return script
    }

    function textWidth(icon) {
        return panelWidth - 2 * margin - (icon ? iconWidth : 0)
    }

    function buildItem(textId, entry, beat, useShort) {
        const icon = entry.icon || ""
        const source = useShort && entry.short ? entry.short : entry.text
        const pages = panel.paginate(source, font, textWidth(icon), linesPerPage)
        const scenes = []
        const durations = []
        for (let i = 0; i < pages.length; ++i) {
            scenes.push(pageScene(pages[i], icon))
            durations.push(pageMs(pages[i], beat))
        }
        return { id: textId, scenes: scenes, durations: durations, beat: beat, ephemeral: false, cutscene: entry.cutscene || "", index: 0, stage: "idle" }
    }

    function ephemeralItem(script, ms) {
        return { id: "", scenes: [script], durations: [ms], beat: false, ephemeral: true, sticky: false, cutscene: "", index: 0, stage: "idle" }
    }

    function celebrationScene(animation, pages) {
        let script = "dmd 1\nsize " + panelWidth + "x" + panelHeight + "\nloop 0\ninclude " + storyRoot + animation + ".dmd\n"
        let start = 0
        for (const page of pages) {
            const span = " from=" + start + " to=" + (start + page.ms)
            script += "text " + quote(GameLanguage.upper(page.top)) + " font=" + font + " color=# x=center y=6" + span + "\n"
            script += "text " + quote(GameLanguage.upper(page.bottom)) + " font=" + font + " color=" + (page.dim ? "+" : "#")
                + " x=center y=19" + span + (page.blink ? " blink=" + page.blink : "") + "\n"
            start += page.ms
        }
        return script
    }

    function celebrate(parts) {
        if (!panel)
            return
        const item = ephemeralItem("", 0)
        item.scenes = parts.map(part => celebrationScene(part.animation, part.pages))
        item.durations = parts.map(part => part.pages.reduce((sum, page) => sum + page.ms, 0))
        item.sticky = true
        submit(item)
    }

    function lookup(textId) {
        const entry = Story.text(textId)
        if (!entry || !entry.text) {
            console.warn("narrator: unknown text " + textId)
            return null
        }
        return entry
    }

    function submit(item) {
        if (!panel)
            return
        if (item.ephemeral && active && active.ephemeral) {
            if (active.sticky && !item.sticky)
                return
            begin(item)
            return
        }
        if (active) {
            let next = queue.slice()
            if (item.ephemeral) {
                if (!item.sticky && next.some(entry => entry.sticky))
                    return
                next = next.filter(entry => !entry.ephemeral || entry.sticky)
            }
            if (item.sticky) {
                const at = next.findIndex(entry => !entry.sticky)
                next.splice(at < 0 ? next.length : at, 0, item)
            } else {
                next.push(item)
            }
            while (next.length > maxQueued) {
                const drop = next.findIndex(entry => !entry.beat && !entry.sticky)
                if (drop < 0)
                    break
                next.splice(drop, 1)
            }
            queue = next
            return
        }
        begin(item)
    }

    function begin(item) {
        pageTimer.stop()
        guardTimer.stop()
        active = item
        beatActive = item.beat
        currentId = item.id
        if (item.cutscene) {
            item.stage = "cutscene"
            panel.show(storyRoot + item.cutscene + ".dmd", { name: "cutscene_" + item.cutscene })
            guardTimer.restart()
        } else {
            showPage(0)
        }
    }

    function showPage(index) {
        if (!active || active.scenes.length === 0) {
            finish()
            return
        }
        active.stage = "page"
        active.index = index
        panel.clear()
        panel.show(active.scenes[index], { name: "page" })
        pageTimer.interval = active.durations[index]
        pageTimer.restart()
    }

    function nextPage() {
        if (!active)
            return
        if (active.index + 1 < active.scenes.length)
            showPage(active.index + 1)
        else
            finish()
    }

    function finish() {
        pageTimer.stop()
        guardTimer.stop()
        const done = active
        active = null
        beatActive = false
        currentId = ""
        if (panel)
            panel.clear()
        if (done)
            finished(done.id)
        if (!active && queue.length > 0) {
            const next = queue[0]
            queue = queue.slice(1)
            begin(next)
        }
    }

    function endCutscene() {
        if (!active || active.stage !== "cutscene")
            return
        guardTimer.stop()
        showPage(0)
    }

    function say(textId) {
        if (!panel)
            return
        const entry = lookup(textId)
        if (!entry)
            return
        const item = buildItem(textId, entry, false, Quest.seen(textId))
        Quest.markSeen(textId)
        if (entry.cutscene)
            item.cutscene = ""
        submit(item)
    }

    function sayOnce(textId) {
        if (!Quest.seen(textId))
            say(textId)
    }

    function beat(textId) {
        if (!panel)
            return
        const entry = lookup(textId)
        if (!entry)
            return
        const item = buildItem(textId, entry, true, false)
        Quest.markSeen(textId)
        submit(item)
    }

    function intro(floorIndex) {
        if (Quest.visited(floorIndex))
            return false
        Quest.markVisited(floorIndex)
        const info = Quest.floorInfo(floorIndex)
        if (!info.intro)
            return false
        beat(info.intro)
        return true
    }

    function flash(text) {
        if (!panel)
            return
        submit(ephemeralItem(pageScene(text, ""), flashMs))
    }

    function meter(label, value, max) {
        if (!panel)
            return
        const inner = 122
        const filled = max > 0 ? Math.round(inner * Math.max(0, Math.min(1, value / max))) : 0
        const border = "+".repeat(inner + 2)
        const middle = "+" + "#".repeat(filled) + ".".repeat(inner - filled) + "+"
        let script = "dmd 1\nsize " + panelWidth + "x" + panelHeight + "\n"
        script += "text " + quote(label) + " font=" + font + " color=# x=center y=8\n"
        script += "frame x=" + margin + " y=21\n" + border + "\n" + middle + "\n" + middle + "\n" + middle + "\n" + border + "\nend\n"
        submit(ephemeralItem(script, meterMs))
    }

    function cutscene(name, textId) {
        if (!panel)
            return
        const item = textId && lookup(textId) ? buildItem(textId, lookup(textId), true, false) : { id: name, scenes: [], durations: [], beat: true, ephemeral: false }
        item.id = textId || name
        item.cutscene = name
        item.beat = true
        item.index = 0
        item.stage = "idle"
        submit(item)
    }

    function skip() {
        if (!active)
            return
        if (active.stage === "cutscene") {
            panel.clear()
            endCutscene()
        } else {
            nextPage()
        }
    }

    function cut() {
        queue = queue.filter(entry => entry.sticky)
        if (active && !active.sticky)
            finish()
    }

    function reset() {
        pageTimer.stop()
        guardTimer.stop()
        active = null
        queue = []
        beatActive = false
        currentId = ""
        if (panel)
            panel.clear()
    }

    function statusScript(items) {
        const grid = DmdIcons.blank(panelWidth, panelHeight)
        DmdIcons.paint(grid, ["-".repeat(panelWidth - 28)], 12, 16)
        const step = DmdIcons.size + 2
        const left = panelWidth - 12 - items.length * step + 2
        for (let i = 0; i < items.length; ++i) {
            DmdIcons.paint(grid, DmdIcons.rows[items[i]], left + i * step, 20)
        }
        return "dmd 1\nname status\nsize " + panelWidth + "x" + panelHeight + "\n"
            + "frame\n" + grid.join("\n") + "\nend\n"
            + "text \"{floorName}\" font=" + font + " color=# x=center y=5\n"
            + "text \"{score}\" font=3x5 color=# x=12 y=22\n"
    }

    function setStatus(floorName, score, items, goal) {
        statusFloor = floorName
        statusScore = String(score)
        statusGoal = goal || ""
        if (statusGoal === "")
            goalShown = false
        if (!panel)
            return
        const key = (items || []).join(",")
        if (key !== statusItemsKey) {
            statusItemsKey = key
            panel.background = statusScript(items || [])
        }
        if (statusTimer.running)
            statusDirty = true
        else {
            applyStatus()
            statusTimer.start()
        }
    }

    function applyStatus() {
        if (panel)
            panel.variables = { floorName: goalShown ? statusGoal : statusFloor, score: statusScore }
    }

    onGoalShownChanged: applyStatus()

    onPanelChanged: {
        statusItemsKey = ""
        if (panel)
            panel.background = statusScript([])
    }

    property Timer statusTimer: Timer {
        interval: root.statusIntervalMs
        onTriggered: {
            if (!root.statusDirty)
                return
            root.statusDirty = false
            root.applyStatus()
            statusTimer.start()
        }
    }

    property SimTimer pageTimer: SimTimer {
        onTriggered: root.nextPage()
    }

    property SimTimer goalTimer: SimTimer {
        interval: root.goalSwapMs
        repeat: true
        running: root.statusGoal !== ""
        onTriggered: root.goalShown = !root.goalShown
    }

    property SimTimer guardTimer: SimTimer {
        interval: root.cutsceneGuardMs
        onTriggered: root.endCutscene()
    }

    property Connections panelEvents: Connections {
        target: root.panel
        ignoreUnknownSignals: true

        function onSceneFinished(name) {
            if (root.active && root.active.stage === "cutscene" && name === "cutscene_" + root.active.cutscene)
                root.endCutscene()
        }
    }
}

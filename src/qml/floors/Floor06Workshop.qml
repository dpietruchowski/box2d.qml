import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: workshop

    index: 6
    lampPosition: Qt.point(-120, 230)

    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
    readonly property bool spoolDone: {
        Quest.revision
        return Quest.has("f6.spool")
    }
    readonly property bool shearsDone: {
        Quest.revision
        return Quest.has("f6.shears")
    }
    readonly property bool wickDone: {
        Quest.revision
        return Quest.has("item.wick")
    }
    readonly property bool oilcanDone: {
        Quest.revision
        return Quest.has("item.oilcan")
    }
    readonly property bool hammerDone: {
        Quest.revision
        return Quest.has("f6.hammer")
    }
    readonly property bool pliersDone: {
        Quest.revision
        return Quest.has("f6.pliers")
    }
    readonly property bool screwdriverDone: {
        Quest.revision
        return Quest.has("f6.screwdriver")
    }
    readonly property bool toolsReady: hammerDone && pliersDone && screwdriverDone
    readonly property int lockRepeatMs: 20000
    readonly property var smallFlipper: ({ name: "small", side: 1, pivot: Qt.vector2d(-205, 30), length: 55,
                                           lower: -0.5, upper: 0.5 })
    readonly property var extraFlippers: [smallFlipper]
    readonly property alias catSpot: cat
    property int viseIndex: 0
    property var lockSaid: ({})

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

    function strikeVise(forced) {
        if (!shearsDone) {
            sayLock("f6.lock.vise")
            return
        }
        if (wickDone || (!forced && viseIndex !== 2))
            return
        Quest.give("wick")
        sound("item_get")
        haptic("item_get")
        points(2500, Qt.vector2d(0, 300))
    }

    function strikeTool(questId) {
        if (Quest.has(questId))
            return
        Quest.set(questId)
        sound("metal_ding")
        haptic("hit")
        points(400, Qt.vector2d(110, 300))
    }

    function strikeScrewdriver() {
        if (!screwdriverDone) {
            strikeTool("f6.screwdriver")
        } else if (toolsReady && !oilcanDone) {
            Quest.give("oilcan")
            sound("item_get")
            haptic("item_get")
            points(3000, Qt.vector2d(110, 265))
        } else if (!toolsReady) {
            sayLock("f6.lock.tools")
        }
    }

    onQuestHit: function(questId) {
        if (questId === "f6.lamp") {
            if (lit)
                return
            if (hasMatches) {
                Quest.lightFloor(6)
                sound("match_strike")
                sound("light_on")
                haptic("light_on")
                points(2000, Qt.vector2d(lampPosition.x, lampPosition.y))
            } else {
                sayLock("f6.lock.lamp")
            }
        } else if (questId === "f6.shears") {
            if (shearsDone)
                return
            if (!spoolDone) {
                sayLock("f6.lock.spool")
                return
            }
            Quest.set("f6.shears")
            sound("rope_creak")
            haptic("hit")
            points(500, Qt.vector2d(-130, 40))
        } else if (questId === "f6.vise") {
            strikeVise(false)
        } else if (questId === "f6.hammer" || questId === "f6.pliers") {
            if (lit)
                strikeTool(questId)
        } else if (questId === "f6.screwdriver") {
            if (lit)
                strikeScrewdriver()
        }
    }

    Component.onCompleted: {
        register("f6.spool", spoolProxy)
        register("f6.vise", viseProxy)
        register("f6.screwdriver", screwdriverProxy)
    }

    QtObject {
        id: spoolProxy

        function simulateHit() {
            for (let i = 0; i < spool.needed; ++i)
                spool.simulateHit()
        }
    }

    QtObject {
        id: viseProxy

        function simulateHit() { workshop.strikeVise(true) }
    }

    QtObject {
        id: screwdriverProxy

        function simulateHit() { workshop.strikeScrewdriver() }
    }

    Decal {
        symbol: "fresnel_lens"
        size: 120
        cx: workshop.lampPosition.x
        cy: workshop.lampPosition.y
        color: workshop.lit ? Theme.amber : Theme.imprint
        opacity: workshop.lit ? 0.45 : 0.3
    }

    Decal {
        symbol: "anvil"
        size: 50
        cx: -150
        cy: 330
        color: Theme.imprint
        opacity: 0.3
    }

    StandupTarget {
        position: Qt.vector2d(-120, 230)
        angle: 0.4
        questId: "f6.lamp"
        symbol: "lamp"
        insertSize: 46
        insertState: workshop.lit ? "lit" : (workshop.hasMatches ? "ready" : "off")
    }

    LoopLane {
        id: spool

        entry: Qt.vector2d(30, 240)
        exit: Qt.vector2d(95, 240)
        symbol: "spool"
        symbolPosition: Qt.vector2d(60, 290)
        symbolSize: 44
        questId: "f6.spool"
        needed: 3
        active: workshop.lit && !workshop.spoolDone
        insertState: workshop.spoolDone ? "done" : (workshop.lit ? "ready" : "off")

        onCompleted: {
            Quest.set("f6.spool")
            workshop.say("f6.hint.shears")
        }
    }

    KickoutHole {
        position: Qt.vector2d(-100, 60)
        radius: 18
        questId: "f6.shears"
        symbol: "shears"
        insertSize: 50
        insertState: workshop.shearsDone ? "done" : (workshop.spoolDone ? "ready" : "off")
        holdWhile: Narrator.blocking
        ejectVelocity: Qt.vector2d(190, -240)
    }

    Timer {
        id: viseClock
        interval: 350
        repeat: true
        running: workshop.lit && workshop.shearsDone && !workshop.wickDone
        onTriggered: workshop.viseIndex = (workshop.viseIndex + 1) % 5
    }

    Repeater {
        model: 5

        Insert {
            required property int index
            symbol: "lamp"
            size: 16
            cx: -90 + index * 30
            cy: 340
            insertState: workshop.lit && workshop.viseIndex === index ? "lit" : (workshop.lit ? "ready" : "off")
        }
    }

    StandupTarget {
        position: Qt.vector2d(-30, 300)
        questId: "f6.vise"
        symbol: "vise"
        insertSize: 40
        insertState: workshop.wickDone ? "done" : (workshop.shearsDone ? "ready" : "off")
    }

    StandupTarget {
        position: Qt.vector2d(60, 358)
        questId: "f6.hammer"
        symbol: "hammer"
        insertSize: 40
        active: workshop.lit && !workshop.hammerDone
        insertState: workshop.hammerDone ? "done" : (workshop.lit ? "ready" : "off")
    }

    StandupTarget {
        position: Qt.vector2d(150, 305)
        questId: "f6.pliers"
        symbol: "pliers"
        insertSize: 40
        active: workshop.lit && !workshop.pliersDone
        insertState: workshop.pliersDone ? "done" : (workshop.lit ? "ready" : "off")
    }

    StandupTarget {
        position: Qt.vector2d(125, 250)
        questId: "f6.screwdriver"
        symbol: "screwdriver"
        insertSize: 40
        active: workshop.lit && !workshop.oilcanDone
        insertState: workshop.oilcanDone ? "done" : (workshop.lit ? "ready" : "off")
    }

    Bumper {
        position: Qt.vector2d(-60, 170)
        radius: 22
        soundName: "metal_ding"
    }

    Bumper {
        position: Qt.vector2d(-170, 190)
        radius: 22
        soundName: "metal_ding"
    }

    Flipper {
        side: workshop.smallFlipper.side
        pivotPosition: workshop.smallFlipper.pivot
        flipperLength: workshop.smallFlipper.length
        flipperHeight: 12
        lowerAngle: workshop.smallFlipper.lower
        upperAngle: workshop.smallFlipper.upper
        motorSpeed: workshop.frame.leftActive ? 30 : -15
    }

    Wall {
        positionA: Qt.vector2d(-220, 75)
        positionB: Qt.vector2d(-200, 44)
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(-190, 200)
    }
}

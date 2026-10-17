import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: workshop

    index: 6
    lampPosition: Qt.point(122, 40)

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
    readonly property color lampColor: Theme.amber
    readonly property color spoolColor: Theme.sea
    readonly property color shearsColor: Theme.spark
    readonly property color viseColor: Theme.sea
    readonly property color toolsColor: Theme.brass
    readonly property vector2d lampSpot: Qt.vector2d(122, 40)
    readonly property vector2d spoolCentre: Qt.vector2d(-110, 335)
    readonly property vector2d shearsSpot: Qt.vector2d(78, 215)
    readonly property vector2d viseSpot: Qt.vector2d(30, 262)
    readonly property vector2d toolsSpot: Qt.vector2d(-135, 110)
    readonly property vector2d stairsSpot: Qt.vector2d(150, 470)
    readonly property real toolsTilt: -0.2
    readonly property int lockRepeatMs: 20000
    readonly property alias catSpot: cat
    property int viseIndex: 0
    property var lockSaid: ({})

    function ringPoint(radius, degrees) {
        const a = degrees * Math.PI / 180
        return Qt.vector2d(spoolCentre.x + radius * Math.cos(a), spoolCentre.y + radius * Math.sin(a))
    }

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

    function lampHit() {
        if (lit)
            return
        if (!hasMatches) {
            sayLock("f6.lamp.dark")
            return
        }
        Quest.lightFloor(6)
        sound("match_strike")
        sound("chime_chord")
        sound("light_on")
        haptic("light_on")
        lampWave.play()
        points(500, lampSpot)
        say("f6.lamp.lit")
    }

    function shearsHit() {
        if (shearsDone)
            return
        if (!spoolDone) {
            sayLock("f6.shears.lock")
            return
        }
        Quest.set("f6.shears")
        sound("rope_creak")
        haptic("hit")
        points(50, shearsSpot)
        say("f6.shears.done")
    }

    function strikeVise(forced) {
        if (!shearsDone) {
            sayLock("f6.vise.lock")
            return
        }
        if (wickDone)
            return
        if (!forced && viseIndex !== 2) {
            sayLock("f6.vise.miss")
            return
        }
        Quest.give("wick")
        sound("item_get")
        haptic("item_get")
        points(500, viseSpot)
        say("f6.vise.wick")
    }

    function toolHit(questId) {
        if (!lit || Quest.has(questId))
            return
        Quest.set(questId)
        sound("metal_ding")
        haptic("hit")
        points(20, toolsSpot)
        if (Quest.has("f6.hammer") && Quest.has("f6.pliers") && Quest.has("f6.screwdriver") && !oilcanDone) {
            Quest.give("oilcan")
            sound("item_get")
            haptic("item_get")
            points(500, toolsSpot)
            say("f6.tools.done")
            return
        }
        say(questId + ".done")
    }

    onQuestHit: function(questId) {
        if (questId === "f6.lamp")
            lampHit()
        else if (questId === "f6.shears")
            shearsHit()
        else if (questId === "f6.vise")
            strikeVise(false)
        else if (questId === "f6.hammer" || questId === "f6.pliers" || questId === "f6.screwdriver")
            toolHit(questId)
    }

    Connections {
        target: Quest

        function onStairsOpened(floor) {
            if (floor === workshop.index) {
                workshop.points(150, workshop.stairsSpot)
                workshop.say("f6.stairs.open")
            }
        }
    }

    Component.onCompleted: {
        register("f6.spool", spoolProxy)
        register("f6.vise", viseProxy)
        register("f6.hammer", hammerProxy)
        register("f6.pliers", pliersProxy)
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
        id: hammerProxy

        function simulateHit() { workshop.toolHit("f6.hammer") }
    }

    QtObject {
        id: pliersProxy

        function simulateHit() { workshop.toolHit("f6.pliers") }
    }

    QtObject {
        id: screwdriverProxy

        function simulateHit() { workshop.toolHit("f6.screwdriver") }
    }

    Decal {
        symbol: "hatch"
        size: 38
        cx: -6
        cy: 462
        color: Theme.imprint
        opacity: 0.5
    }

    StandupTarget {
        position: workshop.lampSpot
        angle: 0
        targetWidth: 12
        targetHeight: 54
        score: 0
        questId: "f6.lamp"
        lit: workshop.lit
        lightColor: workshop.lampColor
        latchLight: true
    }

    LightWave {
        id: lampWave
        origin: workshop.lampSpot
        durationMs: 900
        targets: [lampInsert, lampArrow]
    }

    Insert {
        id: lampInsert
        symbol: "lamp"
        size: 44
        cx: 88
        cy: 85
        lightColor: workshop.lampColor
        insertState: workshop.lit ? "lit" : (workshop.hasMatches ? "ready" : "off")
    }

    ShotArrow {
        id: lampArrow
        flipperSide: 1
        to: workshop.lampSpot
        along: 0.56
        tint: workshop.lampColor
        wanted: workshop.hasMatches && !workshop.lit
    }

    LoopLane {
        id: spool

        entry: workshop.ringPoint(36, 170)
        exit: workshop.ringPoint(36, 180)
        sensorRadius: 16
        windowMs: 6000
        needed: 3
        score: 10
        questId: "f6.spool"
        symbol: "spool"
        symbolPosition: workshop.spoolCentre
        symbolSize: 42
        active: workshop.lit && !workshop.spoolDone
        insertState: workshop.spoolDone ? "done" : (workshop.lit ? "ready" : "off")

        onLooped: function(count) {
            if (count < spool.needed)
                workshop.say("f6.spool." + count)
        }

        onCompleted: {
            Quest.set("f6.spool")
            workshop.points(200, workshop.spoolCentre)
            workshop.say("f6.spool.done")
        }
    }

    Repeater {
        model: 24

        Wall {
            required property int index
            positionA: workshop.ringPoint(58, -15 + index * 280 / 24)
            positionB: workshop.ringPoint(58, -15 + (index + 1) * 280 / 24)
            fillColor: workshop.spoolColor
        }
    }

    ProgressDots {
        n: spool.needed
        count: workshop.spoolDone ? spool.needed : Math.min(spool.passes, spool.needed)
        color: workshop.spoolColor
        x: workshop.spoolCentre.x - width / 2
        y: 411 - height / 2
    }

    ShotArrow {
        flipperSide: -1
        to: Qt.vector2d(-76.7, 287.5)
        along: 0.59
        tint: workshop.spoolColor
        wanted: workshop.lit && !workshop.spoolDone
    }

    KickoutHole {
        position: workshop.shearsSpot
        radius: 18
        score: 0
        questId: "f6.shears"
        symbol: "shears"
        insertSize: 56
        insertState: workshop.shearsDone ? "done" : (workshop.spoolDone ? "ready" : "off")
        ejectVelocity: Qt.vector2d(190, -240)
    }

    ShotArrow {
        flipperSide: 1
        to: workshop.shearsSpot
        along: 0.76
        tint: workshop.shearsColor
        wanted: workshop.spoolDone && !workshop.shearsDone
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
            cx: workshop.viseSpot.x + (index - 2) * 24
            cy: 298
            insertState: workshop.lit && workshop.viseIndex === index ? "lit" : (workshop.lit ? "ready" : "off")
        }
    }

    StandupTarget {
        position: workshop.viseSpot
        angle: 0
        targetWidth: 32
        targetHeight: 12
        score: 0
        questId: "f6.vise"
        lightColor: workshop.viseColor
    }

    Insert {
        symbol: "vise"
        size: 34
        cx: 104
        cy: 285
        paintColor: workshop.viseColor
        lightColor: workshop.viseColor
        insertState: workshop.wickDone ? "done" : (workshop.shearsDone ? "ready" : "off")
    }

    ShotArrow {
        flipperSide: -1
        to: workshop.viseSpot
        along: 0.85
        tint: workshop.viseColor
        wanted: workshop.shearsDone && !workshop.wickDone
    }

    Repeater {
        model: ["hammer", "pliers", "screwdriver"]

        DropTarget {
            required property int index
            required property string modelData
            readonly property string questId: "f6." + modelData

            position: Qt.vector2d(workshop.toolsSpot.x + (index - 1) * 32,
                                  workshop.toolsSpot.y + (index - 1) * 32 * Math.tan(workshop.toolsTilt))
            angle: workshop.toolsTilt
            targetWidth: 28
            targetHeight: 12
            score: 0
            minHitSpeed: workshop.lit ? 100 : 1e9
            down: {
                Quest.revision
                return Quest.has(questId)
            }

            onKnockedDown: workshop.reportHit(questId)
        }
    }

    Insert {
        symbol: "hammer"
        size: 44
        cx: -135
        cy: 155
        paintColor: workshop.toolsColor
        lightColor: workshop.toolsColor
        insertState: workshop.toolsReady ? "done" : (workshop.lit ? "ready" : "off")
    }

    ShotArrow {
        flipperSide: -1
        to: workshop.toolsSpot
        along: 0.68
        tint: workshop.toolsColor
        wanted: workshop.lit && !workshop.toolsReady
    }

    Bumper {
        position: Qt.vector2d(14, 400)
        radius: 17
        soft: false
        score: 5
        color: Theme.paint
        soundName: "metal_ding"
    }

    ShotArrow {
        id: stairsArrow
        flipperSide: 1
        to: Qt.vector2d(153, -45)
        along: 0.82
        tint: workshop.lampColor
        wanted: workshop.lit && workshop.wickDone && !workshop.stairsOpen
    }

    ChaseLights {
        start: Qt.vector2d(112.5, -125)
        end: Qt.vector2d(129, -89)
        count: 3
        color: workshop.lampColor
        running: workshop.lit && !workshop.stairsOpen
        opacity: running ? 1 : 0.25
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(-186, 262)
    }
}

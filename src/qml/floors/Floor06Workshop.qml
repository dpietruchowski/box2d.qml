import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: workshop

    index: 6
    lampPosition: Qt.point(122, 20)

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
    readonly property vector2d lampSpot: Qt.vector2d(122, 20)
    readonly property vector2d spoolCentre: Qt.vector2d(-85, 195)
    readonly property real spoolRadius: 58
    readonly property vector2d shearsSpot: Qt.vector2d(115, 95)
    readonly property vector2d viseSpot: Qt.vector2d(50, 150)
    readonly property vector2d toolsSpot: Qt.vector2d(-133, 50)
    readonly property real toolsTilt: -0.2
    readonly property alias catSpot: cat
    property int viseIndex: 0

    function ringPoint(radius, degrees) {
        const a = degrees * Math.PI / 180
        return Qt.vector2d(spoolCentre.x + radius * Math.cos(a), spoolCentre.y + radius * Math.sin(a))
    }

    function lampHit() {
        if (lit)
            return
        if (!lampGoal.ready) {
            lampGoal.sayLock()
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
        if (!shearsGoal.ready) {
            shearsGoal.sayLock()
            return
        }
        Quest.set("f6.shears")
        sound("rope_creak")
        haptic("hit")
        points(50, shearsSpot)
        say("f6.shears.done")
    }

    function strikeVise(forced) {
        if (!viseGoal.ready) {
            viseGoal.sayLock()
            return
        }
        if (wickDone)
            return
        if (!forced && Math.abs(viseIndex - 2) > 1) {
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

    StandupTarget {
        id: lampPlate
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
        targets: [lampGoal.insert, shearsGoal.insert, viseGoal.insert]
    }

    Objective {
        id: lampGoal
        step: "f6.lamp"
        symbol: "lamp"
        size: 44
        at: Qt.vector2d(workshop.lampSpot.x + 22, workshop.lampSpot.y)
        owners: [lampPlate]
        color: workshop.lampColor
        arrowSide: 1
        aim: workshop.lampSpot
        along: 0.56
        lockText: "f6.lamp.dark"
    }

    LoopLane {
        id: spool

        entry: workshop.ringPoint(workshop.spoolRadius - 22, 170)
        exit: workshop.ringPoint(workshop.spoolRadius - 22, 180)
        sensorRadius: 16
        windowMs: 0
        needed: 3
        score: 10
        questId: "f6.spool"
        active: workshop.lit && !workshop.spoolDone

        onLooped: function(count) {
            if (count < spool.needed) {
                workshop.sound("chime_up")
                workshop.haptic("hit")
                workshop.say("f6.spool." + count)
            }
        }

        onCompleted: {
            Quest.set("f6.spool")
            workshop.sound("chime_chord")
            workshop.haptic("item_get")
            workshop.points(200, workshop.spoolCentre)
            workshop.say("f6.spool.done")
        }
    }

    Repeater {
        model: 24

        Wall {
            required property int index
            positionA: workshop.ringPoint(workshop.spoolRadius, -15 + index * 280 / 24)
            positionB: workshop.ringPoint(workshop.spoolRadius, -15 + (index + 1) * 280 / 24)
            fillColor: workshop.spoolColor
        }
    }

    ProgressDots {
        n: spool.needed
        count: workshop.spoolDone ? spool.needed : Math.min(spool.passes, spool.needed)
        color: workshop.spoolColor
        x: workshop.spoolCentre.x - width / 2
        y: workshop.spoolCentre.y + workshop.spoolRadius + 18 - height / 2
    }

    Objective {
        step: "f6.spool"
        symbol: "spool"
        size: 42
        at: workshop.spoolCentre
        owners: [spool]
        color: workshop.spoolColor
        arrowSide: -1
        aim: Qt.vector2d(-51.7, 165)
        along: 0.59
    }

    KickoutHole {
        id: shearsHole
        position: workshop.shearsSpot
        radius: 18
        score: 0
        questId: "f6.shears"
        ejectVelocity: Qt.vector2d(-190, -260)
    }

    Objective {
        id: shearsGoal
        step: "f6.shears"
        symbol: "shears"
        size: 50
        at: workshop.shearsSpot
        owners: [shearsHole]
        color: workshop.shearsColor
        arrowSide: 1
        aim: workshop.shearsSpot
        along: 0.76
        lockText: "f6.shears.lock"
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
            cy: workshop.viseSpot.y + 55.4
            insertState: workshop.lit && workshop.viseIndex === index ? "lit" : (workshop.lit ? "ready" : "off")
        }
    }

    StandupTarget {
        id: visePlate
        position: workshop.viseSpot
        angle: 0
        targetWidth: 32
        targetHeight: 12
        score: 0
        questId: "f6.vise"
        lightColor: workshop.viseColor
    }

    Objective {
        id: viseGoal
        step: "f6.vise"
        symbol: "vise"
        size: 34
        at: Qt.vector2d(workshop.viseSpot.x, workshop.viseSpot.y + 20)
        owners: [visePlate]
        color: workshop.viseColor
        arrowSide: -1
        aim: workshop.viseSpot
        along: 0.85
        lockText: "f6.vise.lock"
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

    Repeater {
        model: ["hammer", "pliers", "screwdriver"]

        Objective {
            required property int index
            required property string modelData

            step: "f6." + modelData
            symbol: modelData
            size: 30
            at: Qt.vector2d(workshop.toolsSpot.x + (index - 1) * 32,
                            workshop.toolsSpot.y + (index - 1) * 32 * Math.tan(workshop.toolsTilt) + 26)
            color: workshop.toolsColor
        }
    }

    ShotArrow {
        flipperSide: -1
        to: workshop.toolsSpot
        along: 0.68
        tint: workshop.toolsColor
        wanted: workshop.lit && !workshop.toolsReady
    }

    Bumper {
        position: Qt.vector2d(110, 240)
        radius: 17
        soft: false
        score: 5
        soundName: "metal_ding"
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(150, 185)
        radius: 18
    }
}

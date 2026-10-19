import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: workshop

    index: 6
    lampPosition: Qt.point(-50, 150)

    readonly property int windsNeeded: 3
    readonly property int winds: {
        Quest.revision
        return Quest.count("f6.winds")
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
    readonly property vector2d lampSpot: Qt.vector2d(-100, 228)
    readonly property vector2d spoolCentre: Qt.vector2d(-25, 195)
    readonly property vector2d shearsSpot: Qt.vector2d(115, 95)
    readonly property vector2d viseSpot: Qt.vector2d(50, 150)
    readonly property vector2d toolsSpot: Qt.vector2d(-134, 82)
    readonly property real toolsTilt: 0
    readonly property real toolsGap: 72
    readonly property real toolsLean: 24
    readonly property vector2d oilcanSpot: Qt.vector2d(-80, 6)
    readonly property vector2d spoolSpot: Qt.vector2d(-25, 243)
    readonly property vector2d threadStart: Qt.vector2d(-3, 226)
    readonly property vector2d threadEnd: Qt.vector2d(50, 166)
    readonly property vector2d threadTail: Qt.vector2d(115, 164)
    readonly property vector2d wickSpot: Qt.vector2d(50, 214)
    readonly property alias catSpot: cat

    function winding() {
        if (!lit || spoolDone)
            return
        const now = Quest.add("f6.winds", 1, windsNeeded)
        if (now >= windsNeeded) {
            Quest.set("f6.spool")
            sound("chime_chord")
            haptic("item_get")
            points(200, spoolCentre)
            say("f6.spool.done")
            return
        }
        sound("chime_up")
        haptic("hit")
        points(10, spoolCentre)
        say("f6.spool." + now)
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

    function strikeVise() {
        if (!viseGoal.ready) {
            viseGoal.sayLock()
            return
        }
        if (wickDone)
            return
        Quest.give("wick")
        sound("item_get")
        haptic("item_get")
        points(500, viseSpot)
        say("f6.vise.wick")
    }

    function toolFall(questId) {
        if (!lit && !lampGoal.ready) {
            lampGoal.sayLock()
            return false
        }
        reportHit(questId)
        reportHit("f6.lamp")
        return true
    }

    function toolHit(questId) {
        if (Quest.has(questId))
            return
        Quest.set(questId)
        sound("metal_ding")
        haptic("hit")
        points(20, toolsSpot)
        if (!lit)
            return
        if (Quest.has("f6.hammer") && Quest.has("f6.pliers") && Quest.has("f6.screwdriver") && !oilcanDone) {
            Quest.give("oilcan")
            sound("item_get")
            haptic("item_get")
            points(500, toolsSpot)
            say("f6.tools.done")
            return
        }
        const left = ["f6.hammer", "f6.pliers", "f6.screwdriver"].filter(id => !Quest.has(id)).length
        say("f6.tools.left." + left)
    }

    onQuestHit: function(questId) {
        if (questId === "f6.lamp")
            lampHit()
        else if (questId === "f6.spool")
            winding()
        else if (questId === "f6.shears")
            shearsHit()
        else if (questId === "f6.vise")
            strikeVise()
        else if (questId === "f6.hammer" || questId === "f6.pliers" || questId === "f6.screwdriver")
            toolHit(questId)
    }

    Component.onCompleted: {
        register("f6.spool", spoolProxy)
        register("f6.lamp", lampProxy)
        register("f6.vise", viseProxy)
        register("f6.hammer", hammerProxy)
        register("f6.pliers", pliersProxy)
        register("f6.screwdriver", screwdriverProxy)
    }

    QtObject {
        id: spoolProxy

        function simulateHit() {
            for (let i = 0; i < workshop.windsNeeded; ++i)
                spool.simulateHit()
        }
    }

    QtObject {
        id: lampProxy

        function simulateHit() {
            const tools = ["f6.hammer", "f6.pliers", "f6.screwdriver"]
            const free = tools.find(questId => !Quest.has(questId))
            if (free)
                workshop.toolFall(free)
            else
                workshop.lampHit()
        }
    }

    QtObject {
        id: viseProxy

        function simulateHit() { workshop.strikeVise() }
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
        size: 48
        at: workshop.lampSpot
        color: workshop.lampColor
        lockText: "f6.lamp.dark"
    }

    Spinner {
        id: spool
        pivotPosition: workshop.spoolCentre
        length: 44
        thickness: 6
        angularDamping: 0.2
        score: 0
        soundName: "rope_creak"
        questId: "f6.spool"
    }

    Item {
        z: Theme.zArt + 1

        Repeater {
            model: workshop.windsNeeded

            Rectangle {
                required property int index
                readonly property real dx: workshop.threadEnd.x - workshop.threadStart.x
                readonly property real dy: workshop.threadEnd.y - workshop.threadStart.y
                readonly property bool wound: workshop.spoolDone || index < workshop.winds

                x: workshop.threadStart.x + dx * index / workshop.windsNeeded
                y: workshop.threadStart.y + dy * index / workshop.windsNeeded - height / 2
                width: Math.hypot(dx, dy) / workshop.windsNeeded
                height: 4
                radius: 2
                color: workshop.spoolColor
                opacity: wound ? 0.9 : 0.25
                transformOrigin: Item.Left
                rotation: Math.atan2(dy, dx) * 180 / Math.PI
            }
        }

        Rectangle {
            readonly property real dx: workshop.threadTail.x - workshop.threadEnd.x
            readonly property real dy: workshop.threadTail.y - workshop.threadEnd.y

            x: workshop.threadEnd.x
            y: workshop.threadEnd.y - height / 2
            width: Math.hypot(dx, dy)
            height: 4
            radius: 2
            color: workshop.spoolColor
            opacity: workshop.shearsDone ? 0 : (workshop.spoolDone ? 0.9 : 0.25)
            transformOrigin: Item.Left
            rotation: Math.atan2(dy, dx) * 180 / Math.PI
        }
    }

    Objective {
        step: "f6.spool"
        symbol: "spool"
        size: 48
        at: workshop.spoolSpot
        color: workshop.spoolColor
        arrowSide: -1
        aim: Qt.vector2d(workshop.spoolCentre.x, workshop.spoolCentre.y - 22)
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
        size: 48
        at: workshop.shearsSpot
        owners: [shearsHole]
        color: workshop.shearsColor
        arrowSide: 1
        aim: workshop.shearsSpot
        along: 0.76
        lockText: "f6.shears.lock"
    }

    StandupTarget {
        id: visePlate
        position: workshop.viseSpot
        angle: 0
        targetWidth: 44
        targetHeight: 30
        bodyColor: Theme.clear
        edgeColor: Theme.clear
        score: 0
        questId: "f6.vise"
        lightColor: workshop.viseColor
    }

    Item {
        x: workshop.viseSpot.x
        y: workshop.viseSpot.y
        z: Theme.zElements + 1

        Rectangle {
            x: -24
            y: -15
            width: 48
            height: 8
            radius: 2
            color: Theme.iron
            border.color: Theme.brass
            border.width: 1.5
        }

        Repeater {
            model: [-22, 3]

            Rectangle {
                required property real modelData

                x: modelData
                y: -7
                width: 19
                height: 22
                radius: 2
                color: Theme.iron
                border.color: Theme.brass
                border.width: 1.5

                Rectangle {
                    x: 0
                    y: parent.height - 4
                    width: parent.width
                    height: 4
                    color: Theme.brass
                }
            }
        }

        Rectangle {
            x: -1.5
            y: 0
            width: 3
            height: 21
            radius: 1.5
            color: workshop.viseColor
            visible: workshop.spoolDone && !workshop.wickDone
        }

        Rectangle {
            x: -36
            y: 1
            width: 14
            height: 4
            color: Theme.brass
        }

        Rectangle {
            x: -39
            y: -9
            width: 3
            height: 24
            radius: 1.5
            color: Theme.brass
        }

        Repeater {
            model: [-11, 14]

            Rectangle {
                required property real modelData

                x: -40.5
                y: modelData
                width: 6
                height: 6
                radius: 3
                color: Theme.brass
            }
        }
    }

    Objective {
        id: viseGoal
        step: "f6.vise"
        symbol: "wick"
        size: 48
        at: workshop.wickSpot
        color: workshop.viseColor
        arrowSide: -1
        aim: workshop.viseSpot
        along: 0.85
        lockText: "f6.vise.lock"
    }

    Rectangle {
        x: workshop.toolsSpot.x - width / 2
        y: workshop.toolsSpot.y - height / 2
        width: Math.hypot(workshop.toolsGap, workshop.toolsLean) * 2 + 64
        height: 64
        rotation: Math.atan2(workshop.toolsGap, workshop.toolsLean) * 180 / Math.PI
        radius: 6
        color: Qt.alpha(workshop.toolsColor, 0.12)
        border.color: Qt.alpha(workshop.toolsColor, 0.5)
        border.width: 2
        z: Theme.zArt
    }

    Repeater {
        model: ["hammer", "pliers", "screwdriver"]

        Item {
            id: slot

            required property int index
            required property string modelData
            readonly property vector2d spot: Qt.vector2d(
                workshop.toolsSpot.x + (index - 1) * workshop.toolsLean,
                workshop.toolsSpot.y + (index - 1) * workshop.toolsGap)
            readonly property bool taken: {
                Quest.revision
                return Quest.has("f6." + modelData)
            }

            DropTarget {
                id: drop

                readonly property string questId: "f6." + slot.modelData

                position: slot.spot
                angle: workshop.toolsTilt
                targetWidth: 30
                targetHeight: 30
                drawBody: false
                score: 0
                down: slot.taken

                onKnockedDown: {
                    if (!workshop.toolFall(questId))
                        reset()
                }
            }

            Rectangle {
                x: slot.spot.x - 17
                y: slot.spot.y - 17
                width: 34
                height: 34
                radius: 5
                color: "transparent"
                border.color: Qt.alpha(workshop.toolsColor, 0.5)
                border.width: 2
                rotation: workshop.toolsTilt * 180 / Math.PI
                visible: slot.taken
                z: Theme.zArt
            }

            Objective {
                step: "f6." + slot.modelData
                symbol: slot.modelData
                size: 48
                at: slot.spot
                owners: [drop]
                shown: !slot.taken
                color: workshop.toolsColor
            }
        }
    }

    Insert {
        symbol: "oilcan"
        size: 48
        cx: workshop.oilcanSpot.x
        cy: workshop.oilcanSpot.y
        insertState: workshop.oilcanDone ? "lit" : (workshop.toolsReady ? "ready" : "off")
        paintColor: workshop.toolsColor
        lightColor: workshop.toolsColor
    }

    ShotArrow {
        flipperSide: -1
        to: workshop.toolsSpot
        along: 0.68
        tint: workshop.toolsColor
        wanted: (workshop.lit || lampGoal.ready) && !workshop.toolsReady
    }

    Bumper {
        id: anvil
        position: Qt.vector2d(110, 240)
        radius: 17
        soft: false
        score: 10
        capped: false
        color: "transparent"
        rimColor: "transparent"
        soundName: "metal_ding"
    }

    Item {
        z: 1

        Decal {
            symbol: "anvil"
            size: 30
            owners: [anvil]
            cx: 110
            cy: 240
            color: Theme.imprint
            opacity: 0.85
        }
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(165, 55)
        radius: 18
    }
}

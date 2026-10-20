import QtQuick
import QtQuick.Window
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
    property bool switchOn: false
    property bool oilcanTipped: false
    readonly property color lampColor: Theme.amber
    readonly property color spoolColor: Theme.sea
    readonly property color shearsColor: Theme.spark
    readonly property color viseColor: Theme.sea
    readonly property color toolsColor: Theme.brass
    readonly property color threadColor: Theme.brass
    readonly property vector2d lampSpot: Qt.vector2d(-92, 232)
    readonly property vector2d lampGoalSpot: Qt.vector2d(-92, 304)
    readonly property vector2d switchSpot: Qt.vector2d(-158, -70)
    readonly property vector2d spoolCentre: Qt.vector2d(-25, 195)
    readonly property vector2d shearsSpot: Qt.vector2d(118, 62)
    readonly property real shearsAngle: 0
    readonly property vector2d viseSpot: Qt.vector2d(70, 168)
    readonly property vector2d toolsSpot: Qt.vector2d(-126, 70)
    readonly property real toolsTilt: 0
    readonly property real toolsGap: 76
    readonly property real toolsLean: 25
    readonly property real toolsSpacing: Math.hypot(toolsLean, toolsGap)
    readonly property real toolsAngle: Math.atan2(toolsGap, toolsLean)
    readonly property real toolsBackDepth: 9
    readonly property real toolsBackHalf: 110
    readonly property var toolNames: ["hammer", "pliers", "screwdriver"]
    readonly property vector2d oilcanSpot: Qt.vector2d(-85, -5)
    readonly property vector2d spoolSpot: Qt.vector2d(-25, 243)
    readonly property vector2d threadStart: Qt.vector2d(-3, 226)
    readonly property vector2d threadEnd: Qt.vector2d(72, 196)
    readonly property vector2d threadTail: Qt.vector2d(135, 165)
    readonly property vector2d wickSpot: Qt.vector2d(70, 228)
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
        tipOilcan()
    }

    function tipOilcan() {
        if (oilcanDone || !lit || !toolsReady)
            return
        Quest.give("oilcan")
        oilcanTip.restart()
        sound("item_get")
        haptic("item_get")
        points(500, oilcanSpot)
        say("f6.tools.done")
    }

    function shearsHit() {
        if (shearsDone || !shearsGoal.ready)
            return
        Quest.set("f6.shears")
        sound("rope_creak")
        haptic("hit")
        points(50, shearsSpot)
        say("f6.shears.done")
    }

    function strikeVise() {
        if (wickDone || !viseGoal.ready)
            return
        Quest.give("wick")
        sound("item_get")
        haptic("item_get")
        points(500, viseSpot)
        say("f6.vise.wick")
    }

    function toolSpot(name) {
        const index = toolNames.indexOf(name)
        return Qt.vector2d(toolsSpot.x + (index - 1) * toolsLean, toolsSpot.y + (index - 1) * toolsGap)
    }

    function toolsBackPoint(side) {
        const along = side * toolsBackHalf
        return Qt.vector2d(toolsSpot.x + along * Math.cos(toolsAngle) - toolsBackDepth * Math.sin(toolsAngle),
                           toolsSpot.y + along * Math.sin(toolsAngle) + toolsBackDepth * Math.cos(toolsAngle))
    }

    function toolDown(index) {
        const name = toolNames[index]
        Quest.set("f6." + name)
        if (name === "hammer") {
            hammerDrop.restart()
            switchDrop.restart()
            lampHit()
        }
        const left = toolNames.filter(tool => !Quest.has("f6." + tool)).length
        if (left === 0) {
            lastFall.tool = name
            lastDrop.restart()
            tipOilcan()
        } else if (name !== "hammer") {
            say("f6.tools.left." + left)
        }
    }

    onQuestHit: function(questId) {
        if (questId === "f6.spool")
            winding()
        else if (questId === "f6.shears")
            shearsHit()
        else if (questId === "f6.vise")
            strikeVise()
    }

    Component.onCompleted: {
        switchOn = hammerDone
        oilcanTipped = oilcanDone
        register("f6.spool", spoolProxy)
        register("f6.lamp", lampProxy)
    }

    SimTimer {
        id: switchDrop
        interval: 400
        onTriggered: workshop.switchOn = true
    }

    SimTimer {
        id: oilcanTip
        interval: 400
        onTriggered: workshop.oilcanTipped = true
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

        function simulateHit() { workshop.lampHit() }
    }

    LightWave {
        id: lampWave
        origin: workshop.lampSpot
        durationMs: 900
        targets: [lampFixture, shears, vise]
    }

    PropArt {
        z: Theme.zArt
        position: Qt.vector2d(0, -150)
        artWidth: 290
        artHeight: 181
        image: "f6_inlay"
        opacity: 0.3
    }

    PropArt {
        id: lampSwitch
        position: workshop.switchSpot
        artWidth: 48
        artHeight: 48
        image: workshop.switchOn ? "f6_switch_on" : "f6_switch_off"
        lightColor: workshop.lampColor
    }

    PropArt {
        id: lampFixture
        position: workshop.lampSpot
        artWidth: 78
        artHeight: 100
        image: workshop.lit ? "f6_lamp_lit" : "f6_lamp_dark"
        lightColor: workshop.lampColor
    }

    Objective {
        id: lampGoal
        step: "f6.lamp"
        at: workshop.lampGoalSpot
        color: workshop.lampColor
        lockText: "f6.lamp.dark"
        onReadyChanged: {
            if (ready && workshop.hammerDone)
                workshop.lampHit()
        }
    }

    Spinner {
        id: spool
        pivotPosition: workshop.spoolCentre
        length: 56
        thickness: 8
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
                color: wound ? Theme.amber : workshop.threadColor
                opacity: wound ? 0.95 : 0.6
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
            color: workshop.spoolDone ? Theme.amber : workshop.threadColor
            opacity: workshop.shearsDone ? 0 : (workshop.spoolDone ? 0.95 : 0.6)
            transformOrigin: Item.Left
            rotation: Math.atan2(dy, dx) * 180 / Math.PI
        }

        Repeater {
            model: [workshop.threadStart, workshop.threadTail]

            Rectangle {
                required property vector2d modelData
                required property int index

                x: modelData.x - width / 2
                y: modelData.y - height / 2
                width: 13
                height: 13
                radius: width / 2
                color: Theme.clear
                border.width: 3
                border.color: workshop.threadColor
                visible: index === 0 || !workshop.shearsDone
            }
        }
    }

    Objective {
        step: "f6.spool"
        at: workshop.spoolSpot
        color: workshop.spoolColor
        arrowSide: -1
        aim: Qt.vector2d(workshop.spoolCentre.x, workshop.spoolCentre.y - 22)
        along: 0.66
    }

    PropInlet {
        id: shears
        position: workshop.shearsSpot
        angle: workshop.shearsAngle
        artWidth: 86
        artHeight: 86
        art: ["f6_shears_open", "f6_shears_cut"]
        stageAt: [1]
        questId: "f6.shears"
        counter: "f6.shears"
        needed: 1
        showLamps: false
        lightColor: workshop.shearsColor
        mouth: Qt.vector2d(0, -24)
        mouthRadius: 21
        parts: [
            { points: [[-43, -40], [-28, -40], [-28, 37], [-43, 37]] },
            { points: [[28, -40], [43, -40], [43, 37], [28, 37]] },
            { points: [[-28, 27], [28, 27], [28, 37], [-28, 37]] }
        ]
        closedParts: [
            { points: [[-28, -40], [28, -40], [28, -27], [-28, -27]] }
        ]
        active: shearsGoal.ready
        ejectVelocity: Qt.vector2d(-190, -260)
        onBlocked: {
            if (!workshop.shearsDone)
                shearsGoal.sayLock()
        }
    }

    Objective {
        id: shearsGoal
        step: "f6.shears"
        color: workshop.shearsColor
        arrowSide: 1
        aim: workshop.shearsSpot
        along: 0.76
        lockText: "f6.shears.lock"
    }

    TableProp {
        id: vise
        position: workshop.viseSpot
        artWidth: 78
        artHeight: 60
        art: ["f6_vise_open", "f6_vise_wick"]
        stageAt: [1]
        parts: [{ points: [[-39, -27], [39, -27], [39, 18], [0, 30], [-39, 18]] }]
        questId: "f6.vise"
        counter: "f6.vise"
        needed: 1
        showLamps: false
        breaks: false
        active: viseGoal.ready
        lightColor: workshop.viseColor
        onBlocked: {
            if (!workshop.wickDone)
                viseGoal.sayLock()
        }
    }

    Objective {
        id: viseGoal
        step: "f6.vise"
        at: workshop.wickSpot
        color: workshop.viseColor
        arrowSide: -1
        aim: workshop.viseSpot
        along: 0.85
        lockText: "f6.vise.lock"
    }

    PropArt {
        id: oilcan
        position: workshop.oilcanSpot
        artWidth: 56
        artHeight: 56
        image: workshop.oilcanTipped ? "f6_oilcan_tipped" : "f6_oilcan"
        lightColor: workshop.toolsColor
    }

    PropArt {
        position: workshop.toolsSpot
        angle: workshop.toolsAngle
        artWidth: 250
        artHeight: 74
        image: "f6_toolboard"
        lightColor: workshop.toolsColor
    }

    Item {
        id: hammerFall

        readonly property vector2d start: workshop.toolSpot("hammer")

        x: start.x - width / 2
        y: start.y - height / 2
        width: 60
        height: 88
        z: Theme.zArt + 2
        visible: hammerDrop.running

        Image {
            anchors.fill: parent
            source: "qrc:/art/f6_tool_hammer_down.svg"
            sourceSize: Qt.size(Math.ceil(width * Theme.tableScale * Screen.devicePixelRatio),
                                Math.ceil(height * Theme.tableScale * Screen.devicePixelRatio))
            smooth: true
            transform: Scale { yScale: -1; origin.y: height / 2 }
        }

        ParallelAnimation {
            id: hammerDrop

            NumberAnimation {
                target: hammerFall
                property: "y"
                from: hammerFall.start.y - hammerFall.height / 2
                to: workshop.switchSpot.y - hammerFall.height / 2
                duration: 400
                easing.type: Easing.InQuad
            }
            NumberAnimation { target: hammerFall; property: "rotation"; from: 0; to: 20; duration: 400 }
        }
    }

    Item {
        id: lastFall

        property string tool: "hammer"
        readonly property vector2d start: workshop.toolSpot(tool)

        x: start.x - width / 2
        y: start.y - height / 2
        width: 60
        height: 88
        z: Theme.zArt + 2
        visible: lastDrop.running

        Image {
            anchors.fill: parent
            source: "qrc:/art/f6_tool_" + lastFall.tool + "_down.svg"
            sourceSize: Qt.size(Math.ceil(width * Theme.tableScale * Screen.devicePixelRatio),
                                Math.ceil(height * Theme.tableScale * Screen.devicePixelRatio))
            smooth: true
            transform: Scale { yScale: -1; origin.y: height / 2 }
        }

        ParallelAnimation {
            id: lastDrop

            NumberAnimation {
                target: lastFall
                property: "x"
                from: lastFall.start.x - lastFall.width / 2
                to: workshop.oilcanSpot.x - lastFall.width / 2
                duration: 400
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: lastFall
                property: "y"
                from: lastFall.start.y - lastFall.height / 2
                to: workshop.oilcanSpot.y - lastFall.height / 2
                duration: 400
                easing.type: Easing.InQuad
            }
            NumberAnimation { target: lastFall; property: "rotation"; from: 0; to: -30; duration: 400 }
        }
    }

    TargetBank {
        id: toolBank

        position: workshop.toolsSpot
        angle: workshop.toolsAngle
        spacing: workshop.toolsSpacing
        symbols: workshop.toolNames
        persistPrefix: "f6.tool"
        questPrefix: "f6.tool"
        inserts: false
        drawTargets: false
        targetWidth: 50
        targetHeight: 10
        score: 20
        soundName: "metal_ding"
        onTargetDown: index => workshop.toolDown(index)
    }

    Wall {
        positionA: workshop.toolsBackPoint(-1)
        positionB: workshop.toolsBackPoint(1)
        painted: false
    }

    Repeater {
        model: workshop.toolNames

        Item {
            id: slot

            required property string modelData
            required property int index
            readonly property vector2d spot: workshop.toolSpot(modelData)
            readonly property bool down: {
                Quest.revision
                return Quest.has(toolBank.flagOf(index))
            }
            readonly property bool taken: {
                Quest.revision
                return Quest.has("f6." + modelData)
            }

            PropArt {
                position: slot.spot
                angle: workshop.toolsTilt
                artWidth: 60
                artHeight: 88
                image: slot.down ? "f6_tool_" + slot.modelData + "_down" : "f6_tool_" + slot.modelData
                lightColor: workshop.toolsColor
            }

            Objective {
                step: "f6." + slot.modelData
                at: Qt.vector2d(slot.spot.x + 62, slot.spot.y)
                shown: !slot.taken
                color: workshop.toolsColor
            }
        }
    }

    ShotArrow {
        flipperSide: -1
        to: workshop.toolsSpot
        along: 0.76
        tint: workshop.toolsColor
        wanted: (workshop.lit || lampGoal.ready) && !workshop.toolsReady
    }

    Bumper {
        id: anvil
        position: Qt.vector2d(115, 244)
        radius: 24
        soft: false
        score: 10
        capped: false
        color: "transparent"
        rimColor: "transparent"
        soundName: "metal_ding"
    }

    PropArt {
        position: anvil.position
        artWidth: 70
        artHeight: 50
        image: "f6_anvil"
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(165, 55)
        radius: 18
    }
}

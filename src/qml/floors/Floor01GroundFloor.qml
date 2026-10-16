import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."
import "../kit/kit.js" as Kit

Floor {
    id: ground

    index: 1
    lampPosition: Qt.point(0, 190)

    readonly property int crateNeeded: 3
    readonly property int crateHits: {
        Quest.revision
        return Quest.count("f1.crate")
    }
    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
    readonly property bool hasKey: {
        Quest.revision
        return Quest.has("item.key")
    }
    readonly property color lampColor: Theme.amber
    readonly property color barrelColor: Theme.spark
    readonly property color crateColor: Theme.warn
    readonly property vector2d crateCentre: Qt.vector2d(105, -15)
    readonly property real crateRadius: 36
    readonly property var plankAngles: [270, 150, 30]
    readonly property var laneGuides: [-60, -20, 20, 60]
    readonly property var missions: [crateMission, barrelMission]
    readonly property int lockRepeatMs: 20000
    readonly property alias skillShot: skill
    property var lockSaid: ({})
    property var planksLit: [false, false, false]

    signal skillShotMade()

    component ShotArrow: Insert {
        property color tint: Theme.amber
        property bool wanted: false
        symbol: "chevron"
        size: 26
        paintColor: tint
        lightColor: tint
        insertState: wanted ? "ready" : "off"
    }

    component RubberPost: Body {
        type: Body.Static
        fixtures: [
            Fixture {
                restitution: 0.6
                shape: CircleShape {
                    radius: 5
                    fillColor: Theme.iron
                    strokeColor: Theme.paint
                    strokeWidth: 1
                }
            }
        ]
    }

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

    function plankPosition(index) {
        const a = plankAngles[index] * Math.PI / 180
        return Qt.vector2d(crateCentre.x + crateRadius * Math.cos(a), crateCentre.y + crateRadius * Math.sin(a))
    }

    function hitPlank(index) {
        reportHit("f1.crate")
        if (hasMatches || planksLit[index])
            return
        const next = planksLit.slice()
        next[index] = true
        planksLit = next
        Quest.set("f1.planks." + index)
        reportHit("f1.plank." + index)
        openCrate()
    }

    function openCrate() {
        const now = Quest.add("f1.crate", 1, crateNeeded)
        if (now < crateNeeded) {
            if (now === 1)
                sayLock("f1.hint.crate")
            return
        }
        Quest.give("matches")
        sound("item_get")
        haptic("item_get")
        points(1500, crateCentre)
        say("item.matches")
    }

    function checkBarrels() {
        if (barrelsLeft.allDown && barrelsRight.allDown)
            giveKey()
    }

    function giveKey() {
        if (hasKey)
            return
        Quest.give("key")
        sound("item_get")
        haptic("item_get")
        points(2500, Qt.vector2d(0, 115))
        say("item.key")
    }

    function restoreMissions() {
        const lit = []
        let count = 0
        for (let i = 0; i < plankAngles.length; ++i) {
            lit.push(hasMatches || Quest.has("f1.planks." + i))
            if (lit[i])
                count += 1
        }
        for (let i = 0; i < plankAngles.length && count < Math.min(crateHits, crateNeeded); ++i) {
            if (!lit[i]) {
                lit[i] = true
                count += 1
            }
        }
        planksLit = lit
        const boards = []
        const plankIds = []
        for (let i = 0; i < lit.length; ++i) {
            planks.itemAt(i).target.lit = lit[i]
            boards.push(planks.itemAt(i).mark)
            if (lit[i])
                plankIds.push("f1.plank." + i)
        }
        crateMission.elements = boards
        crateMission.restore(plankIds)
        const cells = []
        const barrelIds = []
        for (const bank of [barrelsLeft, barrelsRight]) {
            for (let i = 0; i < bank.count; ++i) {
                if (hasKey || bank.isDown(i))
                    barrelIds.push(bank.questOf(i))
            }
        }
        for (let i = 0; i < barrelMarks.count; ++i)
            cells.push(barrelMarks.itemAt(i))
        barrelMission.elements = cells
        barrelMission.restore(hasKey ? barrelMission.memberIds : barrelIds)
    }

    Component.onCompleted: {
        register("f1.crate", crateProxy)
        restoreMissions()
    }

    onQuestHit: function(questId) {
        if (questId !== "f1.lamp" || lit)
            return
        if (!hasMatches) {
            sayLock("f1.hint.crate")
            return
        }
        Quest.lightFloor(1)
        sound("match_strike")
        sound("flame_whoosh")
        sound("light_on")
        haptic("light_on")
        points(2000, Qt.vector2d(lampPosition.x, lampPosition.y))
    }

    QtObject {
        id: crateProxy

        function simulateHit() {
            const free = ground.planksLit.indexOf(false)
            ground.hitPlank(free < 0 ? 0 : free)
        }
    }

    Connections {
        target: ground.frame.plunger
        ignoreUnknownSignals: true

        function onLaunched() { skill.arm() }
    }

    SkillShot {
        id: skill
        position: Qt.vector2d(0, 392)
        onMade: {
            ground.points(1000, position)
            ground.say("reward.skillshot")
            ground.sound("chime_chord")
            ground.haptic("item_get")
            if (typeof ground.frame.chargeKickback === "function")
                ground.frame.chargeKickback()
            ground.skillShotMade()
        }
    }

    Repeater {
        model: ground.laneGuides

        Item {
            id: guide

            required property real modelData

            Wall {
                positionA: Qt.vector2d(guide.modelData, 374)
                positionB: Qt.vector2d(guide.modelData, 405)
            }

            RubberPost {
                position: Qt.vector2d(guide.modelData, 374)
            }
        }
    }

    Repeater {
        model: [Qt.vector2d(-45, 325), Qt.vector2d(45, 325), Qt.vector2d(0, 280)]

        Bumper {
            required property vector2d modelData
            position: modelData
            radius: 20
            soundName: "wood_knock"
        }
    }

    KickoutHole {
        id: lampHole
        position: Qt.vector2d(ground.lampPosition.x, ground.lampPosition.y)
        radius: 20
        questId: "f1.lamp"
        holdWhile: Narrator.beatActive
        ejectVelocity: Qt.vector2d(-60, -320)
    }

    Insert {
        symbol: "storm_lantern"
        size: 64
        cx: ground.lampPosition.x
        cy: ground.lampPosition.y
        paintColor: ground.lampColor
        lightColor: ground.lampColor
        insertState: ground.lit ? "lit" : (ground.hasMatches ? "ready" : "off")
    }

    ShotArrow {
        cx: 0
        cy: -5
        tint: ground.lampColor
        wanted: ground.hasMatches && !ground.lit
    }

    ShotArrow {
        cx: -172
        cy: 40
        rotation: -8
        tint: ground.lampColor
        wanted: ground.lit
    }

    TargetBank {
        id: barrelsLeft
        position: Qt.vector2d(-70, 112)
        angle: 0.75
        spacing: 34
        letters: "BEC"
        questPrefix: "f1.barrel"
        persistPrefix: "f1.barrels"
        symbolSize: 16
        symbolOffset: -18
        lightColor: ground.barrelColor
        paintColor: ground.barrelColor
        onCompleted: ground.checkBarrels()
    }

    TargetBank {
        id: barrelsRight
        position: Qt.vector2d(70, 112)
        angle: -0.75
        spacing: 34
        letters: "ZKA"
        questPrefix: "f1.barrel"
        persistPrefix: "f1.barrels"
        symbolSize: 16
        symbolOffset: -18
        lightColor: ground.barrelColor
        paintColor: ground.barrelColor
        onCompleted: ground.checkBarrels()
    }

    Repeater {
        id: barrelMarks
        model: barrelsLeft.count + barrelsRight.count

        Item {
            required property int index
            readonly property var bank: index < barrelsLeft.count ? barrelsLeft : barrelsRight
            readonly property int cell: index < barrelsLeft.count ? index : index - barrelsLeft.count
            readonly property vector2d at: bank.position.plus(Kit.rotate((cell - (bank.count - 1) / 2) * bank.spacing, 0, bank.angle))
            x: at.x
            y: at.y
        }
    }

    Mission {
        id: barrelMission
        memberIds: ["f1.barrel.B", "f1.barrel.E", "f1.barrel.C", "f1.barrel.Z", "f1.barrel.K", "f1.barrel.A"]
        mode: "all"
        symbol: "barrel"
        insertSize: 28
        lightColor: ground.barrelColor
        paintColor: ground.barrelColor
        showOff: true
    }

    Repeater {
        model: [-1, 1]

        Item {
            id: legEnd

            required property int modelData

            RubberPost {
                position: Qt.vector2d(legEnd.modelData * 112, 71)
            }

            ShotArrow {
                cx: legEnd.modelData * 27
                cy: -60
                rotation: legEnd.modelData * 30
                tint: ground.barrelColor
                wanted: !ground.hasKey
            }
        }
    }

    Repeater {
        id: planks
        model: ground.plankAngles.length

        Item {
            id: plank

            required property int index
            readonly property real radial: ground.plankAngles[index] * Math.PI / 180
            readonly property alias target: board
            readonly property alias mark: mark

            Item {
                id: mark
                x: board.position.x
                y: board.position.y
            }

            StandupTarget {
                id: board
                position: ground.plankPosition(plank.index)
                angle: plank.radial + Math.PI / 2
                targetWidth: 30
                soundName: "wood_knock"
                lightColor: ground.crateColor
                latchLight: true
                onStruck: ground.hitPlank(plank.index)
            }
        }
    }

    Mission {
        id: crateMission
        memberIds: ["f1.plank.0", "f1.plank.1", "f1.plank.2"]
        mode: "all"
        symbol: "crate"
        insertSize: 56
        lightColor: ground.crateColor
        paintColor: ground.crateColor
        showOff: true
    }

    ShotArrow {
        cx: 75
        cy: -115
        rotation: 25
        tint: ground.crateColor
        wanted: !ground.hasMatches
    }

    Spinner {
        pivotPosition: Qt.vector2d(160, 150)
        length: 40
        soundName: "wood_creak"
    }
}

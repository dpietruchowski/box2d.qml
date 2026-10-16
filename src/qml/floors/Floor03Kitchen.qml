import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: kitchen

    index: 3
    lampPosition: Qt.point(160, 60)

    readonly property int woodNeeded: 12
    readonly property int wood: {
        Quest.revision
        return Quest.count("f3.firewood")
    }
    readonly property bool woodFull: wood >= woodNeeded
    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
    readonly property bool mugSeen: {
        Quest.revision
        return Quest.has("f3.mug")
    }
    readonly property bool catFound: {
        Quest.revision
        return Quest.has("f3.cat")
    }
    readonly property int lockRepeatMs: 20000
    readonly property alias catSpot: cat
    property var lockSaid: ({})
    property double kettleSaid: 0

    signal kettleWhistled()

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

    function addWood() {
        if (woodFull)
            return
        const now = Quest.add("f3.firewood", 1, woodNeeded)
        Narrator.meter(qsTr("DREWNO"), now, woodNeeded)
        if (now >= woodNeeded) {
            sound("chime_up")
            haptic("item_get")
        }
    }

    onQuestHit: function(questId) {
        if (questId === "f3.pots") {
            addWood()
        } else if (questId === "f3.stove") {
            if (lit)
                return
            if (!woodFull) {
                sayLock("f3.hint.pots")
                return
            }
            if (!hasMatches)
                return
            Quest.lightFloor(3)
            sound("match_strike")
            sound("flame_whoosh")
            sound("light_on")
            haptic("light_on")
            points(2000, Qt.vector2d(lampPosition.x, lampPosition.y))
        } else if (questId === "f3.mug") {
            if (mugSeen)
                return
            Quest.set("f3.mug")
            say("f3.mug")
        } else if (questId === "f3.kettle") {
            if (!lit)
                return
            sound("kettle_whistle")
            haptic("item_get")
            const now = Date.now()
            if (now - kettleSaid > 4000) {
                kettleSaid = now
                say("f3.kettle")
            }
            kettleWhistled()
        } else if (questId === "f3.cat") {
            if (!lit)
                return
            sound("purr")
            haptic("purr")
            if (catFound)
                return
            Quest.set("f3.cat")
            say("f3.cat")
        }
    }

    KickoutHole {
        position: Qt.vector2d(kitchen.lampPosition.x, kitchen.lampPosition.y)
        radius: 20
        questId: "f3.stove"
        symbol: "stove"
        insertSize: 60
        insertState: kitchen.lit ? "lit" : (kitchen.woodFull && kitchen.hasMatches ? "ready" : "off")
        holdWhile: Narrator.blocking
        ejectVelocity: Qt.vector2d(-220, -280)
    }

    KickoutHole {
        position: Qt.vector2d(100, 200)
        radius: 17
        questId: "f3.kettle"
        active: kitchen.lit
        soundName: "bell_small"
        holdWhile: Narrator.blocking
        ejectVelocity: Qt.vector2d(-240, -220)
    }

    KickoutHole {
        position: Qt.vector2d(-30, 260)
        radius: 17
        questId: "f3.cat"
        symbol: "cat"
        insertSize: 50
        active: kitchen.lit
        insertState: kitchen.catFound ? "done" : (kitchen.lit ? "ready" : "off")
        soundName: "purr"
        holdWhile: Narrator.blocking
        ejectVelocity: Qt.vector2d(160, -300)
    }

    StandupTarget {
        position: Qt.vector2d(-110, 200)
        angle: 0.4
        questId: "f3.mug"
        symbol: "mug"
        insertSize: 46
        insertState: kitchen.mugSeen ? "done" : "ready"
        soundName: "bell_small"
    }

    Repeater {
        model: [Qt.vector2d(200, 210), Qt.vector2d(200, 245), Qt.vector2d(200, 280)]

        StandupTarget {
            required property vector2d modelData
            position: modelData
            angle: Math.PI / 2
            targetWidth: 30
            soundName: "wood_knock"
        }
    }

    Repeater {
        id: pots
        model: [Qt.vector2d(-60, 20), Qt.vector2d(55, 0), Qt.vector2d(0, 105)]

        Bumper {
            required property vector2d modelData
            position: modelData
            radius: 22
            questId: "f3.pots"
            soundName: "metal_ding"
        }
    }

    Insert {
        symbol: "pot"
        size: 60
        cx: -2.5
        cy: 52.5
        insertState: kitchen.woodFull ? "done" : "ready"
    }

    Repeater {
        model: [50, 95, 140]

        Rollover {
            required property real modelData
            position: Qt.vector2d(modelData, 395)
            latch: false
        }
    }

    Spinner {
        pivotPosition: Qt.vector2d(185, 150)
        length: 40
        soundName: "metal_ding"
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(165, 310)
    }
}

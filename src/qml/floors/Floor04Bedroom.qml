import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: bedroom

    index: 4
    lampPosition: Qt.point(-95, 70)

    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
    readonly property bool hasKey: {
        Quest.revision
        return Quest.has("item.key")
    }
    readonly property bool boxOpen: {
        Quest.revision
        return Quest.has("f4.box")
    }
    readonly property int photosSeen: {
        Quest.revision
        let n = 0
        for (let i = 1; i <= 4; ++i)
            if (Quest.has("f4.photo" + i))
                n += 1
        return n
    }
    readonly property var photoSpots: [
        Qt.vector2d(-130, -70), Qt.vector2d(-45, -95), Qt.vector2d(40, -95), Qt.vector2d(125, -70)
    ]
    readonly property int lockRepeatMs: 20000
    property var lockSaid: ({})
    readonly property alias catSpot: cat

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

    onQuestHit: function(questId) {
        if (questId === "f4.lamp") {
            if (lit || !hasMatches)
                return
            Quest.lightFloor(4)
            sound("match_strike")
            sound("light_on")
            haptic("light_on")
            points(2000, Qt.vector2d(lampPosition.x, lampPosition.y))
        } else if (questId === "f4.box") {
            if (boxOpen || !lit)
                return
            if (!hasKey) {
                sayLock("f4.lock.key")
                return
            }
            Quest.use("key")
            Quest.give("logbook")
            sound("lock_rattle")
            haptic("item_get")
            points(1500, Qt.vector2d(boxHole.position.x, boxHole.position.y))
        } else if (questId.startsWith("f4.photo")) {
            if (Quest.has(questId))
                return
            Quest.set(questId)
            sound("bell_small")
            haptic("hit")
            points(300, Qt.vector2d(0, -80))
            say(questId)
            if (photosSeen >= 4)
                sound("chime_up")
        } else if (questId === "f4.alarm") {
            haptic("hit")
        }
    }

    Item {
        x: -20
        y: 300

        Decal {
            symbol: "bed"
            size: 220
            cx: 0
            cy: 0
            color: Theme.brass
            opacity: bedroom.lit ? 0.3 : 0.15
        }
    }

    KickoutHole {
        id: lampHole
        position: Qt.vector2d(bedroom.lampPosition.x, bedroom.lampPosition.y)
        radius: 22
        questId: "f4.lamp"
        symbol: "bedside_lamp"
        insertSize: 50
        insertState: bedroom.lit ? "lit" : (bedroom.hasMatches ? "ready" : "off")
        holdWhile: Narrator.blocking
        ejectVelocity: Qt.vector2d(200, -240)
    }

    KickoutHole {
        id: boxHole
        position: Qt.vector2d(120, 30)
        radius: 20
        questId: "f4.box"
        symbol: "lockbox"
        insertSize: 50
        active: bedroom.lit
        insertState: bedroom.boxOpen ? "done" : (bedroom.hasKey ? "ready" : "off")
        holdWhile: Narrator.blocking
        ejectVelocity: Qt.vector2d(-200, -260)
    }

    Repeater {
        model: bedroom.photoSpots

        StandupTarget {
            required property int index
            required property vector2d modelData
            position: modelData
            angle: 0
            questId: "f4.photo" + (index + 1)
            symbol: "frame"
            insertSize: 40
            insertState: Quest.revision && Quest.has(questId) ? "done" : "ready"
            soundName: "bell_small"
        }
    }

    Bumper {
        position: Qt.vector2d(-95, 300)
        radius: 22
        soundName: "wood_creak"
    }

    Bumper {
        position: Qt.vector2d(45, 300)
        radius: 22
        soundName: "wood_creak"
    }

    Spinner {
        pivotPosition: Qt.vector2d(-190, -10)
        length: 40
        questId: "f4.alarm"
        soundName: "clock_ring"
        score: 20
    }

    Decal {
        symbol: "alarm_clock"
        size: 44
        cx: -190
        cy: -10
        color: Theme.imprint
        opacity: 0.4
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(165, 230)
    }
}

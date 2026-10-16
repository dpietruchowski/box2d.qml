import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: gallery

    index: 9
    lampPosition: Qt.point(120, 210)

    readonly property bool roped: {
        Quest.revision
        return Quest.has("f9.rope")
    }
    readonly property bool hasRope: {
        Quest.revision
        return Quest.has("item.rope")
    }
    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
    readonly property int panesClean: {
        Quest.revision
        let n = 0
        for (let i = 1; i <= 6; ++i)
            if (Quest.has("f9.pane" + i))
                n += 1
        return n
    }
    readonly property var paneSpots: [
        Qt.vector2d(-60, 366), Qt.vector2d(0, 370), Qt.vector2d(60, 366),
        Qt.vector2d(-40, 290), Qt.vector2d(20, 296), Qt.vector2d(80, 290)
    ]
    readonly property var smallFlipper: ({ name: "small", side: -1, pivot: Qt.vector2d(205, 30), length: 55,
                                           lower: -0.5, upper: 0.5 })
    readonly property var extraFlippers: [smallFlipper]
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
        if (questId === "f9.rope") {
            if (roped)
                return
            if (hasRope) {
                Quest.set("f9.rope")
                Quest.use("rope")
                sound("rope_creak")
                haptic("item_get")
                say("f9.roped")
            } else {
                sayLock("f9.lock.rope")
            }
        } else if (questId === "f9.lamp") {
            if (lit || !roped || !hasMatches) {
                if (!roped)
                    sayLock("f9.lock.rope")
                return
            }
            Quest.lightFloor(9)
            sound("match_strike")
            sound("light_on")
            haptic("light_on")
            points(2000, Qt.vector2d(lampPosition.x, lampPosition.y))
        } else if (questId.startsWith("f9.pane")) {
            if (Quest.has(questId))
                return
            Quest.set(questId)
            sound("glass_wipe")
            haptic("hit")
            points(400, Qt.vector2d(0, 330))
            if (panesClean >= 6) {
                sound("chime_up")
                say("f9.panes")
            }
        }
    }

    StandupTarget {
        position: Qt.vector2d(120, 140)
        angle: 0.3
        questId: "f9.lamp"
        symbol: "storm_lantern"
        insertSize: 46
        insertState: gallery.lit ? "lit" : (gallery.roped && gallery.hasMatches ? "ready" : "off")
    }

    KickoutHole {
        position: Qt.vector2d(-125, 60)
        radius: 18
        questId: "f9.rope"
        symbol: "carabiner"
        insertSize: 50
        insertState: gallery.roped ? "done" : (gallery.hasRope ? "ready" : "off")
        holdWhile: Narrator.blocking
        ejectVelocity: Qt.vector2d(230, -240)
    }

    Repeater {
        model: gallery.paneSpots

        Item {
            id: pane

            required property int index
            required property vector2d modelData
            readonly property string questId: "f9.pane" + (index + 1)
            readonly property bool clean: {
                Quest.revision
                return Quest.has(questId)
            }

            function simulateHit() {
                if (drop.down)
                    return
                drop.down = true
                gallery.reportHit(questId)
            }

            Component.onCompleted: gallery.register(questId, pane)

            DropTarget {
                id: drop
                position: pane.modelData
                angle: -pane.modelData.x / 200
                targetWidth: 34
                targetHeight: 8
                score: 300
                down: pane.clean
                minHitSpeed: gallery.roped ? 90 : 1e9
                onKnockedDown: gallery.reportHit(pane.questId)
            }
        }
    }

    Insert {
        symbol: "pane"
        size: 56
        cx: 10
        cy: 330
        insertState: gallery.panesClean >= 6 ? "done" : (gallery.roped ? "ready" : "off")
    }

    Repeater {
        model: [Qt.vector2d(-90, 160), Qt.vector2d(25, 200), Qt.vector2d(5, 65)]

        Bumper {
            required property vector2d modelData
            position: modelData
            radius: 22
            soundName: "rain_iron"
        }
    }

    Repeater {
        model: [70, 110, 150]

        Rollover {
            required property real modelData
            position: Qt.vector2d(modelData, 405)
            latch: false
        }
    }

    Spinner {
        pivotPosition: Qt.vector2d(-185, 200)
        length: 40
        soundName: "rain_iron"
    }

    Flipper {
        side: gallery.smallFlipper.side
        pivotPosition: gallery.smallFlipper.pivot
        flipperLength: gallery.smallFlipper.length
        flipperHeight: 12
        lowerAngle: gallery.smallFlipper.lower
        upperAngle: gallery.smallFlipper.upper
        motorSpeed: gallery.frame.rightActive ? -30 : 15
    }

    Wall {
        positionA: Qt.vector2d(220, 75)
        positionB: Qt.vector2d(200, 44)
    }

    WindGust {
        enabled: gallery.active
        minMs: 8000
        maxMs: 14000
        strength: gallery.roped ? 750 : 1300
        indicator: Qt.vector2d(0, -60)
        onWarning: gallery.sayLock("f9.gust")
    }

    LightningFlash {
        enabled: gallery.active
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(-190, 300)
    }
}

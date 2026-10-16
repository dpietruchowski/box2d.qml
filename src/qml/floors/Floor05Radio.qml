import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: radio

    index: 5
    lampPosition: Qt.point(-60, 120)

    readonly property bool hasMatches: {
        Quest.revision
        return Quest.has("item.matches")
    }
    readonly property bool waveCaught: {
        Quest.revision
        return Quest.has("f5.wave")
    }
    readonly property bool headphonesDone: {
        Quest.revision
        return Quest.has("f5.headphones")
    }
    readonly property bool telegraphDone: {
        Quest.revision
        return Quest.has("f5.telegraph")
    }
    readonly property int lockRepeatMs: 20000
    readonly property var smallFlipper: ({ name: "small", side: -1, pivot: Qt.vector2d(205, 30), length: 55,
                                           lower: -0.5, upper: 0.5 })
    readonly property var extraFlippers: [smallFlipper]
    readonly property alias catSpot: cat
    readonly property var telegraphPositions: [Qt.vector2d(100, 250), Qt.vector2d(145, 285), Qt.vector2d(100, 330)]
    property var lockSaid: ({})

    function sayLock(textId) {
        const now = Date.now()
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }

    function catchWave() {
        if (waveCaught)
            return
        Quest.set("f5.wave")
        sound("chime_up")
        haptic("item_get")
        points(1500, Qt.vector2d(0, 60))
    }

    onQuestHit: function(questId) {
        if (questId === "f5.lamp") {
            if (lit)
                return
            if (hasMatches) {
                Quest.lightFloor(5)
                sound("match_strike")
                sound("light_on")
                haptic("light_on")
                points(2000, Qt.vector2d(lampPosition.x, lampPosition.y))
            } else {
                sayLock("f5.lock.lamp")
            }
        } else if (questId === "f5.knob") {
            if (lit && !waveCaught)
                dial.spin()
        } else if (questId === "f5.headphones") {
            if (!waveCaught || headphonesDone)
                return
            Quest.set("f5.headphones")
            haptic("item_get")
            Narrator.cutscene("radio", "f5.headphones")
        } else if (questId.startsWith("f5.tg.")) {
            reportHit("f5.telegraph")
        }
    }

    Component.onCompleted: {
        register("f5.knob", knobProxy)
        register("f5.telegraph", telegraphProxy)
    }

    QtObject {
        id: knobProxy

        function simulateHit() { radio.catchWave() }
    }

    QtObject {
        id: telegraphProxy

        function simulateHit() {
            for (const index of telegraph.pattern)
                telegraph.hit(index)
        }
    }

    Decal {
        symbol: "fresnel_lens"
        size: 120
        cx: radio.lampPosition.x
        cy: radio.lampPosition.y
        color: radio.lit ? Theme.amber : Theme.imprint
        opacity: radio.lit ? 0.45 : 0.3
    }

    Decal {
        symbol: "spark_cable"
        size: 60
        cx: -190
        cy: 200
        color: Theme.imprint
        opacity: 0.3
    }

    StandupTarget {
        position: Qt.vector2d(-120, 230)
        angle: 0.4
        questId: "f5.lamp"
        symbol: "desk_lamp"
        insertSize: 46
        insertState: radio.lit ? "lit" : (radio.hasMatches ? "ready" : "off")
    }

    Spinner {
        pivotPosition: Qt.vector2d(30, 230)
        length: 46
        questId: "f5.knob"
    }

    Insert {
        symbol: "tuning_knob"
        size: 40
        cx: 30
        cy: 270
        insertState: radio.waveCaught ? "done" : (radio.lit ? "ready" : "off")
    }

    Item {
        x: 0
        y: 60

        TuningDial {
            id: dial
            x: -24
            y: -24
            onTuned: radio.catchWave()
        }
    }

    KickoutHole {
        position: Qt.vector2d(-130, 40)
        radius: 18
        questId: "f5.headphones"
        symbol: "headphones"
        insertSize: 50
        insertState: radio.headphonesDone ? "done" : (radio.waveCaught ? "ready" : "off")
        holdWhile: Narrator.blocking
        ejectVelocity: Qt.vector2d(190, -240)
    }

    SequenceTargets {
        id: telegraph

        positions: radio.telegraphPositions
        symbols: ["spark", "spark", "spark"]
        pattern: [0, 2, 1]
        questPrefix: "f5.tg"

        onCompleted: {
            if (radio.lit) {
                Quest.set("f5.telegraph")
                radio.points(1000, Qt.vector2d(60, 300))
                radio.say("f5.telegraph")
            } else {
                telegraph.reset()
            }
        }
    }

    Bumper {
        position: Qt.vector2d(-60, 150)
        radius: 22
        soundName: "wood_knock"
    }

    Bumper {
        position: Qt.vector2d(70, 130)
        radius: 22
        soundName: "wood_knock"
    }

    Flipper {
        side: radio.smallFlipper.side
        pivotPosition: radio.smallFlipper.pivot
        flipperLength: radio.smallFlipper.length
        flipperHeight: 12
        lowerAngle: radio.smallFlipper.lower
        upperAngle: radio.smallFlipper.upper
        motorSpeed: radio.frame.rightActive ? -30 : 15
    }

    Wall {
        positionA: Qt.vector2d(220, 75)
        positionB: Qt.vector2d(200, 44)
    }

    CatSpot {
        id: cat
        position: Qt.vector2d(-190, 300)
    }
}

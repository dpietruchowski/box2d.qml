import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: bedroom

    index: 4
    lampPosition: Qt.point(100, 128)

    readonly property bool hasKey: {
        Quest.revision
        return Quest.has("item.key")
    }
    readonly property bool hasLogbook: {
        Quest.revision
        return Quest.has("item.logbook")
    }
    readonly property bool boxOpen: {
        Quest.revision
        return Quest.has("f4.box")
    }
    readonly property color lampColor: Theme.amber
    readonly property color chestColor: Theme.brass
    readonly property color photoColor: Theme.sea
    readonly property vector2d lampSpot: Qt.vector2d(100, 128)
    readonly property vector2d cordEntry: Qt.vector2d(100, -8)
    readonly property vector2d cordExit: Qt.vector2d(100, 58)
    readonly property real cordHalf: 34
    readonly property vector2d chestSpot: Qt.vector2d(-132, 100)
    readonly property vector2d logbookSpot: Qt.vector2d(-52, 148)
    readonly property real photoTilt: 0
    readonly property var photoSpots: [Qt.vector2d(-151.5, 269), Qt.vector2d(-82.5, 269),
                                       Qt.vector2d(-14, 269), Qt.vector2d(55, 269)]
    readonly property vector2d photoCentre: Qt.vector2d(-48.25, 269)
    readonly property int photoCount: {
        Quest.revision
        return photosCount()
    }
    readonly property bool photosDone: photoCount >= 4
    readonly property vector2d cordTop: Qt.vector2d(118, 98)
    readonly property vector2d cordBottom: Qt.vector2d(105, 6)
    readonly property real cordLength: Math.hypot(cordBottom.x - cordTop.x, cordBottom.y - cordTop.y)
    readonly property real cordAngle: Math.atan2(cordBottom.y - cordTop.y, cordBottom.x - cordTop.x) * 180 / Math.PI
    readonly property vector2d cordTip: Qt.vector2d(cordBottom.x + cordTug * Math.cos(cordAngle * Math.PI / 180),
                                                    cordBottom.y + cordTug * Math.sin(cordAngle * Math.PI / 180))
    property real cordTug: 0

    function photosCount() {
        let n = 0
        for (let i = 1; i <= 4; ++i)
            if (Quest.has("f4.photo" + i))
                n += 1
        return n
    }

    function lampHit() {
        if (lit)
            return
        if (!lampGoal.ready) {
            lampGoal.sayLock()
            return
        }
        Quest.lightFloor(4)
        sound("match_strike")
        sound("chime_chord")
        sound("light_on")
        haptic("light_on")
        lampWave.play()
        points(500, lampSpot)
        say("f4.lamp.lit")
    }

    function chestHit() {
        if (boxOpen)
            return
        if (!chestGoal.ready) {
            chestGoal.sayLock()
            return
        }
        Quest.use("key")
        Quest.set("f4.box")
        sound("chime_chord")
        haptic("hit")
        points(200, chestSpot)
    }

    function logbookPicked() {
        Quest.give("logbook")
        sound("item_get")
        haptic("item_get")
        points(500, logbookSpot)
        say("f4.box.open")
    }

    function photoStep(step) {
        const questId = "f4.photo" + step
        if (Quest.has(questId))
            return
        Quest.set(questId)
        sound("bell_small")
        haptic("hit")
        points(50, photoCentre)
        say(questId)
        if (photosCount() >= 4) {
            sound("chime_chord")
            haptic("item_get")
            points(500, photoCentre)
            rewardWave.targets = [0, 1, 2, 3].map(i => photoRow.itemAt(i))
            rewardWave.play()
            say("f4.photos.all")
        }
    }

    function photoWrong() {
        sound("bump")
        haptic("hit")
        say("f4.photo.wrong")
    }

    onQuestHit: function(questId) {
        if (questId === "f4.lamp") {
            cordTugAnimation.restart()
            lampHit()
        } else if (questId === "f4.box")
            chestHit()
    }

    PropArt {
        z: Theme.zArt
        position: Qt.vector2d(0, -150)
        artWidth: 290
        artHeight: 181
        image: "f4_inlay"
        opacity: 0.275
    }

    Repeater {
        model: [-1, 1]

        Wall {
            required property int modelData
            positionA: Qt.vector2d(bedroom.cordEntry.x + modelData * bedroom.cordHalf, bedroom.cordEntry.y - 10)
            positionB: Qt.vector2d(bedroom.cordEntry.x + modelData * bedroom.cordHalf, bedroom.cordExit.y + 8)
            fillColor: Theme.wood
        }
    }

    Wall {
        positionA: Qt.vector2d(bedroom.cordEntry.x - bedroom.cordHalf, bedroom.cordEntry.y - 10)
        positionB: Qt.vector2d(bedroom.cordEntry.x - bedroom.cordHalf - 28, bedroom.cordEntry.y - 22)
        fillColor: Theme.wood
    }

    LoopLane {
        id: lampCord
        entry: bedroom.cordEntry
        exit: bedroom.cordExit
        sensorRadius: 26
        passMs: 1500
        windowMs: 0
        needed: 1
        questId: "f4.lamp"
        soundName: "wood_creak"
        score: 0
        showMarks: false
    }

    Item {
        z: Theme.zArt + 1

        Rectangle {
            x: bedroom.cordTop.x
            y: bedroom.cordTop.y - 0.75
            width: bedroom.cordLength + bedroom.cordTug
            height: 1.5
            color: Theme.imprint
            transformOrigin: Item.Left
            rotation: bedroom.cordAngle
        }

        Rectangle {
            x: bedroom.cordTip.x - 5
            y: bedroom.cordTip.y - 10
            width: 10
            height: 10
            radius: 5
            color: Theme.brass
            border.width: 2
            border.color: Theme.wood
        }

        Rectangle {
            x: bedroom.cordTip.x - 3
            y: bedroom.cordTip.y - 15
            width: 6
            height: 5
            radius: 1.5
            color: Theme.brass
            border.width: 1.2
            border.color: Theme.wood
        }

        Repeater {
            model: 3

            Rectangle {
                required property int index

                x: bedroom.cordTip.x - 2.2 + index * 2.2
                y: bedroom.cordTip.y - 22
                width: 1.2
                height: 7
                color: Theme.brass
            }
        }

        Repeater {
            model: [
                Qt.vector2d(bedroom.cordEntry.x - bedroom.cordHalf, bedroom.cordEntry.y - 10),
                Qt.vector2d(bedroom.cordEntry.x + bedroom.cordHalf, bedroom.cordEntry.y - 10),
                Qt.vector2d(bedroom.cordEntry.x - bedroom.cordHalf, bedroom.cordExit.y + 8),
                Qt.vector2d(bedroom.cordEntry.x + bedroom.cordHalf, bedroom.cordExit.y + 8),
                Qt.vector2d(bedroom.cordEntry.x - bedroom.cordHalf - 28, bedroom.cordEntry.y - 22)
            ]

            PostDot {
                required property vector2d modelData

                x: modelData.x - radius
                y: modelData.y - radius
                radius: 4.5
            }
        }
    }

    SequentialAnimation {
        id: cordTugAnimation
        NumberAnimation { target: bedroom; property: "cordTug"; to: 9; duration: 120; easing.type: Easing.OutQuad }
        NumberAnimation { target: bedroom; property: "cordTug"; to: 0; duration: 380; easing.type: Easing.OutBounce }
    }

    PropArt {
        position: bedroom.lampSpot
        artWidth: 75
        artHeight: 94
        image: bedroom.lit ? "f4_lamp_lit" : "f4_lamp_dark"
        lightColor: bedroom.lampColor
    }

    Objective {
        id: lampGoal
        step: "f4.lamp"
        color: bedroom.lampColor
        arrowSide: -1
        aim: Qt.vector2d(bedroom.cordEntry.x, bedroom.cordEntry.y + 16)
        along: 0.88
        lockText: "f4.lamp.dark"
    }

    LightWave {
        id: lampWave
        origin: bedroom.lampSpot
        durationMs: 900
        targets: [chest]
    }

    PropInlet {
        id: chest
        position: bedroom.chestSpot
        artWidth: 101
        artHeight: 88
        art: bedroom.boxOpen ? ["f4_chest_empty"] : (chestGoal.ready ? ["f4_chest_open"] : ["f4_chest_locked"])
        parts: [
            { points: [[-51, -44], [-23, -44], [-23, 16], [-51, 16]] },
            { points: [[23, -44], [51, -44], [51, 16], [23, 16]] },
            { points: [[-23, -9], [23, -9], [23, 16], [-23, 16]] },
            { points: [[-51, 16], [51, 16], [46, 31], [23, 40], [0, 43], [-23, 40], [-46, 31]] }
        ]
        closedParts: [{ points: [[-23, -44], [23, -44], [23, -9], [-23, -9]] }]
        mouth: Qt.vector2d(0, -28)
        mouthRadius: 22
        active: chestGoal.ready && !bedroom.boxOpen
        ejectVelocity: Qt.vector2d(70, -260)
        showLamps: false
        lightColor: bedroom.chestColor
        questId: "f4.box"
        onEntered: bedroom.chestHit()
        onBlocked: {
            if (!bedroom.boxOpen)
                chestGoal.sayLock()
        }
    }

    Objective {
        id: chestGoal
        step: "f4.box"
        color: bedroom.chestColor
        arrowSide: 1
        aim: bedroom.chestSpot
        along: 0.84
        lockText: bedroom.hasKey ? "" : "f4.lock.key"
    }

    PropPickup {
        position: bedroom.logbookSpot
        artWidth: 84
        artHeight: 61
        radius: 30
        image: "f4_logbook"
        lightColor: bedroom.chestColor
        present: bedroom.boxOpen && !bedroom.hasLogbook
        questId: "f4.logbook"
        onCollected: bedroom.logbookPicked()
    }

    Repeater {
        id: photoRow
        model: 4

        TableProp {
            required property int index
            readonly property bool done: bedroom.photoCount > index

            position: bedroom.photoSpots[index]
            angle: bedroom.photoTilt
            artWidth: 64
            artHeight: 56
            art: ["f4_photo" + (index + 1), "f4_photo" + (index + 1) + "_lit"]
            stageAt: [1]
            parts: [{ points: [[-29, -24], [29, -24], [29, 24], [-29, 24]] }]
            breaks: false
            needed: 1
            external: done ? 1 : 0
            active: bedroom.photoCount === index
            showLamps: false
            kickSpeed: 250
            lightColor: bedroom.photoColor
            questId: "f4.photo" + (index + 1)
            onStruck: bedroom.photoStep(index + 1)
            onBlocked: {
                if (!done)
                    bedroom.photoWrong()
            }
        }
    }

    LightWave {
        id: rewardWave
        origin: bedroom.photoCentre
        durationMs: 900
    }

    ShotArrow {
        flipperSide: bedroom.photoSpots[Math.min(bedroom.photoCount, 3)].x < -40 ? 1 : -1
        to: bedroom.photoSpots[Math.min(bedroom.photoCount, 3)]
        along: 0.88
        tint: Theme.amber
        wanted: !bedroom.photosDone
    }

    Bumper {
        position: Qt.vector2d(104, 199)
        radius: 22
        soft: true
        score: 10
        image: "bumper_cushion"
        soundName: "wood_creak"
    }

    Bumper {
        position: Qt.vector2d(166, 238)
        radius: 22
        soft: true
        score: 10
        image: "bumper_cushion"
        soundName: "wood_creak"
    }
}

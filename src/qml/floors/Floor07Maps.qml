import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."

Floor {
    id: maps

    index: 7
    lampPosition: Qt.point(lampSpot.x, lampSpot.y)

    readonly property bool pageDone: {
        Quest.revision
        return Quest.has("f7.page")
    }
    readonly property int trackCount: {
        Quest.revision
        return Quest.count("f7.compass")
    }
    readonly property bool compassDone: trackCount >= 4
    readonly property color lampColor: Theme.amber
    readonly property color compassColor: Theme.sea
    readonly property color pageColor: Theme.warn
    readonly property vector2d catchMouth: Qt.vector2d(-125, 21)
    readonly property real catchAngle: 1.815
    readonly property vector2d lampSpot: Qt.vector2d(catchMouth.x + 100 * Math.cos(catchAngle), catchMouth.y + 100 * Math.sin(catchAngle))
    readonly property vector2d lampGoalSpot: Qt.vector2d(lampSpot.x, lampSpot.y + 70)
    readonly property vector2d compassCentre: Qt.vector2d(14, 150)
    readonly property real compassRadius: 96
    readonly property real compassTurn: 0.46
    readonly property vector2d pageSpot: Qt.vector2d(128, -25)
    readonly property var trackAngles: [-Math.PI / 2, Math.PI, Math.PI / 2, 0].map(a => a + compassTurn)
    readonly property var trackSpots: trackAngles.map(
        a => Qt.vector2d(compassCentre.x + compassRadius * Math.cos(a), compassCentre.y + compassRadius * Math.sin(a)))
    readonly property var stepTexts: ["f7.step.south", "f7.step.west", "f7.step.north"]
    readonly property vector2d compassSymbolSpot: Qt.vector2d(18, 256)
    readonly property vector2d orbitEntry: Qt.vector2d(-200, -62)
    readonly property vector2d courseBend: Qt.vector2d(-110, -110)
    readonly property var coursePoints: [compassCentre, courseBend, orbitEntry]
    readonly property real courseAngle: Math.atan2(courseBend.y - compassCentre.y, courseBend.x - compassCentre.x)
    readonly property real courseStart: compassRadius + 16
    readonly property bool courseShown: compassDone && stairsOpen
    readonly property vector2d nextTrackSpot: trackSpots[Math.min(trackCount, 3)]
    readonly property real flipperArrowY: -442.4
    readonly property real arrowRowY: -50
    readonly property real needleAngle: courseShown ? courseAngle : (lit && !compassDone ? trackAngles[trackCount] : Math.PI / 2)
    readonly property color roseLit: Qt.lighter(compassColor, 1.7)
    readonly property color roseNext: Qt.lighter(compassColor, 2.3)
    property real roseBeat: 0
    property real roseFlash: 0

    function courseDashes() {
        const dashes = []
        let walked = 0
        let total = 0
        for (let i = 1; i < coursePoints.length; ++i)
            total += coursePoints[i].minus(coursePoints[i - 1]).length()
        let reach = courseStart
        for (let i = 1; i < coursePoints.length; ++i) {
            const from = coursePoints[i - 1]
            const span = coursePoints[i].minus(from)
            const length = span.length()
            while (reach < walked + length && reach <= total - 24) {
                const along = (reach - walked) / length
                dashes.push({ x: from.x + span.x * along, y: from.y + span.y * along, angle: Math.atan2(span.y, span.x) })
                reach += 15
            }
            walked += length
        }
        return dashes
    }

    function lampHit() {
        if (lit)
            return
        if (!lampGoal.ready) {
            lampGoal.sayLock()
            return
        }
        Quest.lightFloor(7)
        sound("match_strike")
        sound("chime_chord")
        haptic("light_on")
        lampWave.play()
        points(500, lampSpot)
        say("f7.lamp.lit")
    }

    function strikeTrack(index) {
        if (!lit || compassDone)
            return
        if (index !== trackCount) {
            sound("lock_rattle")
            haptic("hit")
            sayLock("f7.track.wrong")
            return
        }
        const now = Quest.add("f7.compass", 1, 4)
        haptic("hit")
        if (now < 4) {
            sound("chime_up")
            points(20, trackSpots[index])
            say(stepTexts[index])
            return
        }
        sound("chime_chord")
        haptic("item_get")
        roseBurst.restart()
        points(200, compassCentre)
        say("f7.compass.done")
    }

    function pageHit() {
        if (pageDone || !pageGoal.ready)
            return
        if (pageChest.progress < pageChest.needed) {
            sound("chime_up")
            haptic("hit")
            points(20, pageSpot)
            return
        }
        Quest.set("f7.page")
        sound("page_turn")
        sound("chime_chord")
        haptic("item_get")
        points(300, pageSpot)
        say("f7.page")
    }

    onQuestHit: function(questId) {
        if (questId === "f7.lamp")
            lampHit()
        else if (questId.startsWith("f7.compass."))
            strikeTrack(Number(questId.slice(-1)) - 1)
        else if (questId === "f7.page")
            pageHit()
    }

    Component.onCompleted: register("f7.compass", compassProxy)

    QtObject {
        id: compassProxy

        function simulateHit() {
            for (let i = 0; i < maps.trackAngles.length; ++i)
                maps.strikeTrack(maps.trackCount)
        }
    }

    PropArt {
        z: Theme.zArt
        position: Qt.vector2d(0, -150)
        artWidth: 250
        artHeight: 156
        image: "f7_inlay"
        opacity: 0.42
    }

    CaptiveBall {
        id: lampCatch
        position: maps.catchMouth
        angle: maps.catchAngle
        channelLength: 60
        channelWidth: 30
        ballRadius: 12
        startX: 8
        released: true
        rearmMs: 600
        mouthPostRadius: 5
        mouthPostOffset: 16
        questId: "f7.lamp"
        ringSound: "metal_ding"
        onRang: lampTug.restart()
    }

    Item {
        id: lampChain

        readonly property vector2d hook: Qt.vector2d(maps.lampSpot.x, maps.lampSpot.y - 25)
        readonly property vector2d tail: lampCatch.ball.position
        readonly property real dx: hook.x - tail.x
        readonly property real dy: hook.y - tail.y
        readonly property real span: Math.hypot(dx, dy)
        readonly property real pitch: 6.5

        z: Theme.zElements + 1

        Repeater {
            model: 12

            Rectangle {
                required property int index
                readonly property real reach: lampCatch.ballRadius - 2 + index * lampChain.pitch
                readonly property bool flat: index % 2 === 1

                visible: reach <= lampChain.span - 2
                x: lampChain.tail.x + lampChain.dx * reach / lampChain.span - width / 2
                y: lampChain.tail.y + lampChain.dy * reach / lampChain.span - height / 2
                width: 9
                height: flat ? 3 : 6
                radius: height / 2
                rotation: Math.atan2(lampChain.dy, lampChain.dx) * 180 / Math.PI
                color: flat ? Theme.ochre : "transparent"
                border.width: flat ? 0.8 : 2
                border.color: flat ? Qt.darker(Theme.brass, 1.6) : Theme.ochre
            }
        }

        Rectangle {
            x: lampChain.hook.x - width / 2
            y: lampChain.hook.y - height / 2
            width: 8
            height: 8
            radius: 4
            color: "transparent"
            border.width: 2
            border.color: Theme.ochre
        }
    }

    PropArt {
        id: pendant
        position: maps.lampSpot
        pivot: Qt.vector2d(0, -25)
        artWidth: 62
        artHeight: 83
        image: maps.lit ? "f7_pendant_lit" : "f7_pendant_dark"
        lightColor: maps.lampColor
    }

    Objective {
        id: lampGoal
        step: "f7.lamp"
        at: maps.lampGoalSpot
        color: maps.lampColor
        arrowSide: -1
        aim: maps.catchMouth
        along: 0.85
        lockText: "f7.lock.lamp"
    }

    SequentialAnimation {
        id: lampTug
        NumberAnimation { target: pendant; property: "sway"; to: 9; duration: 90; easing.type: Easing.OutQuad }
        NumberAnimation { target: pendant; property: "sway"; to: -6; duration: 180; easing.type: Easing.InOutQuad }
        NumberAnimation { target: pendant; property: "sway"; to: 3; duration: 180; easing.type: Easing.InOutQuad }
        NumberAnimation { target: pendant; property: "sway"; to: 0; duration: 220; easing.type: Easing.InOutQuad }
    }

    LightWave {
        id: lampWave
        origin: maps.lampSpot
        durationMs: 900
        targets: [pendant]
    }

    Repeater {
        model: 4

        Rollover {
            required property int index
            position: maps.trackSpots[index]
            radius: 24
            latch: false
            litMs: 700
            score: 0
            marked: false
            questId: "f7.compass." + (index + 1)
        }
    }

    SequentialAnimation {
        running: maps.lit && !maps.compassDone
        loops: Animation.Infinite
        onStopped: maps.roseBeat = 0
        NumberAnimation { target: maps; property: "roseBeat"; from: 0; to: 1; duration: 600; easing.type: Easing.InOutSine }
        NumberAnimation { target: maps; property: "roseBeat"; from: 1; to: 0; duration: 600; easing.type: Easing.InOutSine }
    }

    NumberAnimation {
        id: roseBurst
        target: maps
        property: "roseFlash"
        from: 1
        to: 0
        duration: 1400
        easing.type: Easing.OutQuad
    }

    Repeater {
        model: 4

        Rectangle {
            required property int index
            readonly property bool marked: index < maps.trackCount || maps.compassDone
            readonly property bool next: maps.lit && !maps.compassDone && index === maps.trackCount

            x: maps.trackSpots[index].x - radius
            y: maps.trackSpots[index].y - radius
            z: Theme.zArt + 1
            width: 48
            height: 48
            radius: 24
            color: Qt.darker(maps.compassColor, 1.6)
            border.width: 3
            border.color: Theme.ochre

            Rectangle {
                x: 3
                y: -3
                z: -1
                width: parent.width
                height: parent.height
                radius: width / 2
                color: Theme.backdrop
                opacity: 0.4
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                radius: width / 2
                color: maps.compassColor
                opacity: parent.marked ? 1 : (parent.next ? 0.3 + 0.6 * maps.roseBeat : 0)
            }

            Canvas {
                anchors.fill: parent
                antialiasing: true
                onPaint: {
                    const ctx = getContext("2d")
                    const r = width / 2
                    ctx.reset()
                    const shade = ctx.createRadialGradient(r * 0.62, r * 1.38, 0, r, r, r)
                    shade.addColorStop(0, "rgba(255, 244, 220, 0.55)")
                    shade.addColorStop(0.3, "rgba(255, 244, 220, 0.12)")
                    shade.addColorStop(0.7, "rgba(0, 0, 0, 0)")
                    shade.addColorStop(1, "rgba(0, 0, 0, 0.45)")
                    ctx.fillStyle = shade
                    ctx.beginPath()
                    ctx.arc(r, r, r - 2, 0, Math.PI * 2)
                    ctx.fill()
                    ctx.strokeStyle = "rgba(255, 244, 220, 0.5)"
                    ctx.lineWidth = 1.5
                    ctx.beginPath()
                    ctx.arc(r, r, r - 1.5, Math.PI * 0.55, Math.PI * 0.95)
                    ctx.stroke()
                }
            }
        }
    }

    Repeater {
        model: 4

        Item {
            id: arm

            required property int index
            readonly property bool marked: index < maps.trackCount || maps.compassDone
            readonly property bool next: maps.lit && !maps.compassDone && index === maps.trackCount
            readonly property color tint: arm.next ? maps.roseNext : (arm.marked ? maps.roseLit : Theme.paint)

            x: maps.compassCentre.x
            y: maps.compassCentre.y
            z: Theme.zArt + 1
            rotation: maps.trackAngles[index] * 180 / Math.PI
            scale: 1 + 0.12 * maps.roseFlash
            opacity: Math.min(1, (arm.next ? 0.55 + 0.45 * maps.roseBeat : (arm.marked ? 0.9 : 0.6)) + maps.roseFlash)

            Rectangle {
                x: 24
                y: -1.5
                width: maps.compassRadius - 48
                height: 3
                radius: 1.5
                color: arm.tint
            }

            Canvas {
                property color tint: arm.tint
                x: maps.compassRadius - 10
                y: -height / 2
                width: 24
                height: 22
                antialiasing: true
                onTintChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    ctx.fillStyle = tint
                    ctx.beginPath()
                    ctx.moveTo(0, 0)
                    ctx.lineTo(width, height / 2)
                    ctx.lineTo(0, height)
                    ctx.closePath()
                    ctx.fill()
                }
            }
        }
    }

    LightPool {
        visible: maps.lit && !maps.compassDone
        x: maps.nextTrackSpot.x - radius
        y: maps.nextTrackSpot.y - radius
        z: Theme.zArt
        radius: 31
        color: maps.roseNext
        strength: 0.5 + 0.4 * maps.roseBeat
    }

    Rectangle {
        visible: maps.lit && !maps.compassDone
        x: maps.compassCentre.x - radius
        y: maps.compassCentre.y - radius
        z: Theme.zArt + 1
        width: 44
        height: 44
        radius: 22
        color: Theme.clear
        border.width: 3
        border.color: maps.roseLit
        opacity: 0.8
    }

    Repeater {
        model: maps.courseShown ? maps.courseDashes() : []

        Rectangle {
            required property var modelData
            x: modelData.x - width / 2
            y: modelData.y - height / 2
            z: Theme.zArt + 1
            width: 8
            height: 3
            radius: 1.5
            rotation: modelData.angle * 180 / Math.PI
            color: maps.roseLit
            opacity: 0.85
        }
    }

    Magnet {
        id: compassMagnet
        position: maps.compassCentre
        range: 20
        holdMs: 1000
        active: maps.lit && !maps.compassDone
        releaseAngle: maps.trackAngles[Math.min(maps.trackCount, 3)]
    }

    Objective {
        id: compassGoal
        step: "f7.compass"
        at: maps.compassSymbolSpot
        color: maps.roseLit
        arrowSide: 1
        aim: maps.nextTrackSpot
        along: (maps.arrowRowY - maps.flipperArrowY) / (maps.nextTrackSpot.y - maps.flipperArrowY)
    }

    Item {
        id: needle

        readonly property color tint: maps.lit ? maps.roseNext : Theme.imprint

        x: maps.compassCentre.x
        y: maps.compassCentre.y
        property real spin: 0

        z: Theme.zElements + 1
        rotation: maps.needleAngle * 180 / Math.PI + spin

        Behavior on rotation {
            enabled: !compassMagnet.holding
            RotationAnimation { duration: 700; direction: RotationAnimation.Shortest; easing.type: Easing.InOutSine }
        }

        NumberAnimation on spin {
            running: compassMagnet.holding
            loops: Animation.Infinite
            from: 0
            to: 360
            duration: 300
            onStopped: needle.spin = 0
        }

        Rectangle {
            x: -20
            y: -2.5
            width: 20
            height: 5
            radius: 2.5
            color: Theme.iron
        }

        Rectangle {
            x: 0
            y: -3
            width: 18
            height: 6
            radius: 2
            color: needle.tint
        }

        Rectangle {
            x: 18 - width / 2
            y: -height / 2
            width: 12
            height: 12
            rotation: 45
            color: needle.tint
        }

        Rectangle {
            x: -width / 2
            y: -height / 2
            width: 9
            height: 9
            radius: 4.5
            color: Theme.brass
        }
    }

    PropInlet {
        id: pageChest
        position: maps.pageSpot
        artWidth: 99
        artHeight: 74
        art: ["f7_chest", "f7_chest_one", "f7_chest_open"]
        stageAt: [1, 2]
        keep: true
        capacity: 2
        questId: "f7.page"
        counter: "f7.page"
        needed: 2
        showLamps: false
        lightColor: maps.pageColor
        mouth: Qt.vector2d(0, -23)
        mouthRadius: 21
        parts: [
            { points: [[-49.4, -37], [-40.3, -37], [-40.3, 12.4], [-49.4, 12.4]] },
            { points: [[40.3, -37], [49.4, -37], [49.4, 12.4], [40.3, 12.4]] },
            { points: [[-49.4, 12.4], [49.4, 12.4], [42.9, 24.7], [26, 33.8], [0, 37.7], [-26, 33.8], [-42.9, 24.7]] },
            { points: [[-40.3, 3.3], [40.3, 3.3], [40.3, 12.4], [-40.3, 12.4]] }
        ]
        closedParts: [
            { points: [[-40.3, -37], [40.3, -37], [40.3, -28], [-40.3, -28]] }
        ]
        active: pageGoal.ready
        ejectVelocity: Qt.vector2d(-265, -240)
        onBlocked: {
            if (!maps.pageDone)
                pageGoal.sayLock()
        }
    }

    Objective {
        id: pageGoal
        step: "f7.page"
        color: maps.pageColor
        arrowSide: 1
        aim: maps.pageSpot
        along: 0.83
        lockText: "f7.lock.page"
    }

    Bumper {
        id: globeBumper
        position: Qt.vector2d(80, 255)
        radius: 26
        soft: true
        score: 0
        color: Theme.brass
        capped: false
    }

    PropArt {
        position: globeBumper.position
        z: Theme.zElements + 1
        artWidth: 52
        artHeight: 52
        image: "f7_globe"
    }

    Bumper {
        id: scrollBumper
        position: Qt.vector2d(-130, 225)
        radius: 26
        soft: true
        score: 0
        color: Theme.clear
        rimColor: Theme.clear
        capped: false
    }

    PropArt {
        position: scrollBumper.position
        z: Theme.zElements + 1
        artWidth: 68
        artHeight: 48
        image: "f7_map_scroll"
    }
}

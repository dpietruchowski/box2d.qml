import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"

Item {
    id: root

    property int index: 1
    property bool active: true
    property point lampPosition: Qt.point(0, 0)
    property var elements: ({})
    property var hitLog: []
    property bool recordHits: false
    readonly property var info: Quest.floorInfo(index)
    readonly property bool lit: {
        Quest.revision
        return Quest.lightOn(index)
    }
    readonly property bool stairsOpen: {
        Quest.revision
        return Quest.stairsOpen(index)
    }
    property alias frame: frameItem
    property string stairsLine: index > 1 ? "f" + index + ".stairs.open" : ""
    property int stairsScore: 150
    property int lockRepeatMs: 20000
    property var lockSaid: ({})
    default property alias content: contentLayer.data

    signal scored(int score, vector2d pos)
    signal questHit(string questId)

    function say(textId) { Narrator.say(textId) }
    function sayLock(textId) {
        const now = SimClock.now
        if (lockSaid[textId] && now - lockSaid[textId] < lockRepeatMs)
            return
        lockSaid[textId] = now
        say(textId)
    }
    function beat(textId) { Narrator.beat(textId) }
    function points(score, pos) { if (score !== 0) scored(score, pos) }
    function sound(name, volume) { GameSound.play(name, volume === undefined ? 1 : volume) }
    function haptic(name) { GameHaptics.play(name) }
    function celebrateDone() { celebration.done(Qt.vector2d(lampPosition.x, lampPosition.y)) }

    function reportHit(questId) {
        if (recordHits)
            hitLog = hitLog.concat([questId])
        questHit(questId)
    }

    function register(questId, element) {
        const copy = Object.assign({}, elements)
        copy[questId] = element
        elements = copy
    }

    function simulate(questId) {
        const element = elements[questId]
        if (!element || !element.simulateHit)
            return false
        element.simulateHit()
        return true
    }

    FloorFrame {
        id: frameItem
        floorIndex: root.index
        entrySide: root.info.entrySide
        stairsSide: root.info.stairsSide
        stairsOpen: root.stairsOpen
        plungerLane: root.index === 1
    }

    Item {
        id: contentLayer
    }

    LightPool {
        x: root.lampPosition.x - radius
        y: root.lampPosition.y - radius
        radius: 170
        color: Theme.amber
        strength: 0.3
        opacity: root.lit ? 1 : 0
        Behavior on opacity {
            NumberAnimation { duration: 1500; easing.type: Easing.InOutQuad }
        }
    }

    Darkness {
        lit: root.lit
        lamp: root.lampPosition
    }

    FloorCelebration {
        id: celebration
        scope: root
        field: frameItem.field
    }

    SimTimer {
        id: hintTimer
        interval: 45000
        repeat: true
        running: root.active && Qt.application.state === Qt.ApplicationActive
        onTriggered: {
            const step = Quest.nextStep(root.index)
            if (step && step.hint && !Narrator.beatActive)
                Narrator.say(step.hint)
        }
    }

    Connections {
        target: Quest

        function onChanged() { hintTimer.restart() }

        function onStairsOpened(floor) {
            if (floor === root.index) {
                frameItem.stairsAnnounce = true
                celebration.stairs(frameItem.stairsIcon)
                root.points(root.stairsScore, frameItem.stairsIcon)
                if (root.stairsLine !== "")
                    Qt.callLater(root.say, root.stairsLine)
            }
        }
    }

    Connections {
        target: frameItem

        function onClimbed() { frameItem.stairsAnnounce = false }
    }
}

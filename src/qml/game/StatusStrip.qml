import QtQuick
import Pinball 1.0
import "../kit"
import "."

Item {
    id: root

    property var flow: null
    property real now: Date.now()

    readonly property var itemNames: ["matches", "key", "kerosene", "rope", "logbook", "oilcan", "wick"]
    readonly property int revision: Quest.revision
    readonly property real saveFraction: flow && flow.ballSaveUntil > now
        ? Math.min(1, (flow.ballSaveUntil - now) / flow.saveSpan) : 0
    readonly property string phase: flow ? flow.phase : ""
    property int wave: 0

    onPhaseChanged: {
        if (phase === "finale") {
            wave = 0
            waveTimer.restart()
        } else if (phase === "attract") {
            wave = 0
        }
    }

    height: 30

    Rectangle {
        anchors.fill: parent
        color: Theme.night
        opacity: 0.85
    }

    Rectangle {
        anchors { left: parent.left; top: parent.top }
        height: 2
        width: root.width * root.saveFraction
        color: Theme.amber
    }

    Row {
        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 5

        Repeater {
            model: 10

            Rectangle {
                required property int index
                readonly property bool lit: root.revision >= 0
                                            && (Quest.lightOn(index + 1) || index < root.wave)
                readonly property bool here: root.flow !== null && root.flow.floor === index + 1
                width: 9
                height: 9
                radius: 4.5
                color: lit ? Theme.amber : Theme.iron
                border.width: here ? 2 : 0
                border.color: Theme.paint
                opacity: lit || here ? 1 : 0.6
            }
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: 4

        Repeater {
            model: root.itemNames

            Decal {
                required property string modelData
                readonly property bool held: root.revision >= 0 && Quest.itemState(modelData) === "held"
                symbol: modelData
                size: 20
                scaleFactor: 1
                tableScale: 1
                inWorld: false
                color: Theme.amber
                visible: held
            }
        }
    }

    Row {
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 5

        Repeater {
            model: root.flow ? root.flow.ballsPerShift : 0

            Rectangle {
                required property int index
                width: 10
                height: 10
                radius: 5
                color: root.flow && index < root.flow.ballsLeft ? Theme.text : Theme.iron
                opacity: root.flow && index < root.flow.ballsLeft ? 1 : 0.5
            }
        }
    }

    Timer {
        id: waveTimer
        interval: 110
        repeat: true
        onTriggered: {
            root.wave += 1
            if (root.wave >= 10)
                stop()
        }
    }

    Timer {
        interval: 100
        repeat: true
        running: root.flow !== null && root.flow.ballSaveUntil > 0
        onTriggered: root.now = Date.now()
    }
}

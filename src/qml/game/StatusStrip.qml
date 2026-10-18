import QtQuick
import Pinball 1.0
import "../kit"
import "."

Item {
    id: root

    property var flow: null
    property real now: Date.now()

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

            Item {
                id: cell

                required property int index
                readonly property bool lit: root.revision >= 0
                                            && (Quest.lightOn(index + 1) || index < root.wave)
                readonly property bool done: root.revision >= 0 && Quest.floorDone(index + 1)
                readonly property bool here: root.flow !== null && root.flow.floor === index + 1

                onLitChanged: if (lit) litPop.restart()
                onDoneChanged: if (done) donePop.restart()

                width: 9
                height: 9

                Rectangle {
                    id: halo
                    anchors.centerIn: parent
                    width: 17
                    height: 17
                    radius: width / 2
                    color: Theme.amber
                    opacity: cell.done ? 0.45 : 0.28
                    visible: cell.lit
                }

                Rectangle {
                    id: ring
                    anchors.centerIn: parent
                    width: 14
                    height: 14
                    radius: width / 2
                    color: Theme.clear
                    border.width: 1.5
                    border.color: Theme.paint
                    visible: cell.done
                }

                Rectangle {
                    id: dot
                    anchors.centerIn: parent
                    width: 9
                    height: 9
                    radius: 4.5
                    color: cell.lit ? Theme.amber : Theme.iron
                    border.width: cell.here && !cell.lit ? 2 : 0
                    border.color: Theme.paint
                    opacity: cell.lit || cell.here ? 1 : 0.6

                    Rectangle {
                        anchors.centerIn: parent
                        width: 3
                        height: 3
                        radius: 1.5
                        color: Theme.paint
                        visible: cell.done
                    }
                }

                Rectangle {
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 4 }
                    width: 9
                    height: 2
                    radius: 1
                    color: Theme.paint
                    visible: cell.here
                }

                ParallelAnimation {
                    id: litPop
                    NumberAnimation { target: dot; property: "scale"; from: 2.2; to: 1; duration: 650; easing.type: Easing.OutBack }
                    NumberAnimation { target: halo; property: "scale"; from: 2.6; to: 1; duration: 900; easing.type: Easing.OutCubic }
                }

                ParallelAnimation {
                    id: donePop
                    NumberAnimation { target: ring; property: "scale"; from: 3; to: 1; duration: 800; easing.type: Easing.OutCubic }
                    NumberAnimation { target: ring; property: "opacity"; from: 0; to: 1; duration: 400 }
                    NumberAnimation { target: dot; property: "scale"; from: 1.8; to: 1; duration: 700; easing.type: Easing.OutBack }
                }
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

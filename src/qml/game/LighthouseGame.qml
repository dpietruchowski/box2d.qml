import QtQuick
import Pinball 1.0
import Dmd 1.0
import "."

Rectangle {
    id: root

    color: Theme.backdrop
    focus: true
    Keys.forwardTo: [input, dev]

    readonly property var flowItem: flow
    readonly property var stageItem: stage
    readonly property var inputItem: input
    readonly property real tableWidth: 436
    readonly property real tableHeight: 1020
    readonly property real minViewHeight: 600
    readonly property real availableHeight: height - dmd.height - strip.height
    readonly property real viewHeight: Math.max(minViewHeight,
                                                Math.min(tableHeight, availableHeight * tableWidth / width))
    readonly property real tableScale: Math.min(width / tableWidth, availableHeight / viewHeight)

    function formatNumber(value) {
        return value.toLocaleString(Qt.locale("en_US"), "f", 0)
    }

    Component.onCompleted: {
        Narrator.panel = dmd
        stage.show(1)
        flow.refreshStatus()
    }

    DotMatrixDisplay {
        id: dmd
        z: 1
        width: root.width
        height: width * 32 / 128
        columns: 128
        rows: 32
        tint: Theme.amber
        dotGap: 0.2
    }

    FloorStage {
        id: stage
        flow: flow
        x: (root.width - tableWidth) / 2
        y: dmd.height
        viewHeight: root.viewHeight
        transformOrigin: Item.Top
        scale: root.tableScale
        leftActive: input.leftActive
        rightActive: input.rightActive
    }

    StatusStrip {
        id: strip
        flow: flow
        width: root.width
        anchors.bottom: parent.bottom
    }

    GameFlow {
        id: flow
        stage: stage
        input: input
    }

    Text {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: strip.top; bottomMargin: 16 }
        visible: flow.ballInLane
        text: stage.plunger && stage.plunger.armed ? qsTr("RELEASE TO LAUNCH") : qsTr("HOLD TO PULL")
        color: Theme.amber
        font.pixelSize: 15
        font.bold: true
        opacity: 0.85
    }

    Rectangle {
        anchors.fill: stage
        visible: flow.phase === "attract"
        color: Theme.night
        opacity: 0.75

        Column {
            anchors.centerIn: parent
            spacing: 14

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Latarnik")
                color: Theme.amber
                font.pixelSize: 44
                font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: flow.score > 0
                text: (flow.newRecord ? qsTr("NEW RECORD  ") : qsTr("SCORE  ")) + root.formatNumber(flow.score)
                color: flow.newRecord ? Theme.warn : Theme.text
                font.pixelSize: 22
                font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Quest.highScore > 0
                text: qsTr("BEST  ") + root.formatNumber(Quest.highScore)
                color: Theme.ochre
                font.pixelSize: 16
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Tap to start the watch")
                color: Theme.paint
                font.pixelSize: 18
                opacity: flow.startLocked ? 0.3 : 1
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Left / right half of the screen: flippers\nBall in the lane: hold and release to launch")
                color: Theme.text
                font.pixelSize: 13
                opacity: 0.7
            }
        }
    }

    FlipperInput {
        id: input
        anchors.fill: parent
        playing: flow.flippersEnabled
        ballInLane: flow.ballInLane
    }

    DevPanel {
        id: dev
        z: 2
        flow: flow
        stage: stage
    }

    Item {
        z: 3
        width: 80
        height: 80
        enabled: devBuild

        TapHandler {
            longPressThreshold: 2
            onLongPressed: dev.shown = !dev.shown
        }
    }
}

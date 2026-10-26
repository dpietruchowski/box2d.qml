import QtQuick
import Pinball 1.0
import Dmd 1.0
import "."

Rectangle {
    id: root

    color: Theme.backdrop
    focus: true
    Keys.forwardTo: [settings, summary, menu, input, dev]

    readonly property var flowItem: flow
    readonly property var stageItem: stage
    readonly property var inputItem: input
    readonly property real dmdAspect: 32 / 128
    readonly property real dmdShare: 128 / 184
    readonly property real chromeAspect: dmdShare * dmdAspect
    readonly property real fullHeight: availableHeight * Theme.fieldWidth / Math.max(1, safeWidth) - Theme.fieldWidth * chromeAspect
    readonly property real tableHeight: Math.round(Math.max(Theme.designHeight, Math.min(Theme.tallestHeight, fullHeight)))
    readonly property real railedWidth: safeWidth * tableHeight / Math.max(1, availableHeight - safeWidth * chromeAspect)
    readonly property real tableWidth: Math.round(Math.max(Theme.fieldWidth,
                                                           Math.min(Theme.fieldWidth + 2 * Theme.widestRail, railedWidth)))
    readonly property real chromeHeight: tableWidth * chromeAspect
    readonly property real widthScale: Math.max(0.01, safeWidth / tableWidth)
    property real safeTop: safeMargin("top")
    property real safeBottom: safeMargin("bottom")
    property real safeLeft: safeMargin("left")
    property real safeRight: safeMargin("right")
    readonly property real safeWidth: width - safeLeft - safeRight
    readonly property real availableHeight: height - safeTop - safeBottom
    readonly property real tableScale: Math.max(0.01, Math.min(widthScale, availableHeight / (chromeHeight + tableHeight)))
    readonly property real viewHeight: tableHeight
    readonly property real topGap: Math.max(0, (availableHeight - (chromeHeight + tableHeight) * tableScale) / 2)

    onTableHeightChanged: {
        Theme.fieldHeight = tableHeight
        if (flow.phase === "attract")
            stage.reload()
    }

    onTableWidthChanged: Theme.viewWidth = tableWidth

    function safeMargin(side) {
        try {
            return SafeArea.margins[side]
        } catch (error) {
            return 0
        }
    }

    function formatNumber(value) {
        const digits = String(Math.round(Math.abs(value)))
        const sign = value < 0 ? "-" : ""
        if (digits.length < 5)
            return sign + digits
        let grouped = digits.slice(-3)
        for (let end = digits.length - 3; end > 0; end -= 3)
            grouped = digits.slice(Math.max(0, end - 3), end) + " " + grouped
        return sign + grouped
    }

    Component.onCompleted: {
        Theme.fieldHeight = tableHeight
        Theme.viewWidth = tableWidth
        Narrator.panel = dmd
        Quest.resetNight()
        flow.rememberDone()
        stage.show(1)
        flow.refreshStatus()
    }

    DotMatrixDisplay {
        id: dmd
        z: 1
        visible: !menu.covering
        x: root.safeLeft + (root.safeWidth - width) / 2
        y: root.safeTop + root.topGap
        width: root.tableWidth * root.tableScale * root.dmdShare
        height: width * root.dmdAspect
        columns: 128
        rows: 32
        tint: Theme.amber
        dotGap: 0.2
    }

    FloorStage {
        id: stage
        visible: !menu.covering
        flow: flow
        x: root.safeLeft + (root.safeWidth - root.tableWidth) / 2
        y: dmd.y + dmd.height
        viewHeight: root.viewHeight
        transformOrigin: Item.Top
        scale: root.tableScale
        leftActive: input.leftActive
        rightActive: input.rightActive
    }

    StatusStrip {
        id: strip
        visible: !menu.covering
        flow: flow
        x: root.safeLeft + (root.safeWidth - width) / 2
        y: dmd.y
        width: root.tableWidth * root.tableScale
        height: dmd.height
        sideWidth: (width - dmd.width) / 2
    }

    GameFlow {
        id: flow
        stage: stage
        input: input
    }

    Text {
        anchors {
            horizontalCenter: dmd.right
            horizontalCenterOffset: -(Theme.railWidth + Theme.fieldRight - 230) * root.tableScale
            bottom: parent.bottom
            bottomMargin: root.safeBottom + root.topGap + 100 * root.tableScale + (implicitWidth - implicitHeight) / 2
        }
        rotation: -90
        visible: flow.ballInLane
        text: stage.plunger && stage.plunger.armed ? qsTr("PUŚĆ") : qsTr("TRZYMAJ")
        color: Theme.amber
        font.pixelSize: 12
        font.bold: true
        opacity: 0.85
    }

    FlipperInput {
        id: input
        anchors.fill: parent
        playing: flow.flippersEnabled
        ballInLane: flow.ballInLane
        balls: stage.balls ? stage.balls.balls : []
    }

    ChapterMenu {
        id: menu
        z: 1.5
        anchors.fill: parent
        topInset: root.safeTop
        bottomInset: root.safeBottom
        leftInset: root.safeLeft
        rightInset: root.safeRight
        flow: flow
        formatNumber: root.formatNumber
        shown: flow.phase === "attract"
        onSettingsRequested: {
            settings.firstRun = false
            settings.shown = true
        }
    }

    SettingsScreen {
        id: settings
        z: 1.7
        anchors.fill: parent
        topInset: root.safeTop
        bottomInset: root.safeBottom
        leftInset: root.safeLeft
        rightInset: root.safeRight
        Component.onCompleted: {
            firstRun = !GameLanguage.chosen
            shown = firstRun
        }
    }

    ShiftSummary {
        id: summary
        z: 1.6
        anchors.fill: parent
        topInset: root.safeTop
        bottomInset: root.safeBottom
        leftInset: root.safeLeft
        rightInset: root.safeRight
        flow: flow
        formatNumber: root.formatNumber
    }

    Connections {
        target: flow
        function onShiftEnded(score) { summary.shown = true }
        function onPhaseChanged() {
            if (flow.phase !== "attract")
                summary.shown = false
        }
    }

    DevPanel {
        id: dev
        z: 2
        flow: flow
        stage: stage
    }

    Text {
        z: 4
        visible: devBuild
        x: root.safeLeft + 4
        y: root.safeTop + 2
        text: FrameMeter.fps + " fps  " + FrameMeter.worstMs.toFixed(0) + " ms"
        color: FrameMeter.fps >= 55 ? Theme.text : Theme.warn
        font.pixelSize: 11
        style: Text.Outline
        styleColor: Theme.night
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

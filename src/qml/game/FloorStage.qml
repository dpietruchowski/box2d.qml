import QtQuick
import QtQuick.Window
import Box2D 1.0
import "../kit"
import ".."
import "."

Item {
    id: stage

    property var flow: null
    property bool hold: false
    property bool leftActive: false
    property bool rightActive: false
    property real cameraY: 0
    property bool moving: false
    property int floorIndex: 0

    readonly property real tableWidth: 440
    readonly property real tableHeight: 880
    readonly property int settleSteps: 30
    readonly property var balls: ballManager
    readonly property var floorItem: loader.item
    readonly property var frame: loader.item ? loader.item.frame : null
    readonly property var plunger: frame ? frame.plunger : null
    readonly property bool lit: floorItem ? floorItem.lit : false
    readonly property var floorFiles: [
        "Floor01GroundFloor", "Floor02Storeroom", "Floor03Kitchen", "Floor04Bedroom", "Floor05Radio",
        "Floor06Workshop", "Floor07Maps", "Floor08Clock", "Floor09Gallery", "Floor10Lantern"
    ]

    property var pending: null

    signal drained(var ball)
    signal climbed(var ball)
    signal scored(int score, vector2d pos)
    signal swapped(int index)
    signal arrived(int index)

    width: tableWidth
    height: tableHeight
    clip: true

    Binding {
        target: Theme
        property: "tableScale"
        value: stage.scale
    }

    function floorUrl(index) {
        return Qt.resolvedUrl("../floors/" + floorFiles[index - 1] + ".qml")
    }

    function show(index) {
        if (floorIndex === index)
            return
        floorIndex = index
        loader.source = floorUrl(index)
        Qt.callLater(settle)
    }

    function reload() {
        const url = loader.source
        loader.source = ""
        loader.source = url
        settle()
    }

    function settle() {
        for (let i = 0; i < settleSteps; ++i)
            physics.step()
    }

    function transitionTo(index, direction, durationMs) {
        if (moving)
            return
        moving = true
        pending = { index: index, direction: direction, duration: durationMs }
        snapshot.direction = direction
        const size = Qt.size(Math.ceil(tableWidth * scale * Screen.devicePixelRatio),
                             Math.ceil(tableHeight * scale * Screen.devicePixelRatio))
        frameTimer.restart()
        if (!grabToImage(function(result) {
                snapshot.source = result.url
                swap()
            }, size))
            swap()
    }

    function swap() {
        frameTimer.stop()
        if (!pending)
            return
        const job = pending
        pending = null
        floorIndex = job.index
        loader.source = floorUrl(job.index)
        settle()
        swapped(job.index)
        slide.duration = job.duration
        slide.from = job.direction > 0 ? -tableHeight : tableHeight
        cameraY = slide.from
        slide.restart()
    }

    function popup(score, pos) {
        popupComponent.createObject(popupLayer, {
            text: "+" + score,
            x: pos.x + tableWidth / 2 - 16,
            y: tableHeight / 2 - pos.y - 20
        })
    }

    World {
        id: physics
        x: stage.tableWidth / 2
        y: stage.tableHeight / 2 + stage.cameraY
        pixelsPerMeter: 100
        stepsPerTick: 4
        gravity: Qt.vector2d(0, -12)
        running: !stage.hold && !stage.moving
                 && Qt.application.state !== Qt.ApplicationSuspended
                 && Qt.application.state !== Qt.ApplicationHidden
        transform: Scale { yScale: -1 }

        Loader {
            id: loader
            asynchronous: false
        }

        BallManager {
            id: ballManager
            dark: !stage.lit
            watching: physics.running
            plunger: stage.plunger
        }
    }

    Image {
        id: snapshot
        property int direction: 1
        width: stage.tableWidth
        height: stage.tableHeight
        y: direction > 0 ? stage.cameraY + stage.tableHeight : stage.cameraY - stage.tableHeight
        visible: stage.moving && source != ""
        cache: false
        smooth: true
        asynchronous: false
    }

    NumberAnimation {
        id: slide
        target: stage
        property: "cameraY"
        to: 0
        easing.type: Easing.InOutQuad
        onFinished: {
            snapshot.source = ""
            stage.moving = false
            stage.arrived(stage.floorIndex)
        }
    }

    Timer {
        id: frameTimer
        interval: 250
        onTriggered: stage.swap()
    }

    Item {
        id: popupLayer
        anchors.fill: parent
    }

    Component {
        id: popupComponent
        ScorePopup {}
    }

    Connections {
        target: stage.floorItem
        ignoreUnknownSignals: true

        function onScored(score, pos) {
            stage.scored(score, pos)
        }
    }

    Connections {
        target: stage.frame
        ignoreUnknownSignals: true

        function onDrained(ball) {
            stage.drained(ball)
        }

        function onClimbed(ball) {
            stage.climbed(ball)
        }
    }

    Binding {
        target: stage.frame
        property: "leftActive"
        value: stage.leftActive
        when: stage.frame !== null
    }

    Binding {
        target: stage.frame
        property: "rightActive"
        value: stage.rightActive
        when: stage.frame !== null
    }

    Binding {
        target: stage.floorItem
        property: "active"
        value: stage.flow !== null && stage.flow.phase === "play"
        when: stage.floorItem !== null
    }
}

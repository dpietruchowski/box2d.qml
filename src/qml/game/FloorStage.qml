import QtQuick
import QtQuick.Window
import Box2D 1.0
import Pinball 1.0
import "../kit"
import ".."
import "."

Item {
    id: stage

    property var flow: null
    property bool hold: false
    property bool leftActive: false
    property bool rightActive: false
    property int floorIndex: 1
    property bool syncLoad: true
    property bool cameraAnimated: true
    property bool reloading: false
    property var items: []
    property real viewHeight: floorHeight
    property real pan: 0

    readonly property real panLimit: Math.max(0, (floorHeight - viewHeight) / 2)
    readonly property real panRiseFrom: 40
    readonly property real panRiseRate: 1.4
    readonly property real panRiseTo: panRiseFrom + 2 * panLimit / panRiseRate
    readonly property real panRiseMs: 70
    readonly property real panFallMs: 35
    readonly property real panMaxFrame: 0.05
    readonly property real tableWidth: Theme.viewWidth
    readonly property real tableHeight: Theme.fieldHeight
    readonly property real floorHeight: Theme.fieldHeight
    readonly property real fieldCentre: Theme.fieldBottom + floorHeight / 2
    readonly property int floorCount: 10
    readonly property int settleSteps: 30
    readonly property int cameraMs: 700
    readonly property int popupPoolSize: 12
    property int nextPopup: 0
    property int keepRadius: 2
    property int wantedMask: 0
    readonly property var balls: ballManager
    readonly property var floorItem: items[floorIndex - 1] || null
    readonly property var frame: floorItem ? floorItem.frame : null
    readonly property var plunger: frame ? frame.plunger : null
    readonly property bool lit: floorItem ? floorItem.lit : false
    readonly property var floorFiles: [
        "Floor01GroundFloor", "Floor02Storeroom", "Floor03Kitchen", "Floor04Bedroom", "Floor05Radio",
        "Floor06Workshop", "Floor07Maps", "Floor08Clock", "Floor09Gallery", "Floor10Lantern"
    ]
    readonly property real simulateMargin: 90
    readonly property real simulateReleaseMargin: 220
    property int simulatedMask: 1 << floorIndex
    property real cameraY: offsetOf(floorIndex)
    readonly property bool cameraMoving: cameraY !== offsetOf(floorIndex)

    signal drained(var ball, int floorNumber)
    signal climbed(var ball, int floorNumber)
    signal scored(int score, vector2d pos)

    width: tableWidth
    height: viewHeight
    clip: true
    layer.enabled: GraphicsInfo.api === GraphicsInfo.Software
    layer.smooth: true
    layer.textureSize: Qt.size(width, height)

    Binding {
        target: Theme
        property: "tableScale"
        value: stage.scale
    }

    Behavior on cameraY {
        enabled: stage.cameraAnimated
        NumberAnimation { duration: stage.cameraMs; easing.type: Easing.InOutCubic }
    }

    Component.onCompleted: syncLoad = false

    onPanLimitChanged: followBall(true)
    onFloorIndexChanged: {
        updateSimulation()
        wantedMask = keptMask()
    }
    onKeepRadiusChanged: wantedMask = keptMask()
    onCameraMovingChanged: updateSimulation()
    onReloadingChanged: {
        if (reloading)
            wantedMask = 0
        updateSimulation()
    }

    function keptMask() {
        let mask = 0
        for (let f = 1; f <= floorCount; ++f) {
            if (items[f - 1] && Math.abs(f - floorIndex) <= keepRadius)
                mask |= 1 << f
        }
        return mask
    }

    function prefetchNext() {
        for (let f = Math.max(1, floorIndex - keepRadius); f <= Math.min(floorCount, floorIndex + keepRadius); ++f) {
            const wanted = Math.abs(f - floorIndex) <= 1 || (wantedMask & (1 << f)) !== 0
            if (wanted && !items[f - 1])
                return
        }
        for (let d = 2; d <= keepRadius; ++d) {
            for (const f of [floorIndex - d, floorIndex + d]) {
                if (f >= 1 && f <= floorCount && !items[f - 1]) {
                    wantedMask |= 1 << f
                    return
                }
            }
        }
    }

    function updateSimulation() {
        let mask = 1 << floorIndex
        const wide = cameraMoving || reloading
        const last = Math.min(floorCount, floorIndex + 1)
        for (let f = Math.max(1, floorIndex - 1); f <= last; ++f) {
            if (f === floorIndex)
                continue
            if (wide) {
                mask |= 1 << f
                continue
            }
            const margin = (simulatedMask & (1 << f)) !== 0 ? simulateReleaseMargin : simulateMargin
            const low = offsetOf(f) + Theme.fieldBottom - margin
            const high = offsetOf(f) + Theme.fieldTop + margin
            for (const ball of ballManager.balls) {
                const y = ball.position.y
                if (y > low && y < high) {
                    mask |= 1 << f
                    break
                }
            }
        }
        if (mask !== simulatedMask)
            simulatedMask = mask
    }

    function panTarget() {
        const ball = ballManager.regular.length > 0 ? ballManager.regular[0] : null
        if (!ball || panLimit === 0)
            return -panLimit
        const t = (localY(ball) - panRiseFrom) / (panRiseTo - panRiseFrom)
        return -panLimit + 2 * panLimit * Math.max(0, Math.min(1, t))
    }

    function followBall(snap, seconds) {
        const target = panTarget()
        const gap = target - pan
        if (snap || Math.abs(gap) < 0.1) {
            pan = target
            return
        }
        const lag = (gap < 0 ? panFallMs : panRiseMs) / 1000
        pan += gap * (1 - Math.exp(-Math.min(seconds, panMaxFrame) / lag))
    }

    function floorUrl(index) {
        return Qt.resolvedUrl("../floors/" + floorFiles[index - 1] + ".qml")
    }

    function offsetOf(index) {
        return (index - 1) * floorHeight
    }

    function worldPoint(x, y, index) {
        return Qt.vector2d(x, y + offsetOf(index === undefined ? floorIndex : index))
    }

    function localY(ball, index) {
        return ball.position.y - offsetOf(index === undefined ? floorIndex : index)
    }

    function floorAt(y, current) {
        let found = current
        while (found < floorCount && y > offsetOf(found) + Theme.fieldTop + 15)
            found += 1
        while (found > 1 && y < offsetOf(found) + Theme.fieldBottom - 15)
            found -= 1
        return found
    }

    function setItem(index, item) {
        const copy = items.slice()
        copy[index - 1] = item
        items = copy
    }

    function jumpTo(index) {
        cameraAnimated = false
        floorIndex = index
        cameraAnimated = true
        settle()
        followBall(true)
    }

    function show(index) {
        if (floorIndex !== index)
            jumpTo(index)
        else
            Qt.callLater(settle)
    }

    function setCurrent(index) {
        syncLoad = false
        floorIndex = index
    }

    function reload() {
        reloading = true
        reloading = false
        settle()
    }

    function settle() {
        for (let i = 0; i < settleSteps; ++i)
            physics.step()
    }

    function popup(label, pos, big) {
        FrameMeter.mark("popup")
        const item = popupRepeater.itemAt(nextPopup)
        nextPopup = (nextPopup + 1) % popupPoolSize
        item.show(label, big === true, pos.x + tableWidth / 2, viewHeight / 2 + fieldCentre + pan - pos.y - 20)
    }

    SideRail {
        side: -1
        width: Theme.railWidth
        height: stage.height
    }

    SideRail {
        side: 1
        x: stage.width - width
        width: Theme.railWidth
        height: stage.height
    }

    World {
        id: physics
        x: stage.tableWidth / 2
        y: stage.viewHeight / 2 + stage.fieldCentre + stage.cameraY + stage.pan
        pixelsPerMeter: Physics.pixelsPerMeter
        stepsPerTick: 4
        gravity: Physics.gravity
        materialMixing: World.ProductMixing
        realTime: true
        maxStepsPerTick: Physics.maxStepsPerTick
        running: !stage.hold
                 && Qt.application.state !== Qt.ApplicationSuspended
                 && Qt.application.state !== Qt.ApplicationHidden
        transform: Scale { yScale: -1 }

        onTicked: (milliseconds) => FrameMeter.sample("physics", milliseconds)
        onStepped: stage.updateSimulation()

        Repeater {
            model: stage.floorCount

            Loader {
                id: slot

                required property int index
                readonly property int floorNumber: index + 1
                readonly property bool current: floorNumber === stage.floorIndex
                readonly property bool simulated: (stage.simulatedMask & (1 << floorNumber)) !== 0
                property vector2d physicsOffset: Qt.vector2d(0, stage.offsetOf(floorNumber))
                y: stage.offsetOf(floorNumber)
                opacity: current || stage.cameraMoving ? 1 : 0
                readonly property int distance: Math.abs(floorNumber - stage.floorIndex)
                active: !stage.reloading
                        && (distance <= 1 || (distance <= stage.keepRadius && (stage.wantedMask & (1 << floorNumber)) !== 0))
                asynchronous: !stage.syncLoad && !current
                source: stage.floorUrl(floorNumber)

                onItemChanged: {
                    FrameMeter.mark((item ? "load." : "unload.") + floorNumber)
                    FrameMeter.begin("floor.attach")
                    stage.setItem(floorNumber, item)
                    if (item)
                        physics.setSubtreeSimulated(item, simulated)
                    FrameMeter.end("floor.attach")
                }
                onSimulatedChanged: if (item) physics.setSubtreeSimulated(item, simulated)

                Binding {
                    target: slot.item
                    property: "active"
                    value: slot.current && stage.flow !== null && stage.flow.phase === "play"
                    when: slot.item !== null
                }

                Binding {
                    target: slot.item ? slot.item.frame : null
                    property: "leftActive"
                    value: slot.current && stage.leftActive
                    when: slot.item !== null
                }

                Binding {
                    target: slot.item ? slot.item.frame : null
                    property: "rightActive"
                    value: slot.current && stage.rightActive
                    when: slot.item !== null
                }

                Binding {
                    target: slot.item ? slot.item.frame : null
                    property: "savePost"
                    value: slot.current && stage.flow !== null && stage.flow.savePost
                    when: slot.item !== null
                }

                Binding {
                    target: slot.item ? slot.item.frame : null
                    property: "saveEnding"
                    value: slot.current && stage.flow !== null && stage.flow.saveEnding
                    when: slot.item !== null
                }

                Connections {
                    target: slot.item
                    ignoreUnknownSignals: true

                    function onScored(score, pos) {
                        if (slot.current)
                            stage.scored(score, pos)
                    }
                }

                Connections {
                    target: slot.item ? slot.item.frame : null
                    ignoreUnknownSignals: true

                    function onDrained(ball) {
                        stage.drained(ball, slot.floorNumber)
                    }

                    function onClimbed(ball) {
                        stage.climbed(ball, slot.floorNumber)
                    }
                }
            }
        }

        BallManager {
            id: ballManager
            dark: !stage.lit
            watching: physics.running
            plunger: stage.plunger
            onPlaced: stage.updateSimulation()
            lowY: stage.floorIndex <= 1 ? -520 : stage.offsetOf(stage.floorIndex - 1) - 520
            highY: stage.offsetOf(Math.min(stage.floorCount, stage.floorIndex + 1)) + Theme.fieldTop + (stage.floorIndex >= stage.floorCount ? 10 : -40)
        }
    }

    Timer {
        interval: 400
        repeat: true
        running: stage.keepRadius > 1 && !stage.cameraMoving && !stage.reloading
        onTriggered: stage.prefetchNext()
    }

    FrameAnimation {
        running: stage.panLimit > 0
        onTriggered: stage.followBall(false, frameTime)
    }

    Item {
        id: popupLayer
        anchors.fill: parent

        Repeater {
            id: popupRepeater
            model: stage.popupPoolSize

            ScorePopup {}
        }
    }
}

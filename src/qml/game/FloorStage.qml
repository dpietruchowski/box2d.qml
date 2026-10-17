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
    property int floorIndex: 1
    property int preloadTo: 0
    property bool syncLoad: true
    property bool cameraAnimated: true
    property bool reloading: false
    property var items: []

    readonly property real tableWidth: 436
    readonly property real tableHeight: 1020
    readonly property real floorHeight: 1020
    readonly property int floorCount: 10
    readonly property int settleSteps: 30
    readonly property int cameraMs: 700
    readonly property var balls: ballManager
    readonly property var floorItem: items[floorIndex - 1] || null
    readonly property var frame: floorItem ? floorItem.frame : null
    readonly property var plunger: frame ? frame.plunger : null
    readonly property bool lit: floorItem ? floorItem.lit : false
    readonly property var floorFiles: [
        "Floor01GroundFloor", "Floor02Storeroom", "Floor03Kitchen", "Floor04Bedroom", "Floor05Radio",
        "Floor06Workshop", "Floor07Maps", "Floor08Clock", "Floor09Gallery", "Floor10Lantern"
    ]
    property real cameraY: offsetOf(floorIndex)

    signal drained(var ball, int floorNumber)
    signal scored(int score, vector2d pos)

    width: tableWidth
    height: tableHeight
    clip: true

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

    onFloorIndexChanged: {
        if (floorIndex >= preloadTo)
            preloadTo = 0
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
        while (found < floorCount && y > offsetOf(found) + floorHeight / 2 + 15)
            found += 1
        while (found > 1 && y < offsetOf(found) - floorHeight / 2 - 15)
            found -= 1
        return found
    }

    function setItem(index, item) {
        const copy = items.slice()
        copy[index - 1] = item
        items = copy
    }

    function jumpTo(index) {
        syncLoad = true
        cameraAnimated = false
        floorIndex = index
        cameraAnimated = true
        settle()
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

    function ensureLoaded(index) {
        if (index <= floorIndex + 1)
            return
        syncLoad = true
        preloadTo = Math.max(preloadTo, Math.min(floorCount, index))
        syncLoad = false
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
        running: !stage.hold
                 && Qt.application.state !== Qt.ApplicationSuspended
                 && Qt.application.state !== Qt.ApplicationHidden
        transform: Scale { yScale: -1 }

        Repeater {
            model: stage.floorCount

            Loader {
                id: slot

                required property int index
                readonly property int floorNumber: index + 1
                readonly property bool current: floorNumber === stage.floorIndex
                property vector2d physicsOffset: Qt.vector2d(0, stage.offsetOf(floorNumber))

                y: stage.offsetOf(floorNumber)
                active: !stage.reloading
                        && (Math.abs(floorNumber - stage.floorIndex) <= 1
                            || (floorNumber > stage.floorIndex && floorNumber <= stage.preloadTo))
                asynchronous: !stage.syncLoad && !current
                source: stage.floorUrl(floorNumber)

                onItemChanged: stage.setItem(floorNumber, item)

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
                }
            }
        }

        BallManager {
            id: ballManager
            dark: !stage.lit
            watching: physics.running
            plunger: stage.plunger
            lowY: stage.floorIndex <= 1 ? -520 : stage.offsetOf(stage.floorIndex - 1) - 520
            highY: stage.offsetOf(Math.min(stage.floorCount, stage.floorIndex + 1)) + 470
        }
    }

    Item {
        id: popupLayer
        anchors.fill: parent
    }

    Component {
        id: popupComponent
        ScorePopup {}
    }
}

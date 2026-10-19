import QtQuick
import "../game"
import "kit.js" as Kit

Item {
    id: root

    property string symbol
    property real size: 48
    property real cx: 0
    property real cy: 0
    property Item target: null
    property var targets: []
    property var owners: []
    readonly property var disc: owners.length > 0 && owners[0] && owners[0].carriesSymbol === true ? owners[0] : null
    readonly property real drawSize: size * Theme.symbolScale
    property int discSide: 1
    readonly property real discLift: disc ? disc.symbolClearance + drawSize * 0.4 : 0
    readonly property point anchor: parent && (targets.length > 0 || target)
        ? Kit.anchorOf(targets.length > 0 ? targets : [target], parent)
        : (disc ? Qt.point(disc.position.x, disc.position.y + discSide * discLift) : Qt.point(cx, cy))
    property string insertState: "off"
    property bool inWorld: true
    property real tableScale: Theme.tableScale
    property color paintColor: Theme.imprint
    property real paintOpacity: disc ? 0.55 : 0.3
    property color lightColor: Theme.amber
    property real readyLow: 0.3
    property real readyHigh: 0.5

    z: disc ? Theme.zElements + 1 : Theme.zArt
    x: anchor.x - size / 2
    y: anchor.y - size / 2
    width: size
    height: size

    function applyState() {
        pulse.stop()
        if (insertState === "ready") {
            glow.opacity = readyLow
            pulse.start()
        } else if (insertState === "lit") {
            glow.opacity = 0.7
        } else if (insertState === "done") {
            glow.opacity = 0.4
        } else {
            glow.opacity = 0
        }
    }

    onInsertStateChanged: applyState()
    Component.onCompleted: applyState()

    Decal {
        symbol: root.symbol
        size: root.size
        color: root.paintColor
        opacity: root.paintOpacity
        cx: root.size / 2
        cy: root.size / 2
        inWorld: root.inWorld
        tableScale: root.tableScale
    }

    Item {
        id: glow
        anchors.fill: parent
        visible: opacity > 0

        LightPool {
            x: root.size / 2 - radius
            y: root.size / 2 - radius
            radius: root.size * 0.55
            color: root.lightColor
            strength: 0.35
        }

        Decal {
            symbol: root.symbol
            size: root.size
            color: root.lightColor
            cx: root.size / 2
            cy: root.size / 2
            inWorld: root.inWorld
            tableScale: root.tableScale
        }
    }

    SequentialAnimation {
        id: pulse
        loops: Animation.Infinite
        NumberAnimation { target: glow; property: "opacity"; from: root.readyLow; to: root.readyHigh; duration: 600; easing.type: Easing.InOutSine }
        NumberAnimation { target: glow; property: "opacity"; from: root.readyHigh; to: root.readyLow; duration: 600; easing.type: Easing.InOutSine }
    }
}

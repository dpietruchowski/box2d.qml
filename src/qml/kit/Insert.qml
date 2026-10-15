import QtQuick
import "../game"

Item {
    id: root

    property string symbol
    property real size: 48
    property real cx: 0
    property real cy: 0
    property string insertState: "off"
    property bool inWorld: true
    property real tableScale: Theme.tableScale
    property color paintColor: Theme.paint
    property real paintOpacity: 0.4
    property color lightColor: Theme.amber

    x: cx - size / 2
    y: cy - size / 2
    width: size
    height: size

    function applyState() {
        pulse.stop()
        if (insertState === "ready") {
            glow.opacity = 0.35
            pulse.start()
        } else if (insertState === "lit") {
            glow.opacity = 1
        } else if (insertState === "done") {
            glow.opacity = 0.6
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
            radius: root.size * 0.9
            color: root.lightColor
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
        NumberAnimation { target: glow; property: "opacity"; from: 0.35; to: 1; duration: 600; easing.type: Easing.InOutSine }
        NumberAnimation { target: glow; property: "opacity"; from: 1; to: 0.35; duration: 600; easing.type: Easing.InOutSine }
    }
}

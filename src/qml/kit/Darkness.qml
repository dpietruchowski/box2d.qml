import QtQuick
import "../game"

Item {
    id: root

    property bool lit: false
    property point lamp: Qt.point(0, 0)
    property real fullRadius: 380
    property real darkOpacity: 0.6
    property real litOpacity: 0.08
    property int fadeMs: 1500
    property bool animate: false

    readonly property real holeRadius: lit ? fullRadius : 0
    property real radius: holeRadius
    readonly property real holeLeft: lamp.x - radius
    readonly property real holeRight: lamp.x + radius
    readonly property real holeBottom: lamp.y - radius
    readonly property real holeTop: lamp.y + radius
    readonly property real spanLeft: Math.max(-218, Math.min(218, holeLeft))
    readonly property real spanRight: Math.max(-218, Math.min(218, holeRight))
    readonly property string key: hex(Theme.night.r) + hex(Theme.night.g) + hex(Theme.night.b)

    opacity: lit ? litOpacity : darkOpacity
    layer.enabled: true

    function hex(channel) {
        const text = Math.round(channel * 255).toString(16)
        return text.length < 2 ? "0" + text : text
    }

    Behavior on opacity {
        enabled: root.animate
        NumberAnimation { duration: root.fadeMs; easing.type: Easing.InOutQuad }
    }

    Behavior on radius {
        enabled: root.animate
        NumberAnimation { duration: root.fadeMs; easing.type: Easing.OutCubic }
    }

    Component.onCompleted: animate = true

    Image {
        x: root.holeLeft
        y: root.holeBottom
        width: root.radius * 2
        height: root.radius * 2
        visible: root.radius > 1
        source: "image://glow/hole/" + root.key + "/100"
        sourceSize: Qt.size(256, 256)
        smooth: true
        asynchronous: false
    }

    Rectangle {
        x: -218
        y: -510
        width: root.spanLeft > -218 ? root.spanLeft + 219 : 0
        height: 1020
        color: Theme.night
    }

    Rectangle {
        x: root.spanRight - 1
        y: -510
        width: root.spanRight < 218 ? 219 - root.spanRight : 0
        height: 1020
        color: Theme.night
    }

    Rectangle {
        x: root.spanLeft
        y: -510
        width: Math.max(0, root.spanRight - root.spanLeft)
        height: Math.max(0, root.holeBottom + 511)
        color: Theme.night
    }

    Rectangle {
        x: root.spanLeft
        y: Math.min(510, root.holeTop) - 1
        width: Math.max(0, root.spanRight - root.spanLeft)
        height: Math.max(0, 511 - root.holeTop)
        color: Theme.night
    }
}

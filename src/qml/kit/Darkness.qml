import QtQuick
import "../game"

Item {
    id: root

    property bool lit: false
    property point lamp: Qt.point(0, 0)
    property real fullRadius: 380
    property real darkOpacity: 0.5
    property real litOpacity: 0.08
    property int fadeMs: 1500
    property bool animate: false

    readonly property real holeRadius: lit ? fullRadius : 0
    property real radius: holeRadius
    readonly property bool open: radius > 1
    readonly property real holeLeft: lamp.x - radius
    readonly property real holeRight: lamp.x + radius
    readonly property real holeBottom: lamp.y - radius
    readonly property real holeTop: lamp.y + radius
    readonly property real spanLeft: open ? clamp(Math.ceil(holeLeft), Theme.fieldLeft, Theme.fieldRight) : Theme.fieldRight
    readonly property real spanRight: open ? clamp(Math.floor(holeRight), spanLeft, Theme.fieldRight) : Theme.fieldRight
    readonly property real spanBottom: clamp(Math.ceil(holeBottom), Theme.fieldBottom, Theme.fieldTop)
    readonly property real spanTop: clamp(Math.floor(holeTop), spanBottom, Theme.fieldTop)
    readonly property string key: hex(Theme.night.r) + hex(Theme.night.g) + hex(Theme.night.b)

    opacity: lit ? litOpacity : darkOpacity

    function clamp(value, low, high) {
        return Math.max(low, Math.min(high, value))
    }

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

    Rectangle {
        x: Theme.fieldLeft
        y: Theme.fieldBottom
        width: root.spanLeft - Theme.fieldLeft
        height: Theme.fieldHeight
        visible: width > 0
        color: Theme.night
    }

    Rectangle {
        x: root.spanRight
        y: Theme.fieldBottom
        width: Theme.fieldRight - root.spanRight
        height: Theme.fieldHeight
        visible: root.open && width > 0
        color: Theme.night
    }

    Rectangle {
        x: root.spanLeft
        y: Theme.fieldBottom
        width: root.spanRight - root.spanLeft
        height: root.spanBottom - Theme.fieldBottom
        visible: root.open && width > 0 && height > 0
        color: Theme.night
    }

    Rectangle {
        x: root.spanLeft
        y: root.spanTop
        width: root.spanRight - root.spanLeft
        height: Theme.fieldTop - root.spanTop
        visible: root.open && width > 0 && height > 0
        color: Theme.night
    }

    Item {
        x: root.spanLeft
        y: root.spanBottom
        width: root.spanRight - root.spanLeft
        height: root.spanTop - root.spanBottom
        visible: root.open
        clip: true

        Image {
            x: root.holeLeft - root.spanLeft
            y: root.holeBottom - root.spanBottom
            width: root.radius * 2
            height: root.radius * 2
            source: "image://glow/hole/" + root.key + "/100"
            sourceSize: Qt.size(256, 256)
            smooth: true
            asynchronous: false
        }
    }
}

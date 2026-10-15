import QtQuick
import "../game"

Item {
    id: root

    property real radius: 40
    property color color: Theme.amber
    property real strength: 0.8
    readonly property string colorKey: hex(color.r) + hex(color.g) + hex(color.b)

    width: radius * 2
    height: radius * 2

    function hex(channel) {
        const text = Math.round(channel * 255).toString(16)
        return text.length < 2 ? "0" + text : text
    }

    Image {
        anchors.fill: parent
        source: "image://glow/" + root.colorKey + "/" + Math.round(root.strength * 100)
        sourceSize: Qt.size(128, 128)
        smooth: true
        asynchronous: false
        cache: true
    }
}

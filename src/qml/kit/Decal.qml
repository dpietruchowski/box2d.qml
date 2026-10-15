import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"

Item {
    id: root

    property string symbol
    property real size: 48
    property color color: Theme.paint
    property real cx: 0
    property real cy: 0
    property bool inWorld: true
    property real tableScale: Theme.tableScale
    readonly property int pixels: Math.max(1, Math.ceil(size * tableScale * Screen.devicePixelRatio))

    x: cx - size / 2
    y: cy - size / 2
    width: size
    height: size

    transform: Scale {
        yScale: root.inWorld ? -1 : 1
        origin.y: root.height / 2
    }

    ColoredSvgProvider {
        id: provider
        icon: root.symbol ? "qrc:/symbols/" + root.symbol + ".svg" : ""
        color: root.color
        width: root.pixels
        height: root.pixels
    }

    Image {
        anchors.fill: parent
        source: provider.svgSource
        visible: provider.svgSource !== ""
        sourceSize: Qt.size(root.pixels, root.pixels)
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: false
        asynchronous: false
    }
}

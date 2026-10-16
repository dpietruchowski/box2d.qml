import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"

Item {
    id: root

    property string symbol
    property real size: 48
    property color color: Theme.imprint
    property real cx: 0
    property real cy: 0
    property Item target: null
    property bool inWorld: true
    property real tableScale: Theme.tableScale
    property real scaleFactor: Theme.symbolScale
    readonly property real drawSize: size * scaleFactor
    readonly property point anchor: target && parent
        ? target.mapToItem(parent, target.width / 2, target.height / 2)
        : Qt.point(cx, cy)

    z: Theme.zArt
    readonly property int pixels: Math.max(1, Math.ceil(drawSize * tableScale * Screen.devicePixelRatio))

    x: anchor.x - drawSize / 2
    y: anchor.y - drawSize / 2
    width: drawSize
    height: drawSize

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

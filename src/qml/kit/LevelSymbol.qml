import QtQuick
import "../game"

Item {
    id: root

    property string symbol
    property real size: 48
    property vector2d at: Qt.vector2d(0, 0)
    property color color: Theme.amber
    property int steps: 3
    property int count: 0
    property rect region: Qt.rect(8, 20, 44, 38)
    property bool grow: false
    property real fillOpacity: 0.6
    property string insertState: count >= steps ? "lit" : "off"
    readonly property real fraction: steps > 0 ? Math.min(count, steps) / steps : 0
    readonly property real drawSize: size * Theme.symbolScale
    readonly property real unit: drawSize / 64
    readonly property real fillLeft: at.x - drawSize / 2 + region.x * unit
    readonly property alias insert: icon
    readonly property real fillBottom: at.y - drawSize / 2 + (64 - region.y - region.height) * unit

    z: Theme.zArt

    Rectangle {
        x: root.grow ? root.fillLeft + root.region.width * (1 - root.fraction) / 2 * root.unit : root.fillLeft
        y: root.fillBottom
        width: root.grow ? root.region.width * root.fraction * root.unit : root.region.width * root.unit
        height: root.grow ? root.region.height * root.unit : root.region.height * root.fraction * root.unit
        radius: 1
        color: root.color
        opacity: root.fillOpacity

        Behavior on width { NumberAnimation { duration: 350; easing.type: Easing.OutQuad } }
        Behavior on height { NumberAnimation { duration: 350; easing.type: Easing.OutQuad } }
    }

    Insert {
        id: icon
        symbol: root.symbol
        size: root.size
        cx: root.at.x
        cy: root.at.y
        insertState: root.insertState
        paintColor: root.color
        lightColor: root.color
    }
}

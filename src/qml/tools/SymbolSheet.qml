import QtQuick
import QtQuick.Window
import "../kit"
import "../game"

Window {
    id: root

    readonly property var options: String(harnessArgs).split(",")
    readonly property int columns: parseInt(options[0]) || 3
    readonly property int offset: parseInt(options[1]) || 0
    readonly property int count: parseInt(options[2]) || symbolNames.length
    readonly property int cellWidth: 280
    readonly property int cellHeight: 100
    readonly property var names: symbolNames.slice(offset, offset + count)

    width: columns * cellWidth + 24
    height: Math.ceil(names.length / columns) * cellHeight + 24
    visible: true
    color: Theme.night
    title: "Symbols"

    Flow {
        x: 12
        y: 12
        width: root.columns * root.cellWidth

        Repeater {
            model: root.names

            delegate: Item {
                id: cell

                required property string modelData

                width: root.cellWidth
                height: root.cellHeight

                Text {
                    text: cell.modelData
                    color: Theme.paint
                    font.pixelSize: 11
                }

                Item {
                    id: floorPanel
                    y: 16
                    width: 216
                    height: 72
                    transform: Scale {
                        yScale: -1
                        origin.y: floorPanel.height / 2
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: Theme.wood
                        radius: 4
                    }

                    Insert { symbol: cell.modelData; size: 56; cx: 36; cy: 36; insertState: "off" }
                    Insert { symbol: cell.modelData; size: 56; cx: 108; cy: 36; insertState: "ready" }
                    Insert { symbol: cell.modelData; size: 56; cx: 180; cy: 36; insertState: "lit" }
                }

                Decal {
                    symbol: cell.modelData
                    size: 28
                    cx: 244
                    cy: 52
                    inWorld: false
                    color: Theme.amber
                }
            }
        }
    }
}

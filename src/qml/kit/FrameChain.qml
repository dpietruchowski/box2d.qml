import QtQuick
import ".."
import "../game"

Item {
    id: chain

    property var points: []
    property bool solid: true
    property int category: 1
    property real mirror: 1
    property real thickness: 4
    property color fillColor: Theme.iron
    property color strokeColor: Theme.brass

    Repeater {
        model: chain.solid ? chain.points.length - 1 : 0

        Wall {
            required property int index
            category: chain.category
            positionA: Qt.vector2d(chain.mirror * chain.points[index][0], chain.points[index][1])
            positionB: Qt.vector2d(chain.mirror * chain.points[index + 1][0], chain.points[index + 1][1])
            thickness: chain.thickness
            fillColor: chain.fillColor
            strokeColor: chain.strokeColor
        }
    }
}

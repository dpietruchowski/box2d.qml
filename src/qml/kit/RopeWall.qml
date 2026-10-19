import QtQuick
import "../game"
import ".."

Wall {
    id: rope

    property color twistColor: Theme.wood
    property real twistSpacing: 5

    thickness: 7
    fillColor: Theme.ochre
    strokeColor: Theme.wood

    Repeater {
        model: Math.floor(rope.segmentLength / rope.twistSpacing)

        Rectangle {
            required property int index

            x: (index + 0.5) * rope.twistSpacing - width / 2
            y: (rope.thickness - height) / 2
            width: 1.5
            height: rope.thickness
            rotation: 40
            color: rope.twistColor
        }
    }
}

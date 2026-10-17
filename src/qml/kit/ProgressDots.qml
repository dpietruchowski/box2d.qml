import QtQuick
import "../game"

Item {
    id: root

    property int n: 3
    property int count: 0
    property real spacing: 21
    property real dotRadius: 7
    property color color: Theme.amber

    width: (n - 1) * spacing + 2 * dotRadius
    height: 2 * dotRadius

    Repeater {
        model: root.n

        Rectangle {
            required property int index

            x: index * root.spacing
            y: 0
            width: root.dotRadius * 2
            height: width
            radius: width / 2
            color: index < root.count ? root.color : Theme.iron
            border.color: Theme.paint
            border.width: 1
        }
    }
}

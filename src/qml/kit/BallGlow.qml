import QtQuick
import "../game"

Item {
    id: root

    property bool dark: false
    property real radius: 70

    x: parent ? parent.width / 2 : 0
    y: parent ? parent.height / 2 : 0
    opacity: dark ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation { duration: 400 }
    }

    LightPool {
        x: -root.radius
        y: -root.radius
        radius: root.radius
        color: Theme.amber
        strength: 0.5
    }
}

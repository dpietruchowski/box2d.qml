import QtQuick
import "../game"

Item {
    id: dot

    property real radius: 5
    property color fillColor: Theme.wood
    property color strokeColor: Theme.brass

    width: radius * 2
    height: radius * 2

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: dot.strokeColor
        border.width: 1.2
        border.color: dot.fillColor
        antialiasing: true
    }

    Rectangle {
        anchors.centerIn: parent
        width: dot.radius * 0.8
        height: width
        radius: width / 2
        color: dot.fillColor
        antialiasing: true
    }
}

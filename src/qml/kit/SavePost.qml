import QtQuick
import Pinball 1.0
import "../game"

Item {
    id: root

    property vector2d position: Qt.vector2d(0, -470)
    property real radius: 9
    property bool ending: false
    property real glow: 0.6
    property real rise: 0

    z: Theme.zArt

    Component.onCompleted: {
        GameSound.play("ball_save")
        riseIn.start()
    }

    Rectangle {
        x: root.position.x - width / 2
        y: root.position.y - height / 2
        width: root.radius * 6 * root.rise
        height: width
        radius: width / 2
        color: Theme.amber
        opacity: root.glow * 0.45
    }

    Rectangle {
        x: root.position.x - width / 2
        y: root.position.y - height / 2
        width: root.radius * 2 * root.rise
        height: width
        radius: width / 2
        color: root.glow > 0.3 ? Theme.amber : Theme.brass
        border.color: Theme.paint
        border.width: 1.5
    }

    NumberAnimation {
        id: riseIn
        target: root
        property: "rise"
        from: 0
        to: 1
        duration: 160
        easing.type: Easing.OutBack
    }

    SequentialAnimation {
        running: root.ending
        loops: Animation.Infinite
        NumberAnimation { target: root; property: "glow"; to: 0.1; duration: 160 }
        NumberAnimation { target: root; property: "glow"; to: 0.8; duration: 160 }
    }
}

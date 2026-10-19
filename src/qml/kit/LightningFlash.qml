import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"

Item {
    id: root

    property int minMs: 12000
    property int maxMs: 25000
    property real peak: 0.5
    property color color: Theme.text
    property rect area: Qt.rect(Theme.fieldLeft, Theme.fieldBottom, Theme.fieldWidth, Theme.fieldHeight)

    signal flashed()
    signal thundered()

    function schedule() {
        idle.interval = minMs + Math.round(Math.random() * Math.max(0, maxMs - minMs))
        idle.restart()
    }

    function strike() {
        flash.restart()
        flashed()
        thunder.interval = 600 + Math.round(Math.random() * 900)
        thunder.restart()
    }

    onEnabledChanged: enabled ? schedule() : idle.stop()
    Component.onCompleted: if (enabled) schedule()

    Rectangle {
        id: layer
        x: root.area.x
        y: root.area.y
        width: root.area.width
        height: root.area.height
        color: root.color
        opacity: 0
        visible: opacity > 0
    }

    SequentialAnimation {
        id: flash
        NumberAnimation { target: layer; property: "opacity"; to: root.peak; duration: 60 }
        NumberAnimation { target: layer; property: "opacity"; to: root.peak * 0.3; duration: 60 }
        NumberAnimation { target: layer; property: "opacity"; to: root.peak * 0.8; duration: 40 }
        NumberAnimation { target: layer; property: "opacity"; to: 0; duration: 140; easing.type: Easing.OutQuad }
    }

    SimTimer {
        id: idle
        onTriggered: {
            root.strike()
            root.schedule()
        }
    }

    SimTimer {
        id: thunder
        onTriggered: {
            GameSound.play("thunder")
            root.thundered()
        }
    }
}

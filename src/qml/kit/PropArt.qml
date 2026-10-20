import QtQuick
import QtQuick.Window
import "../game"
import "kit.js" as Kit

Item {
    id: view

    property vector2d position: Qt.vector2d(0, 0)
    property real angle: 0
    property real artWidth: 48
    property real artHeight: 48
    property string image
    property color lightColor: Theme.amber
    property bool shadow: !/(_inlay|_rug)$/.test(image)
    property real shadowDistance: 4
    property real shakeDistance: 3
    property real swing: 0
    property vector2d pivot: Qt.vector2d(0, 0)
    property real sway: 0
    property real swingPeak: 0
    readonly property alias box: artBox

    function hit(at) {
        const d = Kit.rotate(position.x - at.x, position.y - at.y, -angle)
        const len = d.length()
        nudge.x = len > 0 ? d.x / len * shakeDistance : 0
        nudge.y = len > 0 ? d.y / len * shakeDistance : 0
        hitAnimation.restart()
        if (swing > 0) {
            swingPeak = (at.x < position.x ? 1 : -1) * swing
            swingAnimation.restart()
        }
    }

    function glow() {
        flashAnimation.restart()
    }

    x: position.x
    y: position.y
    rotation: angle * 180 / Math.PI

    Item {
        transform: Rotation {
            origin.x: view.pivot.x
            origin.y: view.pivot.y
            angle: view.sway
        }

        Item {
            id: artBox

            x: -view.artWidth / 2
            y: -view.artHeight / 2
            width: view.artWidth
            height: view.artHeight
            transform: Translate { id: nudge }

            Image {
                id: shadowImage
                readonly property vector2d offset: Kit.rotate(view.shadowDistance, -view.shadowDistance, -view.angle)
                x: offset.x
                y: offset.y
                width: parent.width
                height: parent.height
                visible: view.shadow && view.image !== ""
                opacity: 0.4
                source: visible ? "qrc:/art/shadow/" + view.image + ".svg" : ""
                sourceSize: artImage.sourceSize
                smooth: true
                asynchronous: false
                transform: Scale { yScale: -1; origin.y: shadowImage.height / 2 }
            }

            Image {
                id: artImage
                anchors.fill: parent
                visible: view.image !== ""
                source: view.image !== "" ? "qrc:/art/" + view.image + ".svg" : ""
                sourceSize: Qt.size(Math.ceil(view.artWidth * Theme.tableScale * Screen.devicePixelRatio),
                                    Math.ceil(view.artHeight * Theme.tableScale * Screen.devicePixelRatio))
                smooth: true
                asynchronous: false
                transform: Scale { yScale: -1; origin.y: artImage.height / 2 }
            }

            LightPool {
                id: flash
                x: view.artWidth / 2 - radius
                y: view.artHeight / 2 - radius
                radius: Math.max(view.artWidth, view.artHeight) * 0.75
                color: view.lightColor
                strength: 0.6
                opacity: 0
                visible: opacity > 0
            }
        }
    }

    SequentialAnimation {
        id: flashAnimation
        NumberAnimation { target: flash; property: "opacity"; to: 0.9; duration: 40 }
        NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 280; easing.type: Easing.OutQuad }
    }

    ParallelAnimation {
        id: hitAnimation

        SequentialAnimation {
            NumberAnimation { target: flash; property: "opacity"; to: 0.9; duration: 40 }
            NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 280; easing.type: Easing.OutQuad }
        }
        SequentialAnimation {
            NumberAnimation { target: artBox; property: "scale"; to: 1.07; duration: 50 }
            NumberAnimation { target: artBox; property: "scale"; to: 1; duration: 240; easing.type: Easing.OutBack }
        }
        NumberAnimation { target: nudge; properties: "x,y"; to: 0; duration: 360; easing.type: Easing.OutElastic }
    }

    SequentialAnimation {
        id: swingAnimation
        NumberAnimation { target: view; property: "sway"; to: view.swingPeak; duration: 140; easing.type: Easing.OutQuad }
        NumberAnimation { target: view; property: "sway"; to: -0.6 * view.swingPeak; duration: 380; easing.type: Easing.InOutSine }
        NumberAnimation { target: view; property: "sway"; to: 0.35 * view.swingPeak; duration: 340; easing.type: Easing.InOutSine }
        NumberAnimation { target: view; property: "sway"; to: -0.15 * view.swingPeak; duration: 320; easing.type: Easing.InOutSine }
        NumberAnimation { target: view; property: "sway"; to: 0; duration: 320; easing.type: Easing.InOutSine }
    }
}

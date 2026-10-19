import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: pickup

    property vector2d position: Qt.vector2d(0, 0)
    property real angle: 0
    property real artWidth: 40
    property real artHeight: 40
    property string image
    property color lightColor: Theme.amber
    property real radius: Math.max(artWidth, artHeight) / 2
    property bool present: true
    property string questId
    property var floor: null
    readonly property alias artItem: art
    readonly property bool shown: present || vanish.running

    signal collected()

    function collect() {
        if (!present || vanish.running)
            return
        appear.stop()
        vanish.restart()
        Kit.report(pickup)
        collected()
    }

    function simulateHit() {
        collect()
    }

    function restore() {
        vanish.stop()
        art.opacity = 1
        art.scale = 1
        halo.scale = 1
    }

    onPresentChanged: {
        if (!present)
            return
        restore()
        appear.restart()
    }

    Component.onCompleted: Kit.enroll(pickup)

    Body {
        type: Body.Static
        position: pickup.position

        fixtures: [
            Fixture {
                sensor: true
                shape: CircleShape {
                    radius: pickup.radius
                    fillColor: Theme.clear
                    strokeColor: Theme.clear
                }
            }
        ]

        onBeginContact: (own, other) => {
            if (pickup.present && Kit.isBall(other.body))
                pickup.collect()
        }
    }

    LightPool {
        id: halo
        visible: pickup.shown
        radius: Math.max(pickup.artWidth, pickup.artHeight) * 0.8
        x: pickup.position.x - radius
        y: pickup.position.y - radius
        color: pickup.lightColor
        strength: 0.4
        opacity: art.opacity * breath.level

        QtObject {
            id: breath
            property real level: 0.6
        }

        SequentialAnimation {
            running: pickup.present
            loops: Animation.Infinite
            NumberAnimation { target: breath; property: "level"; to: 1; duration: 700; easing.type: Easing.InOutSine }
            NumberAnimation { target: breath; property: "level"; to: 0.5; duration: 700; easing.type: Easing.InOutSine }
        }
    }

    PropArt {
        id: art
        visible: pickup.shown
        position: pickup.position
        angle: pickup.angle
        artWidth: pickup.artWidth
        artHeight: pickup.artHeight
        image: pickup.image
        lightColor: pickup.lightColor
    }

    ParallelAnimation {
        id: appear
        ScriptAction { script: art.glow() }
        NumberAnimation { target: art; property: "scale"; from: 0.3; to: 1; duration: 520; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
        NumberAnimation { target: art; property: "opacity"; from: 0; to: 1; duration: 200 }
        NumberAnimation { target: halo; property: "scale"; from: 2.2; to: 1; duration: 650; easing.type: Easing.OutCubic }
    }

    ParallelAnimation {
        id: vanish
        ScriptAction { script: art.glow() }
        NumberAnimation { target: art; property: "scale"; from: 1; to: 1.6; duration: 420; easing.type: Easing.OutCubic }
        NumberAnimation { target: halo; property: "scale"; from: 1; to: 1.8; duration: 420; easing.type: Easing.OutCubic }
        NumberAnimation { target: art; property: "opacity"; from: 1; to: 0; duration: 420; easing.type: Easing.InQuad }
    }
}

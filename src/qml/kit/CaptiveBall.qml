import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "kit.js" as Kit

Item {
    id: root

    property vector2d position: Qt.vector2d(0, 0)
    property real angle: 0
    property real channelLength: 150
    property real channelWidth: 22
    property real wallThickness: 4
    property real ballRadius: 8
    property real startX: 12
    property real stopperX: 24
    property bool released: false
    property int rearmMs: 0
    property string questId
    property string symbol
    property string insertState: "off"
    property real insertSize: 44
    property var floor: null
    property string ringSound: "bong"
    property real mouthPostRadius: 0
    property real mouthPostOffset: channelWidth / 2
    readonly property bool complete: _done
    readonly property alias ball: captiveBall

    property bool _done: false

    signal rang()

    function worldPoint(x, y) {
        const p = Kit.rotate(x, y, root.angle)
        return Qt.vector2d(root.position.x + p.x, root.position.y + p.y)
    }

    function release() {
        root.released = true
    }

    function ring() {
        if (root._done)
            return
        root._done = true
        Kit.report(root)
        root.rang()
        GameSound.play(root.ringSound)
        if (root.rearmMs > 0)
            rearm.restart()
    }

    function simulateHit() {
        root.ring()
    }

    Component.onCompleted: Kit.enroll(root)

    SimTimer {
        id: rearm
        interval: root.rearmMs
        onTriggered: root._done = false
    }

    Item {
        x: root.position.x
        y: root.position.y
        rotation: root.angle * 180 / Math.PI

        Item {
            id: channelMid
            x: root.channelLength / 2
            y: 0
        }

        Insert {
            visible: root.symbol !== ""
            symbol: root.symbol
            size: root.insertSize
            target: channelMid
            insertState: root.insertState
        }
    }

    Body {
        id: channelTop
        type: Body.Static
        position: root.worldPoint(root.channelLength / 2, root.channelWidth / 2 + root.wallThickness / 2)
        angle: root.angle
        fixtures: [
            Fixture {
                friction: 0.2
                restitution: 0.2
                shape: BoxShape {
                    width: root.channelLength
                    height: root.wallThickness
                    fillColor: Theme.iron
                    strokeColor: Theme.brass
                    strokeWidth: 1
                }
            }
        ]
    }

    Body {
        id: channelBottom
        type: Body.Static
        position: root.worldPoint(root.channelLength / 2, -(root.channelWidth / 2 + root.wallThickness / 2))
        angle: root.angle
        fixtures: [
            Fixture {
                friction: 0.2
                restitution: 0.2
                shape: BoxShape {
                    width: root.channelLength
                    height: root.wallThickness
                    fillColor: Theme.iron
                    strokeColor: Theme.brass
                    strokeWidth: 1
                }
            }
        ]
    }

    Body {
        id: channelEnd
        type: Body.Static
        position: root.worldPoint(root.channelLength + root.wallThickness / 2, 0)
        angle: root.angle
        fixtures: [
            Fixture {
                friction: 0.2
                restitution: 0.2
                shape: BoxShape {
                    width: root.wallThickness
                    height: root.channelWidth + 2 * root.wallThickness
                    fillColor: Theme.iron
                    strokeColor: Theme.brass
                    strokeWidth: 1
                }
            }
        ]
    }

    Repeater {
        model: root.mouthPostRadius > 0 ? [1, -1] : []

        RubberPost {
            required property int modelData
            position: root.worldPoint(0, modelData * root.mouthPostOffset)
            radius: root.mouthPostRadius
        }
    }

    Loader {
        active: !root.released
        sourceComponent: Body {
            type: Body.Static
            position: root.worldPoint(root.stopperX, 0)
            angle: root.angle
            fixtures: [
                Fixture {
                    friction: 0.2
                    restitution: 0.2
                    shape: BoxShape {
                        width: root.wallThickness
                        height: root.channelWidth
                        fillColor: Theme.wood
                        strokeColor: Theme.brass
                        strokeWidth: 1
                    }
                }
            ]
        }
    }

    Body {
        id: captiveBall
        readonly property bool isCaptive: true
        type: Body.Dynamic
        position: root.worldPoint(root.startX, 0)
        angle: root.angle
        fixtures: [
            Fixture {
                density: 1.0
                friction: Physics.steelFriction
                restitution: Physics.captiveRestitution
                shape: CircleShape {
                    radius: root.ballRadius
                    fillColor: Theme.ochre
                    strokeColor: Theme.paint
                    strokeWidth: 1
                }
            }
        ]
    }

    Body {
        id: endSensor
        type: Body.Static
        position: root.worldPoint(root.channelLength - root.ballRadius, 0)
        angle: root.angle
        fixtures: [
            Fixture {
                sensor: true
                shape: BoxShape {
                    width: root.ballRadius
                    height: root.channelWidth
                    fillColor: "transparent"
                    strokeColor: "transparent"
                    strokeWidth: 0
                }
            }
        ]

        onBeginContact: (own, other) => {
            if (other.body === captiveBall)
                root.ring()
        }
    }
}

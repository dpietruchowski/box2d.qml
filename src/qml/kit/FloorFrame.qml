import QtQuick
import Box2D 1.0
import "../game"
import ".."

Item {
    id: frame

    property int floorIndex: 1
    property int entrySide: 0
    property bool plungerLane: false
    property int stairsSide: 0
    property bool stairsOpen: false
    property bool stairsAnnounce: false
    property bool leftActive: false
    property bool rightActive: false
    property int arrowStep: 0
    readonly property var plunger: plungerLoader.item ? plungerLoader.item.plunger : null

    readonly property var theme: Theme.floors[Math.max(1, Math.min(10, floorIndex))]
    readonly property color tone: theme.floorTone
    readonly property color accent: theme.accent
    readonly property real boostSpeed: 1400
    readonly property real holeHalfWidth: 50
    readonly property real stairsCatchWidth: 100
    readonly property real stairsCatchHeight: 110
    readonly property real hatchBounce: 0.5
    readonly property real hatchSenseDepth: 90
    readonly property real valveY: -150
    readonly property real valveKick: 220
    readonly property real valveLift: 560
    readonly property bool hasAbove: floorIndex < 10
    readonly property bool hasBelow: floorIndex > 1
    readonly property bool stairsPassage: stairsSide !== 0 && stairsOpen && hasAbove
    readonly property vector2d entryPoint: Qt.vector2d(entrySide * 200, -372)
    readonly property vector2d hatchPoint: Qt.vector2d(0, 410)
    readonly property vector2d launchPoint: Qt.vector2d(200, -358)

    signal slingFired(int score, vector2d pos)
    signal drained(var ball)
    signal climbed(var ball)

    function p(x, y) { return Qt.vector2d(x, y) }

    function isBall(body) {
        return body && body.isBall === true
    }

    Rectangle {
        x: -220
        y: -440
        width: 440
        height: 880
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.darker(frame.tone, 1.6) }
            GradientStop { position: 1.0; color: frame.tone }
        }
    }

    Repeater {
        model: 15
        Rectangle {
            required property int index
            x: -220
            y: -440 + (index + 1) * 55
            width: 440
            height: 2
            color: Theme.night
            opacity: 0.22
        }
    }

    Image {
        x: -220
        y: -440
        width: 440
        height: 880
        source: "image://glow/hole/000000/55"
        sourceSize: Qt.size(128, 128)
        smooth: true
        asynchronous: false
    }

    Wall { positionA: frame.p(-220, -440); positionB: frame.p(-220, 440) }
    Wall { positionA: frame.p( 220, -440); positionB: frame.p( 220, 440) }

    Repeater {
        model: [-1, 1]
        Item {
            id: topSide

            required property int modelData
            readonly property bool open: frame.stairsPassage && frame.stairsSide === modelData

            Wall {
                positionA: frame.p(topSide.modelData * (frame.hasAbove ? frame.holeHalfWidth : 0), 440)
                positionB: frame.p(topSide.modelData * 180, 440)
            }

            Loader {
                active: !topSide.open
                sourceComponent: Wall {
                    positionA: frame.p(topSide.modelData * 180, 440)
                    positionB: frame.p(topSide.modelData * 220, 440)
                }
            }
        }
    }

    Repeater {
        model: [-1, 1]
        Wall {
            required property int modelData
            readonly property bool lane: modelData === frame.entrySide || (modelData === 1 && frame.plungerLane)
            positionA: frame.p(modelData * frame.holeHalfWidth, -440)
            positionB: lane ? frame.p(modelData * 180, -414) : frame.p(modelData * 220, -410)
        }
    }

    Decal {
        visible: frame.hasAbove
        symbol: "hatch"
        size: 44
        cx: 0
        cy: 415
        color: Theme.paint
        opacity: 0.5
    }

    Loader {
        active: frame.entrySide !== 0
        sourceComponent: Item {
            readonly property int s: frame.entrySide
            Wall { positionA: frame.p(s * 180, -440); positionB: frame.p(s * 180, -120) }
            Body {
                type: Body.Static
                position: frame.p(s * 200, frame.valveY)
                fixtures: [
                    Fixture {
                        sensor: true
                        shape: BoxShape {
                            width: 32; height: 24
                            fillColor: Theme.clear; strokeColor: Theme.clear
                        }
                    }
                ]
                onBeginContact: (own, other) => {
                    const b = other.body
                    if (!frame.isBall(b))
                        return
                    if (b.velocity.y <= 0) {
                        b.position = Qt.vector2d(s * 200, b.position.y)
                        b.velocity = Qt.vector2d(-s * frame.valveKick, Math.max(frame.valveLift, -b.velocity.y * frame.hatchBounce))
                    }
                    valveFlash.restart()
                }
            }
            Insert {
                symbol: "chevron"
                size: 24
                cx: s * 200
                cy: frame.valveY
                insertState: valveFlash.running ? "lit" : "ready"
            }
            Timer { id: valveFlash; interval: 300 }
            Body {
                type: Body.Static
                position: frame.p(s * 200, -420)
                fixtures: [
                    Fixture {
                        sensor: true
                        shape: BoxShape {
                            width: 36; height: 60
                            fillColor: Theme.clear; strokeColor: Theme.clear
                        }
                    }
                ]
                Text {
                    anchors.centerIn: parent
                    text: "▲"
                    color: Theme.amber
                    opacity: 0.5
                    font.pixelSize: 20
                    transform: Scale { yScale: -1; origin.y: 12 }
                }
                onBeginContact: (own, other) => {
                    const b = other.body
                    if (frame.isBall(b)) {
                        b.position = Qt.vector2d(s * 200, b.position.y)
                        b.velocity = Qt.vector2d(0, frame.boostSpeed)
                    }
                }
            }
        }
    }

    Loader {
        id: plungerLoader
        active: frame.plungerLane
        sourceComponent: Item {
            property alias plunger: piston
            Wall { positionA: frame.p(180, -440); positionB: frame.p(180, 240) }
            Wall { positionA: frame.p(180, -440); positionB: frame.p(220, -440) }
            Gate {
                hingePosition: frame.p(220, 305)
                side: -1
                length: 48
                restAngle: 0.45
                closeTorque: 0.1
            }
            Plunger {
                id: piston
                objectName: "plunger"
                restPosition: frame.p(200, -380)
                travel: 40
                launchSpeed: 18
                minLaunchSpeed: 9
            }
        }
    }

    Loader {
        active: !(frame.stairsPassage && frame.stairsSide === 1)
        sourceComponent: CurvedRamp {
            center: frame.p(120, 340); radius: 100
            startAngle: 0; endAngle: Math.PI / 2; segments: 8
        }
    }
    Loader {
        active: !(frame.stairsPassage && frame.stairsSide === -1)
        sourceComponent: CurvedRamp {
            center: frame.p(-120, 340); radius: 100
            startAngle: Math.PI / 2; endAngle: Math.PI; segments: 8
        }
    }

    Loader {
        active: frame.stairsPassage
        sourceComponent: Wall {
            positionA: frame.p(frame.stairsSide * 140, 396)
            positionB: frame.p(frame.stairsSide * 180, 440)
        }
    }

    Loader {
        active: frame.stairsSide !== 0
        sourceComponent: Insert {
            symbol: "stairs"
            size: 44
            cx: frame.stairsSide * (220 - frame.stairsCatchWidth / 2)
            cy: 440 - frame.stairsCatchHeight / 2
            insertState: frame.stairsAnnounce ? "lit" : (frame.stairsOpen ? "ready" : "off")
        }
    }

    Repeater {
        model: frame.stairsSide !== 0 ? 3 : 0
        Insert {
            required property int index
            symbol: "chevron"
            size: 24
            cx: frame.stairsSide * 200
            cy: 230 + index * 40
            insertState: !frame.stairsOpen ? "off" : (frame.arrowStep === index ? "lit" : "ready")
        }
    }

    Timer {
        interval: 270
        repeat: true
        running: frame.stairsOpen && frame.stairsSide !== 0
        onTriggered: frame.arrowStep = (frame.arrowStep + 1) % 3
    }

    Loader {
        active: frame.stairsSide !== 0 && frame.stairsOpen
        sourceComponent: Body {
            type: Body.Static
            position: frame.p(frame.stairsSide * (220 - frame.stairsCatchWidth / 2), 440 - frame.stairsCatchHeight / 2)
            fixtures: [
                Fixture {
                    sensor: true
                    shape: BoxShape {
                        width: frame.stairsCatchWidth; height: frame.stairsCatchHeight
                        fillColor: Theme.clear; strokeColor: Theme.clear
                    }
                }
            ]
            onBeginContact: (own, other) => {
                const b = other.body
                if (!frame.isBall(b) || b.velocity.y <= 0)
                    return
                if (frame.stairsPassage) {
                    b.position = Qt.vector2d(frame.stairsSide * 200, b.position.y)
                    b.velocity = Qt.vector2d(0, frame.boostSpeed)
                }
                frame.climbed(b)
            }
        }
    }

    Loader {
        active: frame.hasAbove
        sourceComponent: Item {
            id: hatch

            readonly property real lidY: 434
            readonly property real lidThickness: 4
            property var falling: []
            property bool open: false

            function localY(ball) {
                return ball.position.y - sense.worldPosition.y + sense.position.y
            }

            function update() {
                const clearY = lidY - lidThickness / 2 - 12
                falling = falling.filter(b => b && b.position && localY(b) > clearY)
                open = falling.length > 0
            }

            Body {
                type: Body.Static
                position: frame.p(0, hatch.lidY)
                fixtures: [
                    Fixture {
                        sensor: hatch.open
                        friction: 0.5
                        restitution: 0.3
                        shape: BoxShape {
                            width: 2 * frame.holeHalfWidth
                            height: hatch.lidThickness
                            fillColor: hatch.open ? Theme.clear : Theme.iron
                            strokeColor: Theme.brass
                            strokeWidth: 1
                        }
                    }
                ]
            }

            Body {
                id: sense
                type: Body.Static
                position: frame.p(0, 426 + frame.hatchSenseDepth / 2)
                fixtures: [
                    Fixture {
                        sensor: true
                        shape: BoxShape {
                            width: 2 * frame.holeHalfWidth; height: frame.hatchSenseDepth
                            fillColor: Theme.clear; strokeColor: Theme.clear
                        }
                    }
                ]
                onBeginContact: (own, other) => {
                    const b = other.body
                    if (!frame.isBall(b) || hatch.localY(b) <= hatch.lidY + hatch.lidThickness / 2)
                        return
                    if (hatch.falling.indexOf(b) < 0)
                        hatch.falling = hatch.falling.concat([b])
                    hatch.update()
                }
                onEndContact: (own, other) => {
                    const b = other.body
                    hatch.falling = hatch.falling.filter(f => f !== b)
                    hatch.update()
                }
            }

            Timer {
                interval: 30
                repeat: true
                running: hatch.falling.length > 0
                onTriggered: hatch.update()
            }
        }
    }

    Body {
        type: Body.Static
        position: frame.hasBelow ? frame.p(0, -452) : frame.p(0, -480)
        fixtures: [
            Fixture {
                sensor: true
                shape: BoxShape {
                    width: frame.hasBelow ? 2 * frame.holeHalfWidth : 2 * frame.holeHalfWidth + 40
                    height: frame.hasBelow ? 24 : 60
                    fillColor: Theme.clear; strokeColor: Theme.clear
                }
            }
        ]
        onBeginContact: (own, other) => {
            if (frame.isBall(other.body))
                frame.drained(other.body)
        }
    }

    Slingshot { side: 1;  position: frame.p(-150, -200); legHeight: 80
                onFired: (s) => frame.slingFired(s, position) }
    Slingshot { side: -1; position: frame.p( 150, -200); legHeight: 80
                onFired: (s) => frame.slingFired(s, position) }

    Wall { positionA: frame.p(frame.entrySide < 0 ? -180 : -220, frame.entrySide < 0 ? -280.59 : -258.73); positionB: frame.p(-91.64, -328.86) }
    Wall { positionA: frame.p(frame.plungerLane || frame.entrySide > 0 ? 180 : 220, frame.plungerLane || frame.entrySide > 0 ? -280.59 : -258.73); positionB: frame.p(91.64, -328.86) }

    Flipper {
        side: 1
        pivotPosition: frame.p(-95, -335)
        flipperLength: 78
        lowerAngle: -0.5
        upperAngle: 0.5
        motorSpeed: frame.leftActive ? 30 : -15
    }
    Flipper {
        side: -1
        pivotPosition: frame.p(95, -335)
        flipperLength: 78
        lowerAngle: -0.5
        upperAngle: 0.5
        motorSpeed: frame.rightActive ? -30 : 15
    }
}

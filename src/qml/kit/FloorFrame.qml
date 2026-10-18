import QtQuick
import Box2D 1.0
import "../game"
import ".."
import "kit.js" as Kit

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
    property bool savePost: false
    property bool saveEnding: false
    readonly property var plunger: entryLane.plunger

    readonly property var theme: Theme.floors[Math.max(1, Math.min(10, floorIndex))]
    readonly property color tone: theme.floorTone
    readonly property color accent: theme.accent
    readonly property real mirror: entrySide !== 0 ? entrySide : 1
    readonly property bool hasAbove: floorIndex < 10
    readonly property bool hasBelow: floorIndex > 1
    readonly property bool stairsPassage: stairsSide !== 0 && stairsOpen && hasAbove
    readonly property bool leftEntry: entrySide === -1
    readonly property bool rightEntry: entrySide === 1
    readonly property vector2d launchPoint: Qt.vector2d(200, -438)
    readonly property vector2d entryPoint: entrySide === 0 ? launchPoint : Qt.vector2d(mirror * 198, -70)
    readonly property vector2d stairsExit: Qt.vector2d(-mirror * 198, 500)
    readonly property vector2d stairsMouth: stairsLane.mouth
    readonly property vector2d stairsIcon: stairsLane.iconSpot
    readonly property vector2d hatchSpot: Qt.vector2d(0, 462)

    readonly property rect field: Qt.rect(-218, -510, 436, 1020)
    readonly property real wallThickness: 4
    readonly property real entryKick: 1500
    readonly property real ballRadius: 12
    readonly property var flippers: [
        { name: "left", side: 1, pivot: Qt.vector2d(-88, -405), length: 84, lower: -0.62, upper: 0.5 },
        { name: "right", side: -1, pivot: Qt.vector2d(88, -405), length: 84, lower: -0.5, upper: 0.62 }
    ]

    readonly property var topStairsSide: [[-169.0, 494.9], [-157.5, 500.5], [-145.4, 504.7], [-132.8, 507.2], [-120.0, 508.0], [-18, 508]]
    readonly property var topEntrySide: [[18, 508], [120, 508], [132.8, 507.2], [145.4, 504.7], [157.5, 500.5], [169.0, 494.9], [179.7, 487.7], [189.3, 479.3], [197.7, 469.7], [204.9, 459.0]]

    signal slingFired(int score, vector2d pos)
    signal drained(var ball)
    signal climbed(var ball)

    function p(x, y) {
        return Qt.vector2d(x, y)
    }

    function chargeKickback() {
        lowerPlayfield.chargeKickbacks()
    }

    Rectangle {
        x: frame.field.x
        y: frame.field.y
        width: frame.field.width
        height: frame.field.height
        color: frame.tone
    }

    Repeater {
        model: 18
        Rectangle {
            required property int index
            x: frame.field.x
            y: frame.field.y + (index + 1) * 55
            width: frame.field.width
            height: 2
            color: Theme.night
            opacity: 0.22
        }
    }

    FrameChain { mirror: frame.mirror; points: frame.topStairsSide }
    FrameChain { mirror: frame.mirror; points: frame.topEntrySide }

    Loader {
        active: frame.hasAbove
        sourceComponent: Gate {
            hingePosition: frame.p(-18, 508)
            side: -1
            length: 36
            restAngle: Math.PI
            closeTorque: 0.2
        }
    }

    Loader {
        active: !frame.hasAbove
        sourceComponent: Wall {
            positionA: frame.p(-18, 508)
            positionB: frame.p(18, 508)
            thickness: frame.wallThickness
        }
    }

    Decal {
        visible: frame.hasAbove
        symbol: "hatch"
        size: 38
        cx: frame.hatchSpot.x
        cy: frame.hatchSpot.y
        color: Theme.imprint
        opacity: 0.5
    }

    StairsLane {
        id: stairsLane
        frame: frame
    }

    EntryLane {
        id: entryLane
        frame: frame
        plungerLane: frame.plungerLane
    }

    LowerPlayfield {
        id: lowerPlayfield
        frame: frame
    }
}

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
    readonly property real fieldTop: Theme.fieldTop
    readonly property vector2d launchPoint: Qt.vector2d(230, -438)
    readonly property vector2d entryPoint: entrySide === 0 ? launchPoint : lift(mirror * 230, -70)
    readonly property vector2d stairsExit: lift(-mirror * 230, 500)
    readonly property vector2d stairsMouth: stairsLane.mouth
    readonly property vector2d stairsIcon: stairsLane.iconSpot
    readonly property alias stairsArt: stairsLane.art
    readonly property var inlaneGuide: lowerPlayfield.inlaneGuide
    readonly property var flipperBodies: lowerPlayfield.flipperBodies
    readonly property bool leftKickbackCharged: lowerPlayfield.leftCharged
    readonly property bool rightKickbackCharged: lowerPlayfield.rightCharged
    readonly property vector2d hatchSpot: lift(0, 462)
    readonly property vector2d hatchDrop: lift(0, 410)

    readonly property rect field: Qt.rect(Theme.fieldLeft, Theme.fieldBottom, Theme.fieldWidth, Theme.fieldHeight)
    readonly property real wallThickness: 4
    readonly property real entryKick: 1500
    readonly property real ballRadius: 12
    readonly property var flippers: [
        { name: "left", side: 1, pivot: Qt.vector2d(-92, -405), length: 88, lower: -0.62, upper: 0.5 },
        { name: "right", side: -1, pivot: Qt.vector2d(92, -405), length: 88, lower: -0.5, upper: 0.62 }
    ]

    readonly property var topStairsSide: Kit.liftPoints([[-152.0, 508.0], [-18, 508]], fieldTop)
    readonly property var topStairsCorner: Kit.liftPoints([[-201.0, 494.9], [-189.5, 500.5], [-177.4, 504.7], [-164.8, 507.2], [-152.0, 508.0]], fieldTop)
    readonly property var topStairsOpening: Kit.liftPoints([[-200, 508], [-152.0, 508.0]], fieldTop)
    readonly property var topEntrySide: Kit.liftPoints([[18, 508], [152, 508], [164.8, 507.2], [177.4, 504.7], [189.5, 500.5], [201.0, 494.9], [211.7, 487.7], [221.3, 479.3], [229.7, 469.7], [236.9, 459.0]], fieldTop)

    signal slingFired(int score, vector2d pos)
    signal drained(var ball)
    signal climbed(var ball)

    function p(x, y) {
        return Qt.vector2d(x, y)
    }

    function lift(x, y) {
        return Qt.vector2d(x, Kit.liftY(y, fieldTop))
    }

    function liftPoints(points) {
        return Kit.liftPoints(points, fieldTop)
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
        model: Math.floor(frame.field.height / 55)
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

    FrameChain { mirror: frame.mirror; points: frame.topStairsSide; startJoined: true }
    FrameChain { mirror: frame.mirror; points: frame.topStairsCorner; solid: !frame.stairsPassage; startJoined: true; endJoined: true }
    FrameChain { mirror: frame.mirror; points: frame.topStairsOpening; solid: frame.stairsPassage; endJoined: true }
    FrameChain { mirror: frame.mirror; points: frame.topEntrySide; endJoined: true }

    Loader {
        active: frame.hasAbove
        sourceComponent: Gate {
            hingePosition: frame.lift(-18, 508)
            side: -1
            length: 36
            restAngle: Math.PI
            closeTorque: 0.2
        }
    }

    Loader {
        active: !frame.hasAbove
        sourceComponent: Wall {
            positionA: frame.lift(-18, 508)
            positionB: frame.lift(18, 508)
            thickness: frame.wallThickness
        }
    }

    PropArt {
        visible: frame.hasAbove
        position: frame.hatchSpot
        artWidth: 40
        artHeight: 32
        image: "hatch"
        opacity: 0.85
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

    WireReturn {
        frame: frame
        shoulder: stairsLane.shoulder
    }
}

import QtQuick

// Top section. The ball arrives through the right lane from below and
// falls back through the drain between the flippers. The jackpot saucer
// at the top pays the most on the table; a pulsing magnet in the middle
// bends the ball's path.
Item {
    id: section

    property real oy: 0
    property bool leftActive: false
    property bool rightActive: false

    signal points(int score, vector2d pos)
    signal message(string text)

    function p(x, y) { return Qt.vector2d(x, oy + y) }

    function reset() {}

    TableFrame {
        oy: section.oy
        floorHole: true
        upLaneSide: 1
        roof: true
        background: "#3A0D0D"
        leftActive: section.leftActive
        rightActive: section.rightActive
        onSlingFired: (s, pos) => section.points(s, pos)
    }

    Bumper { position: section.p(-90, 240); radius: 24; color: "#FF5722"
             onHit: (s) => section.points(s, position) }
    Bumper { position: section.p( 90, 240); radius: 24; color: "#FF9800"
             onHit: (s) => section.points(s, position) }
    Bumper { position: section.p(  0, 170); radius: 24; color: "#F44336"
             onHit: (s) => section.points(s, position) }

    KickoutHole {
        position: section.p(0, 370)
        // Sideways past the right bumper: straight down, the center bumper
        // bounced the ball back into the hole forever.
        ejectVelocity: Qt.vector2d(320, -80)
        score: 5000
        onCaptured: (s) => { section.points(s, position); section.message("JACKPOT") }
    }

    Magnet {
        id: magnet
        position: section.p(0, 0)
        range: 90
        strength: 1800
    }

    // On and off in turns, so the magnet cannot hold the ball for good.
    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: magnet.active = !magnet.active
    }

    Spinner {
        pivotPosition: section.p(-165, 60)
        onSpun: section.points(40, pivotPosition)
    }
}

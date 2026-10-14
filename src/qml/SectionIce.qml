import QtQuick

// Middle section. The ball arrives through the left lane from below and
// falls back through the drain between the flippers. The top-right corner
// is open: a shot up the right wall reaches the top section. Knock down
// all four drop targets for a bonus.
Item {
    id: section

    property real oy: 0
    property bool leftActive: false
    property bool rightActive: false

    signal points(int score, vector2d pos)
    signal message(string text)

    function p(x, y) { return Qt.vector2d(x, oy + y) }

    function reset() {
        t1.reset(); t2.reset(); t3.reset(); t4.reset()
    }

    function checkBank() {
        if (t1.down && t2.down && t3.down && t4.down) {
            points(3000, p(0, 0))
            message("ICE BONUS")
            bankReset.restart()
        }
    }

    TableFrame {
        oy: section.oy
        floorHole: true
        upLaneSide: -1
        openCorner: 1
        background: "#0B2A3A"
        leftActive: section.leftActive
        rightActive: section.rightActive
        onSlingFired: (s, pos) => section.points(s, pos)
    }

    Bumper { position: section.p(-95, 235); radius: 24; color: "#00ACC1"
             onHit: (s) => section.points(s, position) }
    Bumper { position: section.p( 95, 235); radius: 24; color: "#0097A7"
             onHit: (s) => section.points(s, position) }
    Bumper { position: section.p(  0, 135); radius: 24; color: "#26C6DA"
             onHit: (s) => section.points(s, position) }

    Spinner {
        pivotPosition: section.p(165, 90)
        onSpun: section.points(30, pivotPosition)
    }

    KickoutHole {
        position: section.p(-110, 350)
        ejectVelocity: Qt.vector2d(260, -150)
        score: 1000
        onCaptured: (s) => section.points(s, position)
    }

    // Lift: shoots the ball straight up the right wall into the top section.
    KickoutHole {
        position: section.p(200, 260)       // in line with the lane above
        ejectVelocity: Qt.vector2d(0, 1300)
        holdMs: 500
        score: 500
        label: "▲ UP"
        onCaptured: (s) => section.points(s, position)
    }

    DropTarget { id: t1; position: section.p(-75, -10); score: 300
                 onKnockedDown: (s) => { section.points(s, position); section.checkBank() } }
    DropTarget { id: t2; position: section.p(-25, -10); score: 300
                 onKnockedDown: (s) => { section.points(s, position); section.checkBank() } }
    DropTarget { id: t3; position: section.p( 25, -10); score: 300
                 onKnockedDown: (s) => { section.points(s, position); section.checkBank() } }
    DropTarget { id: t4; position: section.p( 75, -10); score: 300
                 onKnockedDown: (s) => { section.points(s, position); section.checkBank() } }

    Timer {
        id: bankReset
        interval: 1000
        onTriggered: section.reset()
    }
}

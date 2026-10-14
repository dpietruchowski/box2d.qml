import QtQuick

// Bottom section: the original table with the plunger lane. The top-left
// corner is open; a ball sent up the left orbit past the spinner rises
// into the section above. Light the three top rollovers to raise the
// multiplier, knock down the drop target bank for a bonus.
Item {
    id: section

    property real oy: 0
    property bool leftActive: false
    property bool rightActive: false
    property alias plunger: plunger

    signal points(int score, vector2d pos)
    signal message(string text)
    signal rolloversLit()

    function p(x, y) { return Qt.vector2d(x, oy + y) }

    function reset() {
        target1.reset(); target2.reset(); target3.reset()
        roll1.reset(); roll2.reset(); roll3.reset()
    }

    function checkRollovers() {
        if (!(roll1.lit && roll2.lit && roll3.lit))
            return
        points(1000, p(0, 395))
        rolloversLit()
        rolloverReset.restart()
    }

    function checkBank() {
        if (target1.down && target2.down && target3.down) {
            points(2000, p(0, 40))
            message("BANK BONUS")
            bankReset.restart()
        }
    }

    TableFrame {
        oy: section.oy
        plungerLane: true
        openCorner: -1
        background: "#1A1033"
        leftActive: section.leftActive
        rightActive: section.rightActive
        onSlingFired: (s, pos) => section.points(s, pos)
    }

    // Plunger lane with a one-way gate at the top
    // The closed flap slopes down toward the playfield, so a weak shot
    // that stops on top of it rolls off instead of getting stuck.
    Wall { positionA: section.p(180, -440); positionB: section.p(180, 280) }
    Gate {
        hingePosition: section.p(220, 305)
        side: -1
        length: 48          // tip overhangs the lane wall, so a ball can't settle on its top end
        restAngle: 0.45
        closeTorque: 0.1    // weak enough for any launch to swing it open
    }

    Plunger {
        id: plunger
        objectName: "plunger"
        restPosition: section.p(200, -380)
        travel: 40
        launchSpeed: 18
        minLaunchSpeed: 9
    }

    // Top rollovers: light all three to raise the multiplier
    Rollover { id: roll1; position: section.p(-60, 395); score: 50
               onRolled: (s) => { section.points(s, position); section.checkRollovers() } }
    Rollover { id: roll2; position: section.p(  0, 395); score: 50
               onRolled: (s) => { section.points(s, position); section.checkRollovers() } }
    Rollover { id: roll3; position: section.p( 60, 395); score: 50
               onRolled: (s) => { section.points(s, position); section.checkRollovers() } }

    // Pop bumpers
    Bumper { position: section.p(-70, 250); radius: 26
             onHit: (s) => section.points(s, position) }
    Bumper { position: section.p( 70, 250); radius: 26; color: "#F4511E"
             onHit: (s) => section.points(s, position) }
    Bumper { position: section.p(  0, 165); radius: 26; color: "#D84315"
             onHit: (s) => section.points(s, position) }

    Spinner {
        pivotPosition: section.p(-165, 120)
        onSpun: section.points(20, pivotPosition)
    }

    KickoutHole {
        position: section.p(140, 110)
        ejectVelocity: Qt.vector2d(-300, 600)
        score: 750
        onCaptured: (s) => section.points(s, position)
    }

    // Lift: shoots the ball straight up the left wall, through the open
    // corner into the lane of the section above.
    KickoutHole {
        position: section.p(-200, 260)      // in line with the lane above
        ejectVelocity: Qt.vector2d(0, 1300)
        holdMs: 500
        score: 500
        label: "▲ UP"
        onCaptured: (s) => section.points(s, position)
    }

    // Drop target bank
    DropTarget { id: target1; position: section.p(-40, 40); score: 250
                 onKnockedDown: (s) => { section.points(s, position); section.checkBank() } }
    DropTarget { id: target2; position: section.p(  0, 40); score: 250
                 onKnockedDown: (s) => { section.points(s, position); section.checkBank() } }
    DropTarget { id: target3; position: section.p( 40, 40); score: 250
                 onKnockedDown: (s) => { section.points(s, position); section.checkBank() } }

    Timer {
        id: bankReset
        interval: 1000
        onTriggered: { target1.reset(); target2.reset(); target3.reset() }
    }

    Timer {
        id: rolloverReset
        interval: 500
        onTriggered: { roll1.reset(); roll2.reset(); roll3.reset() }
    }
}

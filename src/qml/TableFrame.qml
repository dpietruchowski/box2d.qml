import QtQuick
import Box2D 1.0

// Shared frame of one section of the tall table: side walls, floor, rounded
// top corners, slingshots, inlane guides and the flipper pair. oy is the
// section's vertical offset in the world; coordinates below are relative to
// the section center. Sections are stacked edge to edge, so the floor of
// one section is the roof of the one below it.
//
// floorHole: the drain between the flippers opens through a trapdoor; a
//            ball lost here falls onto the section below.
// upLaneSide: -1/1 puts an entry lane from the section below along the
//            left/right wall, 0 none. A ball shot up through the opening
//            below rises through the lane and pushes past a one-way flap.
// openCorner: -1/1 leaves that top corner without its curve, so a ball
//            running up that wall reaches the lane of the section above.
// roof:      close the top edge (only the highest section needs it).
// plungerLane: the right inlane ends at the plunger lane wall.
Item {
    id: frame

    property real oy: 0
    property bool floorHole: false
    property int upLaneSide: 0
    property int openCorner: 0
    property bool roof: false
    property bool plungerLane: false
    property bool leftActive: false
    property bool rightActive: false
    property color background: "#1A1033"

    readonly property real holeHalfWidth: 50
    readonly property real laneMouth: 80      // |x| where the opening to the section above starts
    readonly property real boostSpeed: 1400 // px/s the lane booster gives an arriving ball

    signal slingFired(int score, vector2d pos)

    function p(x, y) { return Qt.vector2d(x, oy + y) }

    // Floor pieces between the openings, as [x0, x1] pairs.
    function floorSegments() {
        const cuts = []
        if (upLaneSide < 0)
            cuts.push([-220, -laneMouth])
        if (floorHole)
            cuts.push([-holeHalfWidth, holeHalfWidth])
        if (upLaneSide > 0)
            cuts.push([laneMouth, 220])
        const segs = []
        let x = -220
        for (const c of cuts) {
            if (c[0] > x)
                segs.push([x, c[0]])
            x = c[1]
        }
        if (x < 220)
            segs.push([x, 220])
        return segs
    }

    Rectangle {
        x: -220
        y: frame.oy - 440
        width: 440
        height: 880
        gradient: Gradient {
            // The world is drawn flipped, so position 1.0 is the top.
            GradientStop { position: 0.0; color: Qt.darker(frame.background, 2.0) }
            GradientStop { position: 1.0; color: frame.background }
        }
    }

    Wall { positionA: frame.p(-220, -440); positionB: frame.p(-220, 440) }
    Wall { positionA: frame.p( 220, -440); positionB: frame.p( 220, 440) }

    // Trapdoor over the drain opening: two flaps hinged at its edges that
    // swing down only, so a falling ball drops through but one shot up
    // from the section below bounces off.
    Loader {
        active: frame.floorHole
        sourceComponent: Item {
            Gate {
                hingePosition: frame.p(frame.holeHalfWidth, -440)
                side: 1
                restAngle: Math.PI
                length: frame.holeHalfWidth - 2
                closeTorque: 0.05
            }
            Gate {
                hingePosition: frame.p(-frame.holeHalfWidth, -440)
                side: -1
                restAngle: Math.PI
                length: frame.holeHalfWidth - 2
                closeTorque: 0.05
            }
        }
    }

    // Above a trapdoor the floor rises toward the side walls, so a ball
    // that ends up under the inlane guides rolls into the drain instead of
    // lying there.
    function floorY(x) { return floorHole && Math.abs(x) === 220 ? -410 : -440 }

    Repeater {
        model: frame.floorSegments()
        Wall {
            required property var modelData
            positionA: frame.p(modelData[0], frame.floorY(modelData[0]))
            positionB: frame.p(modelData[1], frame.floorY(modelData[1]))
        }
    }

    Loader {
        active: frame.roof
        sourceComponent: Wall { positionA: frame.p(-220, 440); positionB: frame.p(220, 440) }
    }

    // Entry lane from the section below: a slanted mouth funnels the ball
    // into the lane, the flap at the top lets it out onto the playfield.
    Loader {
        active: frame.upLaneSide !== 0
        sourceComponent: Item {
            readonly property int s: frame.upLaneSide
            Wall { positionA: frame.p(s * frame.laneMouth, -440); positionB: frame.p(s * 180, -370) }
            Wall { positionA: frame.p(s * 180, -370); positionB: frame.p(s * 180, -120) }
            Gate {
                hingePosition: frame.p(s * 220, -95)
                side: -s
                length: 48          // tip overhangs the lane wall, so a ball can't settle on its top end
                restAngle: 0.45 * s
                closeTorque: 0.1    // weak enough for a boosted ball to swing it open
            }
            // Mouth booster: a ball rising anywhere through the wide opening
            // is steered sideways into the lane, under the slanted wall.
            Body {
                type: Body.Static
                position: frame.p(s * 155, -435)
                fixtures: [
                    Fixture {
                        sensor: true
                        shape: BoxShape {
                            width: 120; height: 10
                            fillColor: "transparent"; strokeColor: "transparent"
                        }
                    }
                ]
                onBeginContact: (own, other) => {
                    const b = other.body
                    // A ball already rising in line with the lane is left alone.
                    if (b.type === Body.Dynamic && b.velocity.y > 0 && Math.abs(b.position.x) < 188)
                        b.velocity = Qt.vector2d(s * 900, 500)   // shallower than the slanted wall
                }
            }
            // Booster: any ball that makes it into the lane is shot up
            // through it, so reaching the opening is what counts.
            Body {
                type: Body.Static
                position: frame.p(s * 200, -360)     // above the mouth, where the walls hold the ball
                fixtures: [
                    Fixture {
                        sensor: true
                        shape: BoxShape {
                            width: 36; height: 60
                            fillColor: "transparent"; strokeColor: "transparent"
                        }
                    }
                ]
                Text {
                    anchors.centerIn: parent
                    text: "▲"
                    color: "#FFEB3B"
                    font.pixelSize: 20
                    transform: Scale { yScale: -1; origin.y: 12 }   // undo the world's flip
                }
                onBeginContact: (own, other) => {
                    const b = other.body
                    // Centering the ball on the lane (a nudge of a few px)
                    // keeps it clear of the lower end of the lane wall.
                    if (b.type === Body.Dynamic && b.velocity.y > 0) {
                        b.position = Qt.vector2d(s * 200, b.position.y)
                        b.velocity = Qt.vector2d(0, frame.boostSpeed)
                    }
                }
            }
        }
    }

    Loader {
        active: frame.openCorner !== 1
        sourceComponent: CurvedRamp {
            center: frame.p(120, 340); radius: 100
            startAngle: 0; endAngle: Math.PI / 2; segments: 8
        }
    }
    Loader {
        active: frame.openCorner !== -1
        sourceComponent: CurvedRamp {
            center: frame.p(-120, 340); radius: 100
            startAngle: Math.PI / 2; endAngle: Math.PI; segments: 8
        }
    }

    Slingshot { side: 1;  position: frame.p(-150, -200); legHeight: 80
                onFired: (s) => frame.slingFired(s, position) }
    Slingshot { side: -1; position: frame.p( 150, -200); legHeight: 80
                onFired: (s) => frame.slingFired(s, position) }

    Wall { positionA: frame.p(frame.upLaneSide < 0 ? -180 : -220, -240); positionB: frame.p(-103, -330) }
    Wall { positionA: frame.p(frame.plungerLane || frame.upLaneSide > 0 ? 180 : 220, -240); positionB: frame.p(103, -330) }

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

import QtQuick
import Box2D 1.0
import "../game"

Body {
    id: gear

    property real radius: 36
    property real toothDepth: 10
    property bool running: true
    property real angularSpeed: 1.2
    property color color: Theme.iron
    readonly property int teeth: 8

    signal touched()

    function tooth(i) {
        const a = i * 2 * Math.PI / teeth
        const half = Math.PI / teeth
        const base = radius - 2
        const tip = radius + toothDepth
        const points = [
            [base, -half * 0.75],
            [tip, -half * 0.4],
            [tip, half * 0.4],
            [base, half * 0.75]
        ]
        return points.map(p => Qt.point(p[0] * Math.cos(a + p[1]), p[0] * Math.sin(a + p[1])))
    }

    function apply() {
        angularVelocity = running ? angularSpeed : 0
    }

    type: Body.Kinematic
    onBodyReady: apply()
    onRunningChanged: apply()
    onAngularSpeedChanged: apply()

    fixtures: [
        Fixture {
            friction: 0.4
            restitution: 0.3
            shape: CircleShape { radius: gear.radius; fillColor: gear.color; strokeColor: Theme.brass; strokeWidth: 2 }
        },
        Fixture { friction: 0.4; restitution: 0.3; shape: PolygonShape { vertices: gear.tooth(0); fillColor: gear.color; strokeColor: Theme.brass; strokeWidth: 2 } },
        Fixture { friction: 0.4; restitution: 0.3; shape: PolygonShape { vertices: gear.tooth(1); fillColor: gear.color; strokeColor: Theme.brass; strokeWidth: 2 } },
        Fixture { friction: 0.4; restitution: 0.3; shape: PolygonShape { vertices: gear.tooth(2); fillColor: gear.color; strokeColor: Theme.brass; strokeWidth: 2 } },
        Fixture { friction: 0.4; restitution: 0.3; shape: PolygonShape { vertices: gear.tooth(3); fillColor: gear.color; strokeColor: Theme.brass; strokeWidth: 2 } },
        Fixture { friction: 0.4; restitution: 0.3; shape: PolygonShape { vertices: gear.tooth(4); fillColor: gear.color; strokeColor: Theme.brass; strokeWidth: 2 } },
        Fixture { friction: 0.4; restitution: 0.3; shape: PolygonShape { vertices: gear.tooth(5); fillColor: gear.color; strokeColor: Theme.brass; strokeWidth: 2 } },
        Fixture { friction: 0.4; restitution: 0.3; shape: PolygonShape { vertices: gear.tooth(6); fillColor: gear.color; strokeColor: Theme.brass; strokeWidth: 2 } },
        Fixture { friction: 0.4; restitution: 0.3; shape: PolygonShape { vertices: gear.tooth(7); fillColor: gear.color; strokeColor: Theme.brass; strokeWidth: 2 } }
    ]

    Rectangle {
        anchors.centerIn: parent
        width: gear.radius * 0.7
        height: width
        radius: width / 2
        color: Theme.clear
        border.color: Theme.brass
        border.width: 3
    }

    Rectangle {
        anchors.centerIn: parent
        width: 8
        height: 8
        radius: 4
        color: Theme.brass
    }

    onBeginContact: (own, other) => {
        if (other.body && other.body.isBall === true)
            gear.touched()
    }
}

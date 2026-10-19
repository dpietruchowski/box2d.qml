import QtQuick
import Box2D 1.0
import Pinball 1.0
import "game"
import "kit"
import "kit/kit.js" as Kit

Body {
    id: bumper

    property real radius: 24
    property bool soft: false
    property real kickSpeed: soft ? Physics.softBumperKickSpeed : Physics.bumperKickSpeed
    property int score: 100
    property color color: Theme.iron
    property bool capped: true
    property color capColor: Theme.night
    property color rimColor: Theme.paint
    property bool flashing: false
    property int cooldownMs: 150
    property string soundName: "bump"
    property string questId
    property string symbol
    property string image
    property color lightColor: Theme.spark
    property string insertState: "off"
    property real insertSize: radius * 1.3
    property var floor: null

    signal hit(int score)

    function strike() {
        FrameMeter.mark("bumper")
        FrameMeter.begin("strike")
        FrameMeter.begin("s.pulse")
        pulse.restart()
        cooldown.restart()
        if (bumper.image !== "")
            art.glow()
        FrameMeter.end("s.pulse")
        FrameMeter.begin("s.sound")
        GameSound.play(soundName)
        GameHaptics.play("hit")
        FrameMeter.end("s.sound")
        const f = Kit.floorOf(bumper)
        if (f)
            f.points(score, position)
        FrameMeter.begin("s.report")
        Kit.report(bumper)
        FrameMeter.end("s.report")
        FrameMeter.begin("s.hit")
        hit(score)
        FrameMeter.end("s.hit")
        FrameMeter.end("strike")
    }

    function simulateHit() {
        cooldown.stop()
        strike()
    }

    type: Body.Static

    Component.onCompleted: Kit.enroll(bumper)

    fixtures: [
        Fixture {
            friction: Physics.plasticFriction
            restitution: Physics.bumperRestitution
            shape: CircleShape {
                radius: bumper.radius
                fillColor: bumper.image !== "" ? Theme.clear : bumper.color
                strokeColor: bumper.image !== "" ? (Theme.showColliders ? "#ff00ff" : Theme.clear) : bumper.rimColor
                strokeWidth: 2
            }
        }
    ]

    PropArt {
        id: art
        visible: bumper.image !== ""
        position: Qt.vector2d(bumper.width / 2, bumper.height / 2)
        artWidth: bumper.radius * 2 + 6
        artHeight: artWidth
        image: bumper.image
        lightColor: bumper.lightColor
    }

    Rectangle {
        visible: bumper.capped && bumper.image === ""
        anchors.centerIn: parent
        width: bumper.radius * 1.1
        height: width
        radius: width / 2
        color: bumper.flashing ? Theme.spark : bumper.capColor
        border.width: 1
        border.color: Theme.paint
    }

    Insert {
        visible: bumper.symbol !== ""
        symbol: bumper.symbol
        size: bumper.insertSize
        cx: 0
        cy: 0
        insertState: bumper.insertState
    }

    onBeginContact: (own, other) => {
        if (cooldown.running || !Kit.isBall(other.body))
            return
        const d = other.body.worldPosition.minus(bumper.worldPosition)
        const len = d.length()
        if (len > 0)
            Kit.kickOut(other.body, d.x / len, d.y / len, bumper.kickSpeed)
        bumper.strike()
    }

    SimTimer { id: cooldown; interval: bumper.cooldownMs }

    SequentialAnimation {
        id: pulse
        ScriptAction { script: bumper.flashing = true }
        NumberAnimation { target: bumper; property: "scale"; to: 1.25; duration: 50 }
        NumberAnimation { target: bumper; property: "scale"; to: 1.0; duration: 120; easing.type: Easing.OutBounce }
        ScriptAction { script: bumper.flashing = false }
    }
}

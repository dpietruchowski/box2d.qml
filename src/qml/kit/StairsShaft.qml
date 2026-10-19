import QtQuick
import QtQuick.Window
import "../game"
import ".."

Item {
    id: shaft

    property Item frame: null
    property bool open: false
    readonly property real m: frame.mirror
    readonly property real floorY: frame.lift(0, 380).y
    readonly property real topY: frame.lift(0, 510).y
    readonly property var outline: frame.liftPoints([[-250, 380], [-250, 510], [-200, 510], [-200, 380]]).map(p => [m * p[0], p[1]])
    readonly property vector2d glowSpot: frame.lift(-226 * m, 482)
    readonly property vector2d rimFrom: frame.lift(-205.3 * m, 465.1)
    readonly property vector2d rimTo: frame.lift(-195.5 * m, 467)

    z: Theme.zArt - 1

    onOpenChanged: {
        if (open)
            flare.restart()
    }

    Item {
        id: depth

        visible: opacity > 0
        opacity: shaft.open ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: 260 } }

        Canvas {
            id: mouth

            readonly property real sharp: Math.max(2, Theme.tableScale * Screen.devicePixelRatio) / Screen.devicePixelRatio
            readonly property real minX: Math.min(-250 * shaft.m, -190 * shaft.m)
            readonly property real maxX: Math.max(-250 * shaft.m, -190 * shaft.m)

            x: minX
            y: shaft.floorY
            width: (maxX - minX) * sharp
            height: (shaft.topY - shaft.floorY) * sharp
            antialiasing: true
            transform: Scale {
                xScale: 1 / mouth.sharp
                yScale: 1 / mouth.sharp
            }

            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                ctx.scale(sharp, sharp)
                ctx.translate(-minX, -shaft.floorY)
                const dark = Theme.backdrop
                const fade = ctx.createLinearGradient(0, shaft.floorY, 0, shaft.topY)
                fade.addColorStop(0, Qt.rgba(dark.r, dark.g, dark.b, 0))
                fade.addColorStop(0.45, Qt.rgba(dark.r, dark.g, dark.b, 0.6))
                fade.addColorStop(1, Qt.rgba(dark.r, dark.g, dark.b, 0.97))
                ctx.beginPath()
                ctx.moveTo(shaft.outline[0][0], shaft.outline[0][1])
                for (let i = 1; i < shaft.outline.length; ++i)
                    ctx.lineTo(shaft.outline[i][0], shaft.outline[i][1])
                ctx.closePath()
                ctx.fillStyle = fade
                ctx.fill()
                const rim = ctx.createLinearGradient(shaft.rimFrom.x, shaft.rimFrom.y, shaft.rimTo.x, shaft.rimTo.y)
                rim.addColorStop(0, Qt.rgba(0, 0, 0, 0))
                rim.addColorStop(1, Qt.rgba(0, 0, 0, 0.9))
                ctx.globalCompositeOperation = "destination-out"
                ctx.fillStyle = rim
                ctx.fill()
            }

            Connections {
                target: shaft
                function onOutlineChanged() { mouth.requestPaint() }
            }
        }
    }

    LightPool {
        id: glow

        radius: 64
        x: shaft.glowSpot.x - radius
        y: shaft.glowSpot.y - radius
        color: Theme.stairs
        strength: 0.9
        visible: opacity > 0
        opacity: 0
    }

    SequentialAnimation {
        id: flare
        NumberAnimation { target: glow; property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutQuad }
        NumberAnimation { target: glow; property: "opacity"; from: 1; to: 0; duration: 900; easing.type: Easing.InQuad }
    }
}

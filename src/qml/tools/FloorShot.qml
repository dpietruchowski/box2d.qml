import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"
import "floortools.js" as Tools

Window {
    id: root

    readonly property var args: Tools.parseArgs(harnessArgs)
    readonly property string floorState: args.state || "lit"
    readonly property real tableScale: parseFloat(args.scale || "1")
    readonly property int settleSteps: parseInt(args.settle || "30")

    width: Theme.fieldWidth * tableScale
    height: Theme.fieldHeight * tableScale
    visible: true
    color: Theme.backdrop
    title: "FloorShot"

    FloorHost {
        id: host
        transformOrigin: Item.TopLeft
        scale: root.tableScale
    }

    Component.onCompleted: {
        Theme.tableScale = tableScale
        Theme.showColliders = args.colliders === "1"
        host.select(args)
        const index = host.floorIndex > 0 ? host.floorIndex : 1
        host.prepareQuest(index, floorState, floorState === "all")
        if (args.items)
            Quest.devGrant("items")
        if (args.grant)
            for (const flag of String(args.grant).split("+"))
                Quest.devGrant(flag)
        if (!host.load()) {
            console.log("FAIL floor " + host.floorName + " did not load")
            return
        }
        settle.start()
    }

    Component {
        id: lineComponent

        Rectangle {
            property real ax: 0
            property real ay: 0
            property real length: 0
            property real angleDeg: 0

            x: ax
            y: ay - 0.5
            z: 1000
            width: length
            height: 1
            color: "#ff00ff"
            transformOrigin: Item.Left
            rotation: angleDeg
        }
    }

    Timer {
        id: settle
        interval: 100
        onTriggered: root.finish()
    }

    function finish() {
        for (let i = 0; i < settleSteps; ++i)
            host.world.step()
        if (args.ball) {
            const parts = String(args.ball).split(":")
            const pos = parts.length === 2 ? Qt.vector2d(parseFloat(parts[0]), parseFloat(parts[1])) : Qt.vector2d(0, 0)
            host.spawnBall(pos)
        }
        if (args.lines)
            for (const spec of String(args.lines).split("+")) {
                const v = spec.split(":").map(parseFloat)
                lineComponent.createObject(host.world, {
                    "ax": v[0], "ay": v[1],
                    "length": Math.hypot(v[2] - v[0], v[3] - v[1]),
                    "angleDeg": Math.atan2(v[3] - v[1], v[2] - v[0]) * 180 / Math.PI
                })
            }
        if (args.hit)
            for (const questId of String(args.hit).split("+"))
                if (!host.floor.simulate(questId))
                    console.log("FAIL no element " + questId)
        console.log("floor " + host.floorIndex + " " + host.floorName + " state " + floorState
                    + " lit " + host.floor.lit + " stairs " + host.floor.stairsOpen
                    + " elements " + Object.keys(host.floor.elements).sort().join(" "))
    }
}

import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../game"
import "../kit"
import ".."

Item {
    id: host

    property alias world: physics
    property alias running: physics.running
    property string floorName: ""
    property int floorIndex: 0
    property bool customFile: false
    readonly property var floor: loader.item
    readonly property var frame: loader.item ? loader.item.frame : null
    readonly property var floorFiles: [
        "Floor01GroundFloor", "Floor02Storeroom", "Floor03Kitchen", "Floor04Bedroom", "Floor05Radio",
        "Floor06Workshop", "Floor07Maps", "Floor08Clock", "Floor09Gallery", "Floor10Lantern"
    ]

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    clip: true

    function select(args) {
        if (args.height)
            Theme.fieldHeight = Math.max(Theme.designHeight, Math.min(Theme.tallestHeight, Number(args.height)))
        customFile = !!args.file
        if (customFile) {
            floorName = String(args.file)
            floorIndex = 0
        } else {
            floorIndex = Math.max(1, Math.min(10, parseInt(args.floor || "1")))
            floorName = floorFiles[floorIndex - 1]
        }
    }

    function url() {
        return customFile
            ? Qt.resolvedUrl(floorName + ".qml")
            : Qt.resolvedUrl("../floors/" + floorName + ".qml")
    }

    function load() {
        loader.source = ""
        loader.source = url()
        if (loader.item && customFile)
            floorIndex = loader.item.index
        if (loader.item)
            loader.item.active = false
        return loader.item
    }

    function unload() {
        loader.source = ""
    }

    function prepareQuest(index, state, openStairs) {
        Quest.resetNight()
        for (let below = 1; below < index; ++below)
            Quest.devGrant("done." + below)
        if (state === "lit" || state === "all")
            Quest.devGrant("lit." + index)
        if (state === "all")
            Quest.devGrant("done." + index)
        if (openStairs && state !== "dark")
            Quest.devGrant("stairs." + index)
    }

    function spawnBall(pos, vel) {
        return ballComponent.createObject(ballLayer, {
            "position": pos,
            "velocity": vel === undefined ? Qt.vector2d(0, 0) : vel
        })
    }

    World {
        id: physics
        x: host.width / 2
        y: Theme.fieldTop
        pixelsPerMeter: 100
        maximumLinearSpeed: Physics.maxSpeed
        stepsPerTick: Physics.stepsPerTick
        gravity: Physics.gravity
        materialMixing: World.ProductMixing
        running: false
        transform: Scale { yScale: -1 }

        Loader {
            id: loader
            asynchronous: false
        }

        Item {
            id: ballLayer
        }
    }

    Component {
        id: ballComponent

        Ball {
            BallGlow {
                dark: host.floor ? !host.floor.lit : false
            }
        }
    }
}

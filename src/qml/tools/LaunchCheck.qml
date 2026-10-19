import QtQuick
import QtQuick.Window
import Pinball 1.0
import "../game"
import "floortools.js" as Tools

Window {
    id: root

    readonly property var args: Tools.parseArgs(harnessArgs)
    readonly property var powers: String(args.powers || "0,0.25,0.5,0.75,1").split(":").map(parseFloat)
    readonly property int floorNumber: parseInt(args.floor || "1")
    readonly property int seconds: parseInt(args.seconds || "8")
    readonly property int every: parseInt(args.every || "30")

    width: Theme.fieldWidth
    height: Theme.fieldHeight
    visible: true
    color: Theme.backdrop
    title: "LaunchCheck"

    FloorHost {
        id: host
    }

    function run(power) {
        const frame = host.frame
        const ball = host.spawnBall(frame.launchPoint)
        frame.plunger.pull()
        for (let i = 0; i < 400; ++i)
            host.world.step()
        frame.plunger.release(power)
        let path = ""
        let mark = ball.position
        for (let i = 1; i <= seconds * 600; ++i) {
            host.world.step()
            if (i % every === 0)
                path += " " + Math.round(ball.position.x) + "," + Math.round(ball.position.y)
            if (i % 600 === 0) {
                const dx = ball.position.x - mark.x
                const dy = ball.position.y - mark.y
                if (dx * dx + dy * dy < 9) {
                    path += " STUCK@" + Math.round(ball.position.x) + "," + Math.round(ball.position.y)
                    break
                }
                mark = ball.position
            }
        }
        console.log("power " + power + path)
        ball.destroy()
        for (let i = 0; i < 10; ++i)
            host.world.step()
    }

    Component.onCompleted: {
        host.select({ floor: String(floorNumber) })
        host.prepareQuest(floorNumber, "dark", false)
        if (!host.load()) {
            console.log("FAIL load")
            return
        }
        start.start()
    }

    Timer {
        id: start
        interval: 100
        onTriggered: {
            for (let i = 0; i < 30; ++i)
                host.world.step()
            for (const power of root.powers)
                root.run(power)
        }
    }
}

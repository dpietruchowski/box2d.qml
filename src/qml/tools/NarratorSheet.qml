import QtQuick
import QtQuick.Window
import Pinball 1.0
import Dmd 1.0
import "../game"

Window {
    id: root

    readonly property var options: String(harnessArgs).split(",")
    readonly property string mode: options[0] || "say"
    readonly property string target: options[1] || "f3.cat"

    width: 128 * 6
    height: 32 * 6
    visible: true
    color: Theme.night
    title: "Narrator"

    DotMatrixDisplay {
        id: panel
        anchors.fill: parent
        columns: 128
        rows: 32
        tint: Theme.amber
        dotGap: 0.2
    }

    Component.onCompleted: {
        Narrator.panel = panel
        Narrator.setStatus("Pokój radiowy", 12400)
        Quest.resetNight()
        startTimer.start()
    }

    Timer {
        id: startTimer
        interval: 200
        onTriggered: {
            if (root.mode === "beat")
                Narrator.beat(root.target)
            else if (root.mode === "flash")
                Narrator.flash(root.target)
            else if (root.mode === "meter")
                Narrator.meter("Drewno", 7, 12)
            else if (root.mode === "cutscene")
                Narrator.cutscene(root.target, "")
            else if (root.mode === "status")
                Narrator.panel = panel
            else
                Narrator.say(root.target)
        }
    }
}

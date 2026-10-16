import QtQuick
import Pinball 1.0
import "../kit"
import ".."

Floor {
    id: floor

    index: 1
    lampPosition: Qt.point(0, 120)

    readonly property var testSteps: [
        { id: "test.plate", produces: "test.plate", requires: [], element: "test.plate" },
        { id: "test.hole", produces: "test.hole", requires: ["test.plate>=3"], element: "test.hole" }
    ]
    readonly property var testStairs: ["test.plate>=3"]
    readonly property var testDone: ["test.plate>=3", "test.hole"]

    onQuestHit: function(questId) {
        if (questId === "test.plate")
            Quest.add("test.plate", 1, 3)
        else if (questId === "test.hole" && Quest.satisfied("test.plate>=3"))
            Quest.set("test.hole")
    }

    StandupTarget {
        position: Qt.vector2d(-80, 170)
        angle: -0.2
        symbol: "bell"
        questId: "test.plate"
        insertState: "ready"
    }

    KickoutHole {
        position: Qt.vector2d(90, 60)
        questId: "test.hole"
        symbol: "key"
        insertState: "ready"
        ejectVelocity: Qt.vector2d(-200, -300)
    }
}

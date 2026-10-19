import QtQuick
import "../game"

Item {
    id: row

    property bool shown: true
    property vector2d position: Qt.vector2d(0, 0)
    property int needed: 1
    property int progress: 0
    property var lamps: []
    property string layout: "row"
    property vector2d centre: Qt.vector2d(0, 0)
    property real size: 14
    property real spacing: 18
    property real radius: 42
    property real span: 110
    property color lightColor: Theme.amber
    readonly property var points: shown ? layoutPoints() : []
    readonly property real reach: {
        let top = -Infinity
        for (const p of points)
            top = Math.max(top, p.y - position.y + size / 2)
        return top
    }

    function layoutPoints() {
        const n = lamps.length > 0 ? lamps.length : (needed > 1 ? needed : 0)
        const result = []
        for (let i = 0; i < n; ++i) {
            if (layout === "arc") {
                const a = (-90 - span / 2 + span * i / Math.max(1, n - 1)) * Math.PI / 180
                result.push({ x: position.x + Math.cos(a) * radius, y: position.y + Math.sin(a) * radius })
            } else {
                result.push({ x: position.x + centre.x + (i - (n - 1) / 2) * spacing, y: position.y + centre.y })
            }
        }
        return result
    }

    Repeater {
        model: row.points

        Item {
            id: lamp

            required property var modelData
            required property int index
            readonly property bool lit: index < row.progress

            x: modelData.x
            y: modelData.y

            onLitChanged: if (lit) pop.restart()

            Rectangle {
                x: -row.size / 2
                y: -row.size / 2
                width: row.size
                height: width
                radius: width / 2
                color: lamp.lit ? row.lightColor : Theme.iron
                border.color: Theme.paint
                border.width: 1
            }

            SequentialAnimation {
                id: pop
                NumberAnimation { target: lamp; property: "scale"; to: 1.5; duration: 70 }
                NumberAnimation { target: lamp; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutBack }
            }
        }
    }
}

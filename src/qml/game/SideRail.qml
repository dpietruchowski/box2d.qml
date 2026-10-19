import QtQuick

Item {
    id: rail

    property int side: -1
    readonly property real studGap: 90

    visible: width > 0.5
    clip: true

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.darker(Theme.wood, rail.side < 0 ? 2.2 : 1.5) }
            GradientStop { position: 1; color: Qt.darker(Theme.wood, rail.side < 0 ? 1.5 : 2.2) }
        }
    }

    Rectangle {
        x: rail.side < 0 ? rail.width - width : 0
        width: Math.min(3, rail.width)
        height: rail.height
        color: Theme.brass
        opacity: 0.8
    }

    Repeater {
        model: Math.floor(rail.height / rail.studGap)

        Rectangle {
            required property int index
            readonly property real size: Math.max(3, Math.min(8, rail.width * 0.3))

            x: (rail.width - size) / 2
            y: rail.studGap / 2 + index * rail.studGap
            width: size
            height: size
            radius: size / 2
            color: Theme.brass
            opacity: 0.7
        }
    }
}

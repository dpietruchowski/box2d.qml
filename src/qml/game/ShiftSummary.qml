import QtQuick
import Pinball 1.0
import Dmd 1.0
import "."

Item {
    id: summary

    property var flow: null
    property var palette: ({ background: "#1D2229", frame: "#14181D", line: "#3A424E", accent: Theme.amber })
    property var formatNumber: value => String(value)
    property bool shown: false
    property real topInset: 0
    property real bottomInset: 0
    property real leftInset: 0
    property real rightInset: 0

    readonly property real unit: Math.min(content.width / 360, (content.height - content.width * 32 / 128) / 660)
    readonly property int score: flow ? flow.score : 0
    readonly property bool newRecord: flow ? flow.newRecord : false
    readonly property bool locked: flow ? flow.startLocked : false
    readonly property int topFloor: flow ? flow.topFloor : 1
    readonly property int record: {
        Quest.revision
        return Quest.highScore
    }
    readonly property int lit: {
        Quest.revision
        return Quest.litCount()
    }
    readonly property string floorName: {
        Quest.revision
        const info = Quest.floorInfo(topFloor)
        return info && info.name ? info.name : ""
    }

    signal dismissed()

    visible: opacity > 0
    enabled: shown
    opacity: shown ? 1 : 0

    Behavior on opacity {
        NumberAnimation { duration: 350; easing.type: Easing.OutQuad }
    }

    function quote(text) {
        return "\"" + text.replace(/\\/g, "\\\\").replace(/"/g, "\\\"") + "\""
    }

    function headerScene() {
        let script = "dmd 1\nsize 128x32\nloop 0\n"
        script += "text " + quote(qsTr("KONIEC WACHTY")) + " font=3x5 color=+ x=center y=1\n"
        script += "text " + quote(formatNumber(score)) + " font=10x14 color=# x=center y=9\n"
        const footer = newRecord ? qsTr("NOWY REKORD") : qsTr("REKORD %1").arg(formatNumber(record))
        script += "text " + quote(footer) + " font=3x5 color=" + (newRecord ? "#" : "+") + " x=center y=26\n"
        return script
    }

    function dismiss() {
        if (!shown || locked)
            return
        shown = false
        GameSound.play("tick")
        dismissed()
    }

    onShownChanged: {
        if (shown)
            header.show(headerScene(), { name: "summary" })
    }

    Keys.onPressed: function(event) {
        if (!shown)
            return
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space || event.key === Qt.Key_Escape)
            dismiss()
        event.accepted = true
    }

    Rectangle {
        anchors.fill: parent
        color: summary.palette.background
    }

    MouseArea {
        anchors.fill: parent
        onClicked: summary.dismiss()
    }

    Item {
        id: content
        anchors.fill: parent
        anchors.topMargin: summary.topInset
        anchors.bottomMargin: summary.bottomInset
        anchors.leftMargin: summary.leftInset
        anchors.rightMargin: summary.rightInset
    }

    Rectangle {
        x: 0
        y: 0
        width: parent.width
        height: header.y + header.height
        color: "#0A0705"
    }

    DotMatrixDisplay {
        id: header
        x: content.x
        y: content.y
        width: content.width
        height: width * 32 / 128
        columns: 128
        rows: 32
        tint: Theme.amber
        dotGap: 0.2
    }

    Item {
        id: below
        anchors.left: content.left
        anchors.right: content.right
        anchors.top: header.bottom
        anchors.bottom: content.bottom
    }

    Column {
        anchors.horizontalCenter: below.horizontalCenter
        anchors.verticalCenter: below.verticalCenter
        spacing: 22 * summary.unit

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 308 * summary.unit
            height: card.implicitHeight + 44 * summary.unit
            radius: 10 * summary.unit
            color: summary.palette.frame
            border.width: Math.max(1, 1.5 * summary.unit)
            border.color: summary.palette.line

            Column {
                id: card
                anchors.centerIn: parent
                width: parent.width - 44 * summary.unit
                spacing: 10 * summary.unit

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("WYNIK")
                    color: "#8D96A3"
                    font.pixelSize: 11 * summary.unit
                    font.letterSpacing: 1.5 * summary.unit
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: summary.formatNumber(summary.score)
                    color: Theme.paint
                    font.pixelSize: 40 * summary.unit
                    font.bold: true
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: summary.newRecord
                    width: recordBadge.implicitWidth + 20 * summary.unit
                    height: recordBadge.implicitHeight + 8 * summary.unit
                    radius: height / 2
                    color: summary.palette.accent

                    Text {
                        id: recordBadge
                        anchors.centerIn: parent
                        text: qsTr("NOWY REKORD")
                        color: "#2A1A0C"
                        font.pixelSize: 12 * summary.unit
                        font.bold: true
                        font.letterSpacing: 1 * summary.unit
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !summary.newRecord
                    text: qsTr("Rekord: %1").arg(summary.formatNumber(summary.record))
                    color: "#8D96A3"
                    font.pixelSize: 13 * summary.unit
                }

                Rectangle {
                    width: parent.width
                    height: Math.max(1, summary.unit)
                    color: summary.palette.line
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("Najwyżej: piętro %1 · %2").arg(summary.topFloor).arg(summary.floorName)
                    color: Theme.paint
                    font.pixelSize: 14 * summary.unit
                    wrapMode: Text.WordWrap
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("Zapalone lampy: %1 z %2").arg(summary.lit).arg(Quest.floorCount)
                    color: Theme.paint
                    font.pixelSize: 14 * summary.unit
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 7 * summary.unit

                    Repeater {
                        model: Quest.floorCount

                        Rectangle {
                            required property int index
                            readonly property bool on: index < summary.lit

                            width: 14 * summary.unit
                            height: width
                            radius: width / 2
                            color: on ? summary.palette.accent : summary.palette.background
                            border.width: Math.max(1, 1.5 * summary.unit)
                            border.color: on ? "#FFD27A" : summary.palette.line
                        }
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Stuknij, aby wrócić do menu")
            color: "#8D96A3"
            font.pixelSize: 12 * summary.unit
            opacity: summary.locked ? 0.3 : 0.6 + 0.4 * pulse.value
        }
    }

    QtObject {
        id: pulse
        property real value: 0
    }

    SequentialAnimation {
        running: summary.shown && !summary.locked
        loops: Animation.Infinite
        NumberAnimation { target: pulse; property: "value"; from: 0; to: 1; duration: 1100; easing.type: Easing.InOutSine }
        NumberAnimation { target: pulse; property: "value"; from: 1; to: 0; duration: 1100; easing.type: Easing.InOutSine }
    }
}

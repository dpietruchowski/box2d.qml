import QtQuick
import Pinball 1.0
import Dmd 1.0
import "."

Item {
    id: menu

    property var flow: null
    property var formatNumber: value => String(value)
    property bool shown: false
    property int chapterIndex: 0
    property real shake: 0
    property real topInset: 0
    property real bottomInset: 0
    property real leftInset: 0
    property real rightInset: 0

    readonly property var chapters: [
        {
            title: qsTr("LATARNIK"),
            roman: "I",
            introId: "f1.intro",
            preview: "chapter_lighthouse",
            background: "#1D2229",
            frame: "#14181D",
            line: "#3A424E",
            accent: Theme.amber
        }
    ]
    readonly property var chapter: chapters[chapterIndex]
    readonly property real unit: Math.min(content.width / 360, (content.height - content.width * 32 / 128) / 660)
    readonly property bool startLocked: flow ? flow.startLocked : false
    readonly property int score: flow ? flow.score : 0
    readonly property bool newRecord: flow ? flow.newRecord : false
    readonly property int record: {
        Quest.revision
        return Quest.highScore
    }
    readonly property string blurb: {
        Quest.revision
        const entry = Story.text(chapter.introId)
        return entry && entry.text ? entry.text : ""
    }

    readonly property bool covering: visible && opacity >= 1

    signal settingsRequested()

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
        const count = chapters.length
        const prevColor = chapterIndex > 0 ? "#" : "+"
        const nextColor = chapterIndex < count - 1 ? "#" : "+"
        let script = "dmd 1\nsize 128x32\nloop 0\n"
        script += "text " + quote(qsTr("ROZDZIAŁ %1 / %2").arg(chapterIndex + 1).arg(count)) + " font=3x5 color=+ x=center y=1\n"
        script += "text " + quote(chapter.title) + " font=10x14 color=# x=center y=9\n"
        script += "text \"<\" font=5x7 color=" + prevColor + " x=2 y=12\n"
        script += "text \">\" font=5x7 color=" + nextColor + " x=122 y=12\n"
        const recordLine = record > 0 ? qsTr("REKORD %1").arg(formatNumber(record)) : qsTr("PIERWSZA WACHTA")
        if (score > 0) {
            const scoreLine = (newRecord ? qsTr("NOWY REKORD %1") : qsTr("WYNIK %1")).arg(formatNumber(score))
            script += "text " + quote(scoreLine) + " font=3x5 color=# x=center y=26 from=0 to=2500\n"
            script += "text " + quote(recordLine) + " font=3x5 color=+ x=center y=26 from=2500 to=5000\n"
        } else {
            script += "text " + quote(recordLine) + " font=3x5 color=# x=center y=26\n"
        }
        return script
    }

    function refreshHeader() {
        if (shown)
            header.show(headerScene(), { name: "chapter" })
    }

    function step(direction) {
        const next = chapterIndex + direction
        if (next < 0 || next >= chapters.length) {
            bump.restart()
            GameSound.play("bump")
            return
        }
        chapterIndex = next
        GameSound.play("tick")
    }

    function start() {
        if (startLocked || !flow)
            return
        flow.start()
    }

    onShownChanged: refreshHeader()
    onChapterIndexChanged: refreshHeader()
    onScoreChanged: refreshHeader()
    onRecordChanged: refreshHeader()
    onNewRecordChanged: refreshHeader()
    Component.onCompleted: refreshHeader()

    Connections {
        target: GameLanguage
        function onCurrentChanged() { menu.refreshHeader() }
    }

    Keys.onPressed: function(event) {
        if (!shown)
            return
        if (event.key === Qt.Key_Left || event.key === Qt.Key_A) {
            step(-1)
            event.accepted = true
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_D) {
            step(1)
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            start()
            event.accepted = true
        } else if (event.key === Qt.Key_O || event.key === Qt.Key_Menu) {
            settingsRequested()
            event.accepted = true
        }
    }

    Rectangle {
        anchors.fill: parent
        color: menu.chapter.background
    }

    MouseArea {
        property real pressX: 0

        anchors.fill: parent
        onPressed: function(mouse) { pressX = mouse.x }
        onReleased: function(mouse) {
            const dx = mouse.x - pressX
            if (Math.abs(dx) > 40 * menu.unit)
                menu.step(dx < 0 ? 1 : -1)
            else
                menu.step(mouse.x < width / 2 ? -1 : 1)
        }
    }

    Item {
        id: content
        anchors.fill: parent
        anchors.topMargin: menu.topInset
        anchors.bottomMargin: menu.bottomInset
        anchors.leftMargin: menu.leftInset
        anchors.rightMargin: menu.rightInset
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

    Row {
        id: dots
        anchors.horizontalCenter: content.horizontalCenter
        anchors.top: header.bottom
        anchors.topMargin: 8 * menu.unit
        spacing: 6 * menu.unit
        height: 8 * menu.unit

        Repeater {
            model: Math.max(3, menu.chapters.length)

            Rectangle {
                required property int index
                width: 7 * menu.unit
                height: width
                radius: width / 2
                color: index === menu.chapterIndex ? menu.chapter.accent : menu.chapter.line
                opacity: index < menu.chapters.length ? 1 : 0.6
            }
        }
    }

    Image {
        anchors.right: content.right
        anchors.rightMargin: 12 * menu.unit
        anchors.top: header.bottom
        anchors.topMargin: 6 * menu.unit
        width: 30 * menu.unit
        height: width
        source: "qrc:/art/menu_gear.svg"
        sourceSize: Qt.size(Math.ceil(width * Screen.devicePixelRatio), Math.ceil(height * Screen.devicePixelRatio))
        opacity: gearArea.pressed ? 0.75 : 1

        MouseArea {
            id: gearArea
            anchors.fill: parent
            anchors.margins: -10 * menu.unit
            onClicked: {
                GameSound.play("tick")
                menu.settingsRequested()
            }
        }
    }

    Item {
        id: below
        anchors.left: content.left
        anchors.right: content.right
        anchors.top: dots.bottom
        anchors.bottom: content.bottom
    }

    Column {
        anchors.horizontalCenter: below.horizontalCenter
        anchors.verticalCenter: below.verticalCenter
        spacing: 16 * menu.unit

        Item {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            width: 308 * menu.unit
            height: width * 440 / 300

            transform: Translate { x: menu.shake * 10 * menu.unit }

            Image {
                anchors.fill: parent
                source: "qrc:/art/" + menu.chapter.preview + ".svg"
                sourceSize: Qt.size(Math.ceil(width * Screen.devicePixelRatio), Math.ceil(height * Screen.devicePixelRatio))
                smooth: true
            }

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 18 * menu.unit
                anchors.rightMargin: 18 * menu.unit
                anchors.bottomMargin: 14 * menu.unit
                spacing: 3 * menu.unit

                Text {
                    text: qsTr("ROZDZIAŁ %1").arg(menu.chapter.roman)
                    color: "#8D96A3"
                    font.pixelSize: 11 * menu.unit
                    font.letterSpacing: 1.5 * menu.unit
                }

                Text {
                    width: parent.width
                    text: menu.blurb
                    color: Theme.paint
                    font.pixelSize: 14 * menu.unit
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }
        }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 330 * menu.unit
            height: 104 * menu.unit

            Repeater {
                model: [-1, 1]

                Item {
                    required property int modelData
                    readonly property bool available: modelData < 0 ? menu.chapterIndex > 0 : menu.chapterIndex < menu.chapters.length - 1

                    x: modelData < 0 ? 0 : parent.width - width
                    anchors.verticalCenter: parent.verticalCenter
                    width: 108 * menu.unit
                    height: width * 52 / 124
                    rotation: modelData * -12
                    opacity: available ? 1 : 0.75

                    Image {
                        anchors.fill: parent
                        source: "qrc:/art/menu_flipper.svg"
                        sourceSize: Qt.size(Math.ceil(width * Screen.devicePixelRatio), Math.ceil(height * Screen.devicePixelRatio))
                        mirror: modelData > 0
                        opacity: flipperArea.pressed ? 0.75 : 1
                    }

                    Text {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: modelData * 10 * menu.unit
                        anchors.verticalCenterOffset: -2 * menu.unit
                        text: modelData < 0 ? "‹" : "›"
                        color: "#C9D3E0"
                        font.pixelSize: 32 * menu.unit
                        font.bold: true
                    }

                    MouseArea {
                        id: flipperArea
                        anchors.fill: parent
                        anchors.margins: -6 * menu.unit
                        onClicked: menu.step(modelData)
                    }
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: 118 * menu.unit
                height: width
                radius: width / 2
                color: menu.chapter.accent
                opacity: menu.startLocked ? 0.06 : 0.12 + 0.08 * glow.value
            }

            Rectangle {
                id: startButton
                anchors.centerIn: parent
                width: 96 * menu.unit
                height: width
                radius: width / 2
                scale: startArea.pressed ? 0.95 : 1
                opacity: menu.startLocked ? 0.5 : 1
                border.width: Math.max(1, 2 * menu.unit)
                border.color: "#FFD27A"
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#FFC46B" }
                    GradientStop { position: 0.55; color: "#F0A040" }
                    GradientStop { position: 1.0; color: "#B8641C" }
                }

                Text {
                    anchors.centerIn: parent
                    text: qsTr("START")
                    color: "#2A1A0C"
                    font.pixelSize: 15 * menu.unit
                    font.bold: true
                    font.letterSpacing: 1 * menu.unit
                }

                MouseArea {
                    id: startArea
                    anchors.fill: parent
                    onClicked: menu.start()
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 330 * menu.unit
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTr("Przesuń palcem lub stuknij bok ekranu, by zmienić rozdział")
            color: "#8D96A3"
            font.pixelSize: 11 * menu.unit
        }
    }

    QtObject {
        id: glow
        property real value: 0
    }

    SequentialAnimation {
        running: menu.shown && !menu.startLocked
        loops: Animation.Infinite
        NumberAnimation { target: glow; property: "value"; from: 0; to: 1; duration: 1100; easing.type: Easing.InOutSine }
        NumberAnimation { target: glow; property: "value"; from: 1; to: 0; duration: 1100; easing.type: Easing.InOutSine }
    }

    SequentialAnimation {
        id: bump
        NumberAnimation { target: menu; property: "shake"; to: 1; duration: 50 }
        NumberAnimation { target: menu; property: "shake"; to: -1; duration: 90 }
        NumberAnimation { target: menu; property: "shake"; to: 0.5; duration: 80 }
        NumberAnimation { target: menu; property: "shake"; to: 0; duration: 80 }
    }
}

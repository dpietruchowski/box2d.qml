import QtQuick
import Pinball 1.0
import Dmd 1.0
import "."

Item {
    id: settings

    property var palette: ({ background: "#1D2229", frame: "#14181D", line: "#3A424E", accent: Theme.amber })
    property bool shown: false
    property bool firstRun: false
    property real topInset: 0
    property real bottomInset: 0
    property real leftInset: 0
    property real rightInset: 0

    readonly property real unit: Math.min(content.width / 360, (content.height - content.width * 32 / 128) / 660)
    readonly property var languages: GameLanguage.languages
    readonly property int selected: {
        for (let i = 0; i < languages.length; ++i) {
            if (languages[i].code === GameLanguage.current)
                return i
        }
        return 0
    }
    readonly property var toggles: {
        const list = [
            { key: "musicEnabled", label: qsTr("Muzyka") },
            { key: "soundEnabled", label: qsTr("Dźwięki") }
        ]
        if (GameHaptics.available)
            list.push({ key: "vibrationEnabled", label: qsTr("Wibracje") })
        if (TapSensor.available)
            list.push({ key: "tapEnabled", label: qsTr("Szturchanie stołu stuknięciem") })
        return list
    }
    readonly property var languageWords: ["JĘZYK", "LANGUAGE", "IDIOMA", "SPRACHE", "LANGUE", "LINGUA", "ЯЗЫК", "DİL", "BAHASA"]

    signal closed()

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
        if (firstRun) {
            const step = 1400
            for (let i = 0; i < languageWords.length; ++i) {
                script += "text " + quote(languageWords[i]) + " font=10x14 color=# x=center y=9 from=" + (i * step)
                        + " to=" + ((i + 1) * step) + "\n"
            }
            return script
        }
        script += "text " + quote(qsTr("USTAWIENIA")) + " font=3x5 color=+ x=center y=1\n"
        script += "text " + quote(GameLanguage.upper(languages[selected].name)) + " font=5x7 color=# x=center y=13\n"
        return script
    }

    function refreshHeader() {
        if (shown)
            header.show(headerScene(), { name: "settings" })
    }

    function pick(index) {
        if (index < 0 || index >= languages.length)
            return
        const code = languages[index].code
        if (code === GameLanguage.current)
            return
        GameSound.play("tick")
        if (firstRun)
            GameLanguage.preview(code)
        else
            GameLanguage.choose(code)
    }

    function confirm() {
        if (!shown)
            return
        GameSound.play("tick")
        if (firstRun)
            GameLanguage.choose(GameLanguage.current)
        shown = false
        closed()
    }

    onShownChanged: refreshHeader()
    onFirstRunChanged: refreshHeader()

    Connections {
        target: GameLanguage
        function onCurrentChanged() { settings.refreshHeader() }
    }

    Keys.onPressed: function(event) {
        if (!shown)
            return
        switch (event.key) {
        case Qt.Key_Left:
        case Qt.Key_A:
            pick(selected - 1)
            break
        case Qt.Key_Right:
        case Qt.Key_D:
            pick(selected + 1)
            break
        case Qt.Key_Up:
        case Qt.Key_W:
            pick(selected - 2)
            break
        case Qt.Key_Down:
        case Qt.Key_S:
            pick(selected + 2)
            break
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Escape:
        case Qt.Key_Back:
            confirm()
            break
        }
        event.accepted = true
    }

    Rectangle {
        anchors.fill: parent
        color: settings.palette.background
    }

    MouseArea {
        anchors.fill: parent
    }

    Item {
        id: content
        anchors.fill: parent
        anchors.topMargin: settings.topInset
        anchors.bottomMargin: settings.bottomInset
        anchors.leftMargin: settings.leftInset
        anchors.rightMargin: settings.rightInset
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
        spacing: 16 * settings.unit

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 308 * settings.unit
            height: languageColumn.implicitHeight + 32 * settings.unit
            radius: 10 * settings.unit
            color: settings.palette.frame
            border.width: Math.max(1, 1.5 * settings.unit)
            border.color: settings.palette.line

            Column {
                id: languageColumn
                anchors.centerIn: parent
                width: parent.width - 32 * settings.unit
                spacing: 10 * settings.unit

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: GameLanguage.upper(qsTr("Język"))
                    color: "#8D96A3"
                    font.pixelSize: 11 * settings.unit
                    font.letterSpacing: 1.5 * settings.unit
                }

                Grid {
                    id: grid
                    columns: 2
                    spacing: 8 * settings.unit

                    Repeater {
                        model: settings.languages

                        Rectangle {
                            required property var modelData
                            required property int index
                            readonly property bool active: index === settings.selected

                            width: (languageColumn.width - grid.spacing) / 2
                            height: 38 * settings.unit
                            radius: height / 2
                            scale: languageArea.pressed ? 0.96 : 1
                            color: active ? settings.palette.accent : settings.palette.background
                            border.width: Math.max(1, 1.5 * settings.unit)
                            border.color: active ? "#FFD27A" : settings.palette.line

                            Text {
                                anchors.centerIn: parent
                                text: modelData.name
                                color: active ? "#2A1A0C" : Theme.paint
                                font.pixelSize: 14 * settings.unit
                                font.bold: active
                            }

                            MouseArea {
                                id: languageArea
                                anchors.fill: parent
                                onClicked: settings.pick(index)
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !settings.firstRun
            width: 308 * settings.unit
            height: toggleColumn.implicitHeight + 20 * settings.unit
            radius: 10 * settings.unit
            color: settings.palette.frame
            border.width: Math.max(1, 1.5 * settings.unit)
            border.color: settings.palette.line

            Column {
                id: toggleColumn
                anchors.centerIn: parent
                width: parent.width - 32 * settings.unit

                Repeater {
                    model: settings.toggles

                    Item {
                        required property var modelData
                        required property int index
                        readonly property bool on: GameSettings[modelData.key]

                        width: toggleColumn.width
                        height: 44 * settings.unit

                        Rectangle {
                            visible: index > 0
                            width: parent.width
                            height: Math.max(1, settings.unit)
                            color: settings.palette.line
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.right: toggle.left
                            anchors.rightMargin: 10 * settings.unit
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: Theme.paint
                            font.pixelSize: 14 * settings.unit
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            id: toggle
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 46 * settings.unit
                            height: 26 * settings.unit
                            radius: height / 2
                            color: on ? settings.palette.accent : settings.palette.background
                            border.width: Math.max(1, 1.5 * settings.unit)
                            border.color: on ? "#FFD27A" : settings.palette.line

                            Behavior on color { ColorAnimation { duration: 150 } }

                            Rectangle {
                                width: parent.height - 8 * settings.unit
                                height: width
                                radius: width / 2
                                anchors.verticalCenter: parent.verticalCenter
                                x: on ? parent.width - width - 4 * settings.unit : 4 * settings.unit
                                color: on ? "#2A1A0C" : "#8D96A3"

                                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                GameSettings[modelData.key] = !on
                                GameSound.play("tick")
                            }
                        }
                    }
                }
            }
        }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 118 * settings.unit
            height: width

            Rectangle {
                anchors.centerIn: parent
                width: parent.width
                height: width
                radius: width / 2
                color: settings.palette.accent
                opacity: 0.12 + 0.08 * glow.value
            }

            Rectangle {
                anchors.centerIn: parent
                width: 96 * settings.unit
                height: width
                radius: width / 2
                scale: confirmArea.pressed ? 0.95 : 1
                border.width: Math.max(1, 2 * settings.unit)
                border.color: "#FFD27A"
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#FFC46B" }
                    GradientStop { position: 0.55; color: "#F0A040" }
                    GradientStop { position: 1.0; color: "#B8641C" }
                }

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 12 * settings.unit
                    horizontalAlignment: Text.AlignHCenter
                    text: settings.firstRun ? qsTr("DALEJ") : qsTr("WRÓĆ")
                    color: "#2A1A0C"
                    font.pixelSize: 15 * settings.unit
                    font.bold: true
                    font.letterSpacing: 1 * settings.unit
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 9 * settings.unit
                }

                MouseArea {
                    id: confirmArea
                    anchors.fill: parent
                    onClicked: settings.confirm()
                }
            }
        }
    }

    QtObject {
        id: glow
        property real value: 0
    }

    SequentialAnimation {
        running: settings.shown
        loops: Animation.Infinite
        NumberAnimation { target: glow; property: "value"; from: 0; to: 1; duration: 1100; easing.type: Easing.InOutSine }
        NumberAnimation { target: glow; property: "value"; from: 1; to: 0; duration: 1100; easing.type: Easing.InOutSine }
    }
}

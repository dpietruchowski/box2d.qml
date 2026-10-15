import QtQuick
import QtQuick.Window
import "game"

Window {
    width: 420
    height: 840
    visible: true
    color: Theme.backdrop
    title: qsTr("Latarnik")

    Component.onCompleted: {
        if (Qt.platform.os === "android")
            showFullScreen()
    }

    Loader {
        objectName: "mainLoader"
        anchors.fill: parent
        focus: true
        source: "game/LighthouseGame.qml"
    }
}

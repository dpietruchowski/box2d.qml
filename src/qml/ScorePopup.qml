import QtQuick
import "game"

Text {
    id: popup

    color: Theme.amber
    font.pixelSize: 16
    font.bold: true
    style: Text.Outline
    styleColor: Theme.night

    Component.onCompleted: anim.start()

    ParallelAnimation {
        id: anim
        NumberAnimation { target: popup; property: "y"; to: popup.y - 40; duration: 700; easing.type: Easing.OutCubic }
        NumberAnimation { target: popup; property: "opacity"; to: 0; duration: 700; easing.type: Easing.InQuad }
        onFinished: popup.destroy()
    }
}

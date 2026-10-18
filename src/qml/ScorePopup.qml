import QtQuick
import "game"

Text {
    id: popup

    property bool big: false
    readonly property int lifeMs: big ? 1500 : 700

    color: big ? Theme.spark : Theme.amber
    font.pixelSize: big ? 30 : 16
    font.bold: true
    style: Text.Outline
    styleColor: Theme.night
    transformOrigin: Item.Center

    Component.onCompleted: anim.start()

    ParallelAnimation {
        id: anim
        NumberAnimation { target: popup; property: "y"; to: popup.y - (popup.big ? 90 : 40); duration: popup.lifeMs; easing.type: Easing.OutCubic }
        NumberAnimation { target: popup; property: "opacity"; to: 0; duration: popup.lifeMs; easing.type: Easing.InQuad }
        NumberAnimation { target: popup; property: "scale"; from: popup.big ? 0.4 : 1; to: popup.big ? 1.3 : 1; duration: popup.lifeMs; easing.type: Easing.OutBack }
        onFinished: popup.destroy()
    }
}

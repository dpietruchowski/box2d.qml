import QtQuick
import "game"

Text {
    id: popup

    property bool big: false
    property real startY: 0
    readonly property int lifeMs: big ? 1500 : 700

    visible: false
    color: big ? Theme.spark : Theme.amber
    font.pixelSize: big ? 30 : 16
    font.bold: true
    style: Text.Outline
    styleColor: Theme.night
    transformOrigin: Item.Center

    function show(label, isBig, centerX, atY) {
        anim.stop()
        big = isBig
        text = label
        startY = atY
        y = atY
        x = centerX - width / 2
        opacity = 1
        scale = big ? 0.4 : 1
        visible = true
        anim.restart()
    }

    ParallelAnimation {
        id: anim
        NumberAnimation { target: popup; property: "y"; to: popup.startY - (popup.big ? 90 : 40); duration: popup.lifeMs; easing.type: Easing.OutCubic }
        NumberAnimation { target: popup; property: "opacity"; to: 0; duration: popup.lifeMs; easing.type: Easing.InQuad }
        NumberAnimation { target: popup; property: "scale"; from: popup.big ? 0.4 : 1; to: popup.big ? 1.3 : 1; duration: popup.lifeMs; easing.type: Easing.OutBack }
        onFinished: popup.visible = false
    }
}

import QtQuick
import Dmd 1.0
import "."

DotMatrixDisplay {
    id: side

    property string scene: ""

    columns: 28
    rows: 32
    tint: Theme.amber
    dotGap: 0.2

    onSceneChanged: if (scene !== "") show(scene, { name: "side" })
    Component.onCompleted: if (scene !== "") show(scene, { name: "side" })
}

import QtQuick
import ".."

Gate {
    property real mirror: 1
    property vector2d hinge: Qt.vector2d(0, 0)
    property real hingeSide: 1
    property real hingeAngle: 0

    hingePosition: Qt.vector2d(mirror * hinge.x, hinge.y)
    side: mirror * hingeSide
    restAngle: mirror * hingeAngle
    closeTorque: 0.2
}

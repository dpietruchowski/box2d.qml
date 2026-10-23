pragma Singleton
import QtQuick

QtObject {
    readonly property real pixelsPerMeter: 100
    readonly property real gravityY: -7.6
    readonly property vector2d gravity: Qt.vector2d(0, gravityY)
    readonly property real gravityPx: -gravityY * pixelsPerMeter
    readonly property int maxStepsPerTick: 4
    readonly property int stepsPerTick: 8
    readonly property real maxSpeed: 4500

    readonly property real steelFriction: 1.0
    readonly property real steelRestitution: 1.0
    readonly property real captiveRestitution: 0.9

    readonly property real wallFriction: 0.2
    readonly property real laneGuideFriction: 0.02
    readonly property real wallRestitution: 0.4
    readonly property real rubberFriction: 0.8
    readonly property real rubberRestitution: 0.8
    readonly property real flipperFriction: 0.8
    readonly property real flipperRestitution: 0.5
    readonly property real flipperDensity: 0.09
    readonly property real flipperJointHertz: 120
    readonly property real flipperJointDamping: 2
    readonly property real flipperBraceAngle: 0.01
    readonly property real flipperTorque: 10
    readonly property real flipperReturnTorque: 1.5
    readonly property real flipperEndOpen: 0.02
    readonly property real flipperEndClose: 0.12
    readonly property real flipperUpSpeed: 200
    readonly property real flipperDownSpeed: 15
    readonly property real plasticFriction: 0.25
    readonly property real bumperRestitution: 0.5

    readonly property real slingKickSpeed: 950
    readonly property real slingFaceMargin: 0.15
    readonly property real bumperKickSpeed: 950
    readonly property real softBumperKickSpeed: 620
}

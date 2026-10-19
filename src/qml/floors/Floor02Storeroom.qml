import QtQuick
import Box2D 1.0
import Pinball 1.0
import "../kit"
import "../game"
import ".."
import "../kit/kit.js" as Kit

Floor {
    id: storeroom

    index: 2
    lampPosition: Qt.point(140, 99)

    readonly property bool hasKerosene: {
        Quest.revision
        return Quest.has("item.kerosene")
    }
    readonly property bool hasRope: {
        Quest.revision
        return Quest.has("item.rope")
    }
    readonly property int canCount: {
        Quest.revision
        return Quest.count("f2.kerosene")
    }
    readonly property int ropeCount: {
        Quest.revision
        return Quest.count("f2.ropes")
    }
    readonly property int canTotal: 5
    readonly property int tripsNeeded: 3
    readonly property color lampColor: Theme.amber
    readonly property color cartColor: Theme.spark
    readonly property color hoistColor: Theme.ochre
    readonly property vector2d lanternPosition: Qt.vector2d(140, 114)
    readonly property vector2d lampSpot: Qt.vector2d(140, 99)
    readonly property vector2d railFrom: Qt.vector2d(-45, 262)
    readonly property vector2d railTo: Qt.vector2d(75, 262)
    readonly property vector2d pickSpot: Qt.vector2d(-105, 58)
    readonly property vector2d pulleySpot: Qt.vector2d(-105, 336)
    readonly property vector2d dropSpot: Qt.vector2d(110, 312)
    readonly property vector2d ropeSpot: Qt.vector2d(-55, 0)
    readonly property vector2d canSpot: Qt.vector2d(55, -40)
    readonly property bool canWaiting: canCount >= canTotal && !hasKerosene
    readonly property vector2d sackSpot: Qt.vector2d(-150, 185)
    readonly property vector2d mouseCentre: Qt.vector2d(119, -4)

    function lampHit() {
        if (lit || !lampGoal.ready)
            return
        Quest.lightFloor(2)
        sound("match_strike")
        sound("flame_whoosh")
        sound("chime_chord")
        sound("light_on")
        haptic("light_on")
        lampWave.play()
        points(500, lampSpot)
        say("f2.lamp.lit")
    }

    function cartPushed(count) {
        sound("chime_1")
        Narrator.meter(qsTr("NAFTA"), count, canTotal)
        if (count < canTotal)
            say("f2.cans." + count)
    }

    function canFell() {
        sound("chime_chord")
        haptic("hit")
        points(200, railTo)
    }

    function kerosenePicked() {
        Quest.give("kerosene")
        sound("item_get")
        haptic("item_get")
        points(500, canSpot)
        say("f2.kerosene")
    }

    function basketLifted(count) {
        sound("chime_1")
        points(50, pickSpot)
        if (count < tripsNeeded)
            Narrator.meter(qsTr("LINA"), count, tripsNeeded)
    }

    function ropeCoiled() {
        sound("chime_chord")
        haptic("hit")
        points(200, ropeSpot)
    }

    function ropePicked() {
        if (hasRope)
            return
        Quest.give("rope")
        sound("item_get")
        haptic("item_get")
        points(500, ropeSpot)
        say("f2.rope.done")
    }

    function mouseHit() {
        points(5, mouseCentre)
        sayLock("f2.mouse")
    }

    onQuestHit: function(questId) {
        if (questId === "f2.mouse")
            mouseHit()
    }

    TableProp {
        id: lantern
        position: storeroom.lanternPosition
        artWidth: 56
        artHeight: 108
        art: ["f2_lantern_dark", "f2_lantern_lit"]
        stageAt: [1]
        parts: [{ points: [[-16, -53], [16, -53], [25, -42], [25, 2], [16, 12], [-16, 12], [-25, 2], [-25, -42]] }]
        pivot: Qt.vector2d(0, 54)
        swing: 18
        breaks: false
        needed: 1
        external: storeroom.lit ? 1 : 0
        active: lampGoal.ready
        showLamps: false
        kickSpeed: 300
        lightColor: storeroom.lampColor
        questId: "f2.lamp"
        onStruck: storeroom.lampHit()
        onBlocked: lampGoal.sayLock()
    }

    Objective {
        id: lampGoal
        step: "f2.lamp"
        color: storeroom.lampColor
        arrowSide: 1
        aim: storeroom.lampSpot
        along: 0.74
        lockText: "f2.lamp.dark"
    }

    LightWave {
        id: lampWave
        origin: storeroom.lampSpot
        durationMs: 900
        targets: [cart, hoist]
    }

    PropArt {
        position: Qt.vector2d(storeroom.railTo.x + 50, storeroom.railTo.y)
        artWidth: 24
        artHeight: 56
        image: "f2_railstop"
    }

    PropSlide {
        id: cart
        from: storeroom.railFrom
        to: storeroom.railTo
        steps: storeroom.canTotal
        artWidth: 76
        artHeight: 66
        art: ["f2_cart", "f2_cart_tilted", "f2_cart_empty"]
        stageAt: [3, storeroom.canTotal]
        parts: [{ points: [[-29, -33], [29, -33], [36, -24], [36, 24], [29, 33], [-29, 33], [-36, 24], [-36, -24]] }]
        lampCentre: Qt.vector2d(0, -43)
        lampSize: 11
        kickSpeed: 350
        questId: "f2.shelf"
        counter: "f2.kerosene"
        active: storeroom.lit
        lightColor: storeroom.cartColor
        onStruck: (count, at) => storeroom.cartPushed(count)
        onCompleted: storeroom.canFell()
        onBlocked: storeroom.sayLock("f2.dark")
    }

    PropPickup {
        position: storeroom.canSpot
        artWidth: 70
        artHeight: 38
        radius: 28
        image: "f2_can_fallen"
        lightColor: storeroom.cartColor
        present: storeroom.canWaiting
        questId: "f2.can"
        onCollected: storeroom.kerosenePicked()
    }

    ShotArrow {
        flipperSide: -1
        to: storeroom.canWaiting ? storeroom.canSpot : Qt.vector2d(50, 232)
        along: 0.6
        tint: storeroom.cartColor
        wanted: storeroom.lit && !storeroom.hasKerosene
    }

    ShotArrow {
        flipperSide: 1
        to: storeroom.canWaiting ? storeroom.canSpot : Qt.vector2d(-20, 232)
        along: 0.6
        tint: storeroom.cartColor
        wanted: storeroom.lit && !storeroom.hasKerosene
    }

    Bumper {
        id: sack
        position: storeroom.sackSpot
        radius: 22
        soft: true
        score: 0
        capped: false
        color: "transparent"
        rimColor: "transparent"
        soundName: "wood_creak"
    }

    PropArt {
        position: storeroom.sackSpot
        artWidth: 46
        artHeight: 52
        image: "f2_sack"
        lightColor: Theme.spark
    }

    PropArt {
        position: storeroom.pulleySpot
        artWidth: 56
        artHeight: 56
        image: "f2_pulley"
    }

    PropArt {
        position: storeroom.ropeSpot
        artWidth: 66
        artHeight: 40
        visible: storeroom.ropeCount > 0 && storeroom.ropeCount < storeroom.tripsNeeded
        image: visible ? "f2_rope_" + storeroom.ropeCount : ""
        lightColor: storeroom.hoistColor
    }

    PropPickup {
        position: storeroom.ropeSpot
        artWidth: 66
        artHeight: 40
        radius: 28
        image: "f2_rope_3"
        lightColor: storeroom.hoistColor
        present: storeroom.ropeCount >= storeroom.tripsNeeded && !storeroom.hasRope
        questId: "f2.rope"
        onCollected: storeroom.ropePicked()
    }

    PropHoist {
        id: hoist
        anchor: storeroom.pulleySpot
        pick: storeroom.pickSpot
        path: [storeroom.pickSpot, Qt.vector2d(storeroom.pickSpot.x, storeroom.dropSpot.y), storeroom.dropSpot]
        dropVelocity: Qt.vector2d(60, -60)
        artWidth: 66
        artHeight: 56
        mouthRadius: 18
        art: ["f2_basket", "f2_basket_full"]
        counter: "f2.ropes"
        needed: storeroom.tripsNeeded
        showLamps: false
        active: storeroom.lit && storeroom.ropeCount < storeroom.tripsNeeded
        lightColor: storeroom.hoistColor
        questId: "f2.loop"
        onLifted: count => storeroom.basketLifted(count)
        onCompleted: storeroom.ropeCoiled()
        onBlocked: if (!storeroom.lit) storeroom.sayLock("f2.dark")
    }

    ShotArrow {
        flipperSide: -1
        to: storeroom.ropeCount >= storeroom.tripsNeeded ? storeroom.ropeSpot : Qt.vector2d(storeroom.pickSpot.x, storeroom.pickSpot.y - 38)
        along: 0.7
        tint: storeroom.hoistColor
        wanted: storeroom.lit && !storeroom.hasRope
    }

    Mover {
        id: mouse
        from: Qt.vector2d(131, -4)
        to: Qt.vector2d(101, -4)
        bodyWidth: 34
        bodyHeight: 18
        drawBody: false
        questId: "f2.mouse"
        soundName: "chime_2"
    }

    PropArt {
        position: Qt.vector2d(116, 28)
        artWidth: 44
        artHeight: 36
        image: "f2_mousehole"
    }

    Item {
        z: 1
        x: mouse.position.x
        y: mouse.position.y
        transform: Scale { xScale: -mouse.heading }

        PropArt {
            artWidth: 36
            artHeight: 22
            image: "f2_mouse"
        }
    }
}

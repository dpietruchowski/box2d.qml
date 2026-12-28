#include <QtTest>
#include <QQmlComponent>
#include <QQmlEngine>

#include <memory>

#include "qb2body.h"
#include "qb2qmlmodule.h"
#include "qb2world.h"

namespace {

const char *NonFiniteScene = R"(
import QtQuick
import Box2D 1.0

World {
    gravity: Qt.vector2d(0, 0)

    Body {
        objectName: "badPosition"
        type: Body.Dynamic
        position: Qt.vector2d(0 / 0, 40)
        angle: 1 / 0
        fixtures: [
            Fixture { density: 1; shape: CircleShape { radius: 10 } }
        ]
    }

    Item {
        property vector2d physicsOffset: Qt.vector2d(0, 0 / 0)

        Body {
            objectName: "badOffset"
            type: Body.Static
            position: Qt.vector2d(10, 10)
            fixtures: [
                Fixture { shape: CircleShape { radius: 5 } }
            ]
        }
    }
}
)";


const char *SimulatedScene = R"(
import QtQuick
import Box2D 1.0

World {
    gravity: Qt.vector2d(0, 10)

    Item {
        objectName: "group"

        Body {
            objectName: "wall"
            type: Body.Static
            position: Qt.vector2d(0, 100)
            fixtures: [
                Fixture { shape: BoxShape { width: 200; height: 10 } }
            ]
        }

        Body {
            objectName: "ball"
            type: Body.Dynamic
            position: Qt.vector2d(0, 0)
            fixtures: [
                Fixture { density: 1; shape: CircleShape { radius: 5 } }
            ]
        }
    }
}
)";

const char *DisabledAncestorScene = R"(
import QtQuick
import Box2D 1.0

World {
    gravity: Qt.vector2d(0, 10)

    Item {
        property bool simulated: false

        Body {
            objectName: "ball"
            type: Body.Dynamic
            position: Qt.vector2d(0, 0)
            fixtures: [
                Fixture { density: 1; shape: CircleShape { radius: 5 } }
            ]
        }
    }
}
)";

const char *DisabledStaticScene = R"(
import QtQuick
import Box2D 1.0

World {
    gravity: Qt.vector2d(0, 10)

    Item {
        property bool simulated: false
        x: 15
        y: 40

        Body {
            objectName: "wall"
            type: Body.Static
            position: Qt.vector2d(30, 60)
            fixtures: [
                Fixture { shape: BoxShape { width: 80; height: 20 } }
            ]
        }
    }
}
)";

const char *SlidingScene = R"(
import QtQuick
import Box2D 1.0

World {
    gravity: Qt.vector2d(0, 0)
    stepsPerTick: 8

    Item {
        x: 30
        rotation: 20
        property vector2d physicsOffset: Qt.vector2d(5, 7)

        Repeater {
            model: 3
            Body {
                objectName: "slider" + index
                type: Body.Dynamic
                position: Qt.vector2d(index * 50, 0)
                velocity: Qt.vector2d(0, 40 + index * 25)
                linearDamping: 4
                fixtures: [
                    Fixture { density: 1; shape: CircleShape { radius: 5 } }
                ]
            }
        }
    }
}
)";

}

class TstBodyPosition : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void nonFiniteValuesDoNotReachBox2D();
    void unsimulatedSubtreeDoesNotMove();
    void bodyCreatedUnderUnsimulatedAncestorStaysDisabled();
    void disabledBodyItemSitsOnItsPoint();
    void staticBodyFollowsExplicitPosition();
    void staticBodyFollowsParentGeometry();
    void bodyCentreStaysOnItsPointUnderRotatedParent_data();
    void bodyCentreStaysOnItsPointUnderRotatedParent();
    void itemMatchesBodyUntilItSleeps();
};

void TstBodyPosition::initTestCase()
{
    QB2QmlModule::registerTypes();
}

void TstBodyPosition::nonFiniteValuesDoNotReachBox2D()
{
    QTest::ignoreMessage(QtWarningMsg, QRegularExpression("Body position ignored, not finite"));
    QTest::ignoreMessage(QtWarningMsg, QRegularExpression("Body angle ignored, not finite"));
    QTest::ignoreMessage(QtWarningMsg, QRegularExpression("Body not created, non-finite position"));

    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(NonFiniteScene, QUrl());
    std::unique_ptr<QObject> root(component.create());
    QVERIFY2(root, qPrintable(component.errorString()));
    auto *world = qobject_cast<QB2World *>(root.get());
    QVERIFY(world);

    auto *badPosition = root->findChild<QB2Body *>("badPosition");
    QVERIFY(badPosition);
    QVERIFY(b2Body_IsValid(badPosition->bodyId()));
    QCOMPARE(badPosition->position(), QVector2D(0, 0));
    QCOMPARE(badPosition->angle(), 0.0);

    auto *badOffset = root->findChild<QB2Body *>("badOffset");
    QVERIFY(badOffset);
    QVERIFY(!b2Body_IsValid(badOffset->bodyId()));

    QTest::ignoreMessage(QtWarningMsg, QRegularExpression("Body position ignored, not finite"));
    badPosition->setPosition(QVector2D(qQNaN(), 0));
    world->step();
    QVERIFY(qIsFinite(badPosition->position().x()));
}

void TstBodyPosition::unsimulatedSubtreeDoesNotMove()
{
    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(SimulatedScene, QUrl());
    std::unique_ptr<QObject> root(component.create());
    QVERIFY2(root, qPrintable(component.errorString()));
    auto *world = qobject_cast<QB2World *>(root.get());
    auto *group = root->findChild<QQuickItem *>("group");
    auto *ball = root->findChild<QB2Body *>("ball");
    QVERIFY(world && group && ball);

    world->setSubtreeSimulated(group, false);
    QVERIFY(!ball->simulated());
    QVERIFY(!b2Body_IsEnabled(ball->bodyId()));
    const QVector2D parked = ball->position();
    for (int i = 0; i < 20; ++i)
        world->step();
    QCOMPARE(ball->position(), parked);

    world->setSubtreeSimulated(group, true);
    QVERIFY(ball->simulated());
    QVERIFY(b2Body_IsEnabled(ball->bodyId()));
    for (int i = 0; i < 20; ++i)
        world->step();
    QVERIFY(ball->position().y() > parked.y());
}

void TstBodyPosition::bodyCreatedUnderUnsimulatedAncestorStaysDisabled()
{
    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(DisabledAncestorScene, QUrl());
    std::unique_ptr<QObject> root(component.create());
    QVERIFY2(root, qPrintable(component.errorString()));
    auto *world = qobject_cast<QB2World *>(root.get());
    auto *ball = root->findChild<QB2Body *>("ball");
    QVERIFY(world && ball);

    QVERIFY(!ball->simulated());
    QVERIFY(!b2Body_IsEnabled(ball->bodyId()));
    for (int i = 0; i < 20; ++i)
        world->step();
    QCOMPARE(ball->position(), QVector2D(0, 0));

    ball->setSimulated(true);
    for (int i = 0; i < 20; ++i)
        world->step();
    QVERIFY(ball->position().y() > 0);
}

void TstBodyPosition::disabledBodyItemSitsOnItsPoint()
{
    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(DisabledStaticScene, QUrl());
    std::unique_ptr<QObject> root(component.create());
    QVERIFY2(root, qPrintable(component.errorString()));
    auto *world = qobject_cast<QB2World *>(root.get());
    auto *wall = root->findChild<QB2Body *>("wall");
    QVERIFY(world && wall);

    QTest::qWait(20);
    QVERIFY(!wall->simulated());
    QVERIFY(wall->width() > 0);
    QVERIFY(!qFuzzyIsNull(wall->transformOriginPoint().x()));
    const QPointF centre = wall->mapToItem(world, wall->transformOriginPoint());
    const QVector2D point = wall->worldPosition();
    QVERIFY(qAbs(centre.x() - point.x()) < 0.01);
    QVERIFY(qAbs(centre.y() - point.y()) < 0.01);
}

void TstBodyPosition::staticBodyFollowsExplicitPosition()
{
    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(SimulatedScene, QUrl());
    std::unique_ptr<QObject> root(component.create());
    QVERIFY2(root, qPrintable(component.errorString()));
    auto *world = qobject_cast<QB2World *>(root.get());
    auto *wall = root->findChild<QB2Body *>("wall");
    QVERIFY(world && wall);

    const qreal before = wall->y();
    wall->setPosition(QVector2D(0, 300));
    QVERIFY(!qFuzzyCompare(wall->y() + 1, before + 1));
    world->step();
    QCOMPARE(wall->position(), QVector2D(0, 300));
}

void TstBodyPosition::staticBodyFollowsParentGeometry()
{
    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(SimulatedScene, QUrl());
    std::unique_ptr<QObject> root(component.create());
    QVERIFY2(root, qPrintable(component.errorString()));
    auto *world = qobject_cast<QB2World *>(root.get());
    auto *group = root->findChild<QQuickItem *>("group");
    auto *wall = root->findChild<QB2Body *>("wall");
    QVERIFY(world && group && wall);

    QTest::qWait(20);
    world->step();
    const QPointF centre(wall->width() / 2, wall->height() / 2);
    QVERIFY(wall->width() > 0);
    const QPointF before = wall->mapToItem(world, centre);

    group->setY(50);
    group->setX(-30);
    QTest::qWait(20);

    const QPointF afterMove = wall->mapToItem(world, centre);
    QVERIFY(qAbs(afterMove.x() - before.x()) < 0.01);
    QVERIFY(qAbs(afterMove.y() - before.y()) < 0.01);
    QCOMPARE(wall->position(), QVector2D(0, 100));
}

void TstBodyPosition::bodyCentreStaysOnItsPointUnderRotatedParent_data()
{
    QTest::addColumn<qreal>("parentAngle");
    QTest::newRow("positive") << 35.0;
    QTest::newRow("negative") << -35.0;
    QTest::newRow("quarter") << 90.0;
}

void TstBodyPosition::bodyCentreStaysOnItsPointUnderRotatedParent()
{
    QFETCH(qreal, parentAngle);

    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(SimulatedScene, QUrl());
    std::unique_ptr<QObject> root(component.create());
    QVERIFY2(root, qPrintable(component.errorString()));
    auto *world = qobject_cast<QB2World *>(root.get());
    auto *group = root->findChild<QQuickItem *>("group");
    auto *wall = root->findChild<QB2Body *>("wall");
    QVERIFY(world && group && wall);

    group->setX(40);
    group->setY(-25);
    group->setRotation(parentAngle);
    QTest::qWait(20);
    world->step();
    QTest::qWait(20);

    QVERIFY(wall->width() > 0);
    QVERIFY(!qFuzzyIsNull(wall->transformOriginPoint().x()));
    const QPointF centre = wall->mapToItem(world, wall->transformOriginPoint());
    const QVector2D position = wall->position();
    QVERIFY(qAbs(centre.x() - position.x()) < 0.01);
    QVERIFY(qAbs(centre.y() - position.y()) < 0.01);
}

void TstBodyPosition::itemMatchesBodyUntilItSleeps()
{
    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(SlidingScene, QUrl());
    std::unique_ptr<QObject> root(component.create());
    QVERIFY2(root, qPrintable(component.errorString()));
    auto *world = qobject_cast<QB2World *>(root.get());
    QVERIFY(world);
    QList<QB2Body *> sliders;
    for (QQuickItem *item : world->childItems().constFirst()->childItems())
        if (auto *body = qobject_cast<QB2Body *>(item))
            sliders.append(body);
    QCOMPARE(sliders.size(), 3);
    QTest::qWait(20);

    for (int i = 0; i < 240; ++i) {
        world->step();
        for (const QB2Body *body : std::as_const(sliders)) {
            const b2Vec2 point = b2Body_GetPosition(body->bodyId());
            const QPointF centre = body->mapToItem(world, body->transformOriginPoint());
            QVERIFY(qAbs(centre.x() - point.x * 100) < 1e-3);
            QVERIFY(qAbs(centre.y() - point.y * 100) < 1e-3);
        }
    }
    for (int i = 0; i < 3; ++i) {
        QVERIFY(!b2Body_IsAwake(sliders.at(i)->bodyId()));
        QVERIFY(sliders.at(i)->position().y() > 5);
    }
}

QTEST_MAIN(TstBodyPosition)
#include "tst_bodyposition.moc"

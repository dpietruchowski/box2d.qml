#include <QtTest>
#include <QQmlComponent>
#include <QQmlEngine>

#include <memory>

#include "qb2body.h"
#include "qb2qmlmodule.h"
#include "qb2world.h"

namespace {

std::unique_ptr<QObject> create(QQmlEngine &engine, const char *source)
{
    QQmlComponent component(&engine);
    component.setData(source, QUrl());
    std::unique_ptr<QObject> root(component.create());
    if (!root)
        qWarning() << component.errorString();
    return root;
}

}

class TstDeclaredValues : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void declaredVelocityStartsBody();
    void worldLimitsIgnoreDeclarationOrder_data();
    void worldLimitsIgnoreDeclarationOrder();
    void subStepCountIsAtLeastOne();
    void angleChangeIsAnnouncedOnce();
};

void TstDeclaredValues::initTestCase()
{
    QB2QmlModule::registerTypes();
}

void TstDeclaredValues::declaredVelocityStartsBody()
{
    QQmlEngine engine;
    const auto root = create(engine, R"(
import Box2D 1.0
import QtQuick
World {
    gravity: Qt.vector2d(0, 0)
    pixelsPerMeter: 50
    Body {
        type: Body.Dynamic
        velocity: Qt.vector2d(60, -30)
        angularVelocity: 2
        fixtures: [ Fixture { density: 1; shape: CircleShape { radius: 10 } } ]
    }
}
)");
    QVERIFY(root);
    auto *body = root->findChild<QB2Body *>();
    QVERIFY((body->velocity() - QVector2D(60, -30)).length() < 1e-3);
    QCOMPARE(body->angularVelocity(), 2.0);
    for (int i = 0; i < 60; ++i)
        qobject_cast<QB2World *>(root.get())->step();
    QVERIFY(qAbs(body->position().x() - 60) < 0.5);
    QVERIFY(qAbs(body->position().y() + 30) < 0.5);
    QVERIFY(qAbs(body->angle() - 2) < 0.05);
}

void TstDeclaredValues::worldLimitsIgnoreDeclarationOrder_data()
{
    QTest::addColumn<QByteArray>("source");
    QTest::newRow("scale last") << QByteArray(
        "import Box2D 1.0\nWorld { maximumLinearSpeed: 1000; hitEventThreshold: 200; pixelsPerMeter: 50 }");
    QTest::newRow("scale first") << QByteArray(
        "import Box2D 1.0\nWorld { pixelsPerMeter: 50; maximumLinearSpeed: 1000; hitEventThreshold: 200 }");
}

void TstDeclaredValues::worldLimitsIgnoreDeclarationOrder()
{
    QFETCH(QByteArray, source);
    QQmlEngine engine;
    const auto root = create(engine, source.constData());
    auto *world = qobject_cast<QB2World *>(root.get());
    QVERIFY(world);
    QCOMPARE(world->maximumLinearSpeed(), 1000.0);
    QCOMPARE(world->hitEventThreshold(), 200.0);
    QCOMPARE(b2World_GetMaximumLinearSpeed(world->worldId()), 20.0f);
    QCOMPARE(b2World_GetHitEventThreshold(world->worldId()), 4.0f);
}

void TstDeclaredValues::subStepCountIsAtLeastOne()
{
    QB2World world;
    QSignalSpy spy(&world, &QB2World::subStepCountChanged);
    QCOMPARE(world.subStepCount(), 4);
    world.setSubStepCount(8);
    QCOMPARE(world.subStepCount(), 8);
    world.setSubStepCount(0);
    QCOMPARE(world.subStepCount(), 1);
    QCOMPARE(spy.count(), 2);
}

void TstDeclaredValues::angleChangeIsAnnouncedOnce()
{
    QQmlEngine engine;
    const auto root = create(engine, "import Box2D 1.0\nWorld { Body { type: Body.Static } }");
    QVERIFY(root);
    auto *body = root->findChild<QB2Body *>();
    QSignalSpy spy(body, &QB2Body::angleChanged);
    body->setAngle(1.0);
    QCOMPARE(spy.count(), 1);
    QVERIFY(qAbs(body->angle() - 1.0) < 1e-3);
    body->setAngle(1.0);
    QCOMPARE(spy.count(), 1);
}

QTEST_MAIN(TstDeclaredValues)
#include "tst_declaredvalues.moc"

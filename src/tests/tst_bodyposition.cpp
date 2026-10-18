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

}

class TstBodyPosition : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void nonFiniteValuesDoNotReachBox2D();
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

QTEST_MAIN(TstBodyPosition)
#include "tst_bodyposition.moc"

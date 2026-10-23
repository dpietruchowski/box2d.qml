#include <QtTest>
#include <QQmlComponent>
#include <QQmlEngine>

#include <memory>

#include "qb2body.h"
#include "qb2qmlmodule.h"
#include "qb2world.h"

namespace {

const char *NestedStepScene = R"(
import QtQuick
import Box2D 1.0

World {
    id: world

    property var seen: []
    property bool burstDone: false

    gravity: Qt.vector2d(0, 0)

    function burst() {
        burstDone = true
        for (let i = 0; i < crowd.count; ++i)
            crowd.itemAt(i).position = Qt.vector2d(1000, 0)
        for (let i = 0; i < 10; ++i)
            world.step()
    }

    Body {
        type: Body.Static
        fixtures: [
            Fixture {
                sensor: true
                shape: BoxShape { width: 200; height: 200 }
            }
        ]
        onBeginContact: (own, other) => {
            world.seen = world.seen.concat([other.body.objectName])
            if (!world.burstDone)
                world.burst()
        }
    }

    Body {
        type: Body.Static
        position: Qt.vector2d(1000, 0)
        fixtures: [
            Fixture {
                sensor: true
                shape: BoxShape { width: 400; height: 400 }
            }
        ]
    }

    Repeater {
        model: 4

        Body {
            required property int index
            objectName: "guest" + index
            type: Body.Dynamic
            position: Qt.vector2d(-60 + 40 * index, 0)
            fixtures: [
                Fixture {
                    density: 1
                    shape: CircleShape { radius: 10 }
                }
            ]
        }
    }

    Repeater {
        id: crowd
        model: 40

        Body {
            required property int index
            objectName: "crowd" + index
            type: Body.Dynamic
            position: Qt.vector2d(-1000 - 30 * index, 0)
            fixtures: [
                Fixture {
                    density: 1
                    shape: CircleShape { radius: 10 }
                }
            ]
        }
    }
}
)";

const char *KinematicHingeScene = R"(
import QtQuick
import Box2D 1.0

World {
    id: world

    property alias arm: arm

    gravity: Qt.vector2d(0, -10)

    Body {
        id: arm
        type: Body.Kinematic
        position: Qt.vector2d(50, 0)
        fixtures: [
            Fixture {
                density: 1
                shape: BoxShape { width: 100; height: 10 }
            }
        ]
    }

    Body {
        id: anchor
        type: Body.Static
    }

    RevoluteJoint {
        bodyA: anchor
        bodyB: arm
        localAnchorA: Qt.point(0, 0)
        localAnchorB: Qt.point(-50, 0)
    }
}
)";

}

class TstWorldEvents : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void nestedStepKeepsOuterEvents();
    void kinematicHingeTogglesSimulation();
};

void TstWorldEvents::initTestCase()
{
    QB2QmlModule::registerTypes();
}

void TstWorldEvents::nestedStepKeepsOuterEvents()
{
    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(NestedStepScene, QUrl());
    std::unique_ptr<QObject> root(component.create());
    QVERIFY2(root, qPrintable(component.errorString()));
    auto *world = qobject_cast<QB2World *>(root.get());
    QVERIFY(world);

    world->step();

    const QStringList seen = root->property("seen").toStringList();
    QCOMPARE(seen.size(), 4);
    for (int i = 0; i < 4; ++i)
        QCOMPARE(seen.count(QStringLiteral("guest%1").arg(i)), 1);
}

void TstWorldEvents::kinematicHingeTogglesSimulation()
{
    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(KinematicHingeScene, QUrl());
    std::unique_ptr<QObject> root(component.create());
    QVERIFY2(root, qPrintable(component.errorString()));
    auto *world = qobject_cast<QB2World *>(root.get());
    QVERIFY(world);
    auto *arm = qobject_cast<QB2Body *>(root->property("arm").value<QObject *>());
    QVERIFY(arm);

    world->step();
    world->setSubtreeSimulated(world, false);
    world->setSubtreeSimulated(world, true);
    world->step();
    QCOMPARE(arm->type(), QB2Body::Kinematic);
    QCOMPARE(arm->angle(), 0.0);

    arm->setType(QB2Body::Dynamic);
    for (int i = 0; i < 30; ++i)
        world->step();
    QVERIFY(arm->angle() < -0.1);
    const QVector2D centre = arm->position();
    QVERIFY(qAbs(centre.length() - 50.0) < 2.0);
}

QTEST_MAIN(TstWorldEvents)
#include "tst_worldevents.moc"

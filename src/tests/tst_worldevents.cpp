#include <QtTest>
#include <QQmlComponent>
#include <QQmlEngine>

#include <memory>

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

}

class TstWorldEvents : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void nestedStepKeepsOuterEvents();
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

QTEST_MAIN(TstWorldEvents)
#include "tst_worldevents.moc"

#include <QtTest>
#include <QQmlComponent>
#include <QQmlEngine>

#include <memory>

#include "qb2body.h"
#include "qb2qmlmodule.h"
#include "qb2world.h"

namespace {

const char *DropScene = R"(
import QtQuick
import Box2D 1.0

World {
    property alias ball: ball

    gravity: Qt.vector2d(0, %1)
    materialMixing: %2

    Body {
        type: Body.Static
        fixtures: [
            Fixture {
                friction: 0.2
                restitution: 0.3
                shape: PolygonShape {
                    vertices: [Qt.point(-100, -10), Qt.point(100, -10), Qt.point(100, 0), Qt.point(-100, 0)]
                    radius: %3
                }
            }
        ]
    }

    Body {
        id: ball
        type: Body.Dynamic
        position: Qt.vector2d(0, 60)
        fixtures: [
            Fixture {
                density: 1
                friction: 1
                restitution: %4
                shape: CircleShape { radius: 10 }
            }
        ]
    }
}
)";

struct Drop
{
    std::unique_ptr<QQmlEngine> engine;
    std::unique_ptr<QObject> root;
    QB2World *world = nullptr;
    QB2Body *ball = nullptr;
};

Drop makeDrop(qreal gravity, const char *mixing, qreal radius, qreal restitution)
{
    Drop drop;
    drop.engine = std::make_unique<QQmlEngine>();
    QQmlComponent component(drop.engine.get());
    const QString source = QString::fromUtf8(DropScene)
                               .arg(gravity)
                               .arg(QString::fromLatin1(mixing))
                               .arg(radius)
                               .arg(restitution);
    component.setData(source.toUtf8(), QUrl());
    drop.root.reset(component.create());
    if (!drop.root)
        qWarning() << component.errorString();
    drop.world = qobject_cast<QB2World *>(drop.root.get());
    if (drop.world)
        drop.ball = drop.root->property("ball").value<QB2Body *>();
    return drop;
}

qreal reboundSpeed(const char *mixing)
{
    Drop drop = makeDrop(0, mixing, 0, 1);
    if (!drop.ball)
        return -1;
    drop.world->step();
    drop.ball->setVelocity(QVector2D(0, -600));
    qreal best = 0;
    for (int i = 0; i < 30; ++i) {
        drop.world->step();
        best = qMax(best, qreal(drop.ball->velocity().y()));
    }
    return best;
}

}

class TstWorldMaterials : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void defaultMixingKeepsLivelierSurface();
    void productMixingMultipliesRestitution();
    void polygonRadiusRoundsTheSurface();
};

void TstWorldMaterials::initTestCase()
{
    QB2QmlModule::registerTypes();
}

void TstWorldMaterials::defaultMixingKeepsLivelierSurface()
{
    const qreal speed = reboundSpeed("World.DefaultMixing");
    QVERIFY2(speed > 550, qPrintable(QString::number(speed)));
}

void TstWorldMaterials::productMixingMultipliesRestitution()
{
    const qreal speed = reboundSpeed("World.ProductMixing");
    QVERIFY2(speed > 140 && speed < 220, qPrintable(QString::number(speed)));
}

void TstWorldMaterials::polygonRadiusRoundsTheSurface()
{
    Drop drop = makeDrop(-10, "World.ProductMixing", 5, 0);
    QVERIFY(drop.ball);
    for (int i = 0; i < 180; ++i)
        drop.world->step();
    QVERIFY2(qAbs(drop.ball->position().y() - 15) < 1.5,
             qPrintable(QString::number(drop.ball->position().y())));
}

QTEST_MAIN(TstWorldMaterials)
#include "tst_worldmaterials.moc"

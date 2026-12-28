#include <QtTest>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickWindow>

#include <memory>

#include "qb2body.h"
#include "qb2chain.h"
#include "qb2fixture.h"
#include "qb2qmlmodule.h"
#include "qb2world.h"
#include "shapes/qb2circleshape.h"
#include "shapes/qb2polygonshape.h"

namespace {

const char *CircleScene = R"(
import QtQuick
import Box2D 1.0

World {
    gravity: Qt.vector2d(0, 0)

    Body {
        objectName: "body"
        type: Body.Dynamic
        position: Qt.vector2d(100, 100)
        fixtures: [
            Fixture {
                objectName: "fixture"
                density: 1
                shape: CircleShape { objectName: "circle"; radius: 20; fillColor: "red" }
            }
        ]
    }
}
)";

const char *ChainScene = R"(
import QtQuick
import Box2D 1.0

World {
    property int ballTouches: 0
    property int chainTouches: 0
    property bool sameBody: false

    Body {
        id: ground
        type: Body.Static
        Chain {
            objectName: "chain"
            points: [Qt.point(-300, 0), Qt.point(-100, 0), Qt.point(100, 0), Qt.point(300, 0)]
            onBeginContact: other => ++chainTouches
        }
    }

    Body {
        objectName: "ball"
        type: Body.Dynamic
        position: Qt.vector2d(0, -50)
        onBeginContact: (own, other) => { ++ballTouches; sameBody = other.body === ground }
        fixtures: [ Fixture { density: 1; shape: CircleShape { radius: 10 } } ]
    }
}
)";

const char *ShapesScene = R"(
import QtQuick
import Box2D 1.0

World {
    Body {
        fixtures: [ Fixture { objectName: "fixture"; shape: %1 } ]
    }
}
)";

struct Scene
{
    explicit Scene(const QString &source)
    {
        QQmlComponent component(&engine);
        component.setData(source.toUtf8(), QUrl());
        root.reset(component.create());
        if (!root)
            qWarning() << component.errorString();
        world = qobject_cast<QB2World *>(root.get());
    }

    template <typename T>
    T *find(const char *name) const
    {
        return root->findChild<T *>(QString::fromLatin1(name));
    }

    QQmlEngine engine;
    std::unique_ptr<QObject> root;
    QB2World *world = nullptr;
};

QVector<QPointF> regularPolygon(int count)
{
    QVector<QPointF> points;
    for (int i = 0; i < count; ++i)
        points.append(QPointF(50 * std::cos(2 * M_PI * i / count), 50 * std::sin(2 * M_PI * i / count)));
    return points;
}

}

class TstColliders : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void colourChangeRepaintsBody();
    void geometryChangeRebuildsShape();
    void replacedShapeIsUsed();
    void destroyedFixtureLeavesBody();
    void unusableShapeWarns_data();
    void unusableShapeWarns();
    void polygonRecoversAfterBadVertices();
    void declaredChainCarriesBall();
    void chainSettingsReachSegments();
    void chainFollowsPoints();
};

void TstColliders::initTestCase()
{
    QB2QmlModule::registerTypes();
    QQuickWindow::setGraphicsApi(QSGRendererInterface::Software);
}

void TstColliders::colourChangeRepaintsBody()
{
    Scene scene(CircleScene);
    QVERIFY(scene.world);
    QQuickWindow window;
    window.resize(200, 200);
    window.setColor(Qt::black);
    scene.world->setParentItem(window.contentItem());
    window.show();
    QVERIFY(QTest::qWaitForWindowExposed(&window));
    const auto centre = [&window]() { return window.grabWindow().pixelColor(100, 100); };
    QTRY_COMPARE(centre(), QColor(Qt::red));

    auto *circle = scene.find<QB2CircleShape>("circle");
    circle->setFillColor(Qt::blue);
    QTRY_COMPARE(centre(), QColor(Qt::blue));
    circle->setRenderingEnabled(false);
    QTRY_COMPARE(centre(), QColor(Qt::black));
}

void TstColliders::geometryChangeRebuildsShape()
{
    Scene scene(CircleScene);
    QVERIFY(scene.world);
    auto *body = scene.find<QB2Body>("body");
    QTRY_COMPARE(qRound(body->width()), 40);
    const float mass = b2Body_GetMass(body->bodyId());

    scene.find<QB2CircleShape>("circle")->setRadius(50);
    QCOMPARE(b2Shape_GetCircle(scene.find<QB2Fixture>("fixture")->shapeId()).radius, 0.5f);
    QVERIFY(qAbs(b2Body_GetMass(body->bodyId()) / mass - 6.25f) < 0.01f);
    QTRY_COMPARE(qRound(body->width()), 100);
    QCOMPARE(body->position(), QVector2D(100, 100));
}

void TstColliders::replacedShapeIsUsed()
{
    Scene scene(CircleScene);
    QVERIFY(scene.world);
    auto *fixture = scene.find<QB2Fixture>("fixture");
    auto *polygon = new QB2PolygonShape;
    polygon->setVertices(regularPolygon(5));
    QPointer<QB2Shape> old = fixture->shape();
    fixture->setShape(polygon);
    QCOMPARE(b2Shape_GetType(fixture->shapeId()), b2_polygonShape);
    QCOMPARE(b2Body_GetShapeCount(fixture->body()->bodyId()), 1);
    old->setFillColor(Qt::green);
    delete polygon;
    QVERIFY(!b2Shape_IsValid(fixture->shapeId()));
}

void TstColliders::destroyedFixtureLeavesBody()
{
    Scene scene(CircleScene);
    QVERIFY(scene.world);
    auto *body = scene.find<QB2Body>("body");
    QTRY_COMPARE(qRound(body->width()), 40);
    delete scene.find<QB2Fixture>("fixture");
    QCOMPARE(b2Body_GetShapeCount(body->bodyId()), 0);
    QImage canvas(40, 40, QImage::Format_ARGB32_Premultiplied);
    canvas.fill(Qt::transparent);
    QPainter painter(&canvas);
    body->paint(&painter);
    QCOMPARE(canvas.pixelColor(20, 20).alpha(), 0);
}

void TstColliders::unusableShapeWarns_data()
{
    QTest::addColumn<QString>("shape");
    QTest::newRow("empty box") << "BoxShape { width: 0; height: 10 }";
    QTest::newRow("negative circle") << "CircleShape { radius: -1 }";
    QTest::newRow("zero capsule") << "CapsuleShape { length: 0; radius: 5 }";
    QTest::newRow("zero segment") << "SegmentShape { point1: Qt.point(1, 1); point2: Qt.point(1, 1) }";
    QTest::newRow("no vertices") << "PolygonShape {}";
    QTest::newRow("line") << "PolygonShape { vertices: [Qt.point(0, 0), Qt.point(50, 0), Qt.point(100, 0)] }";
    QTest::newRow("nine vertices")
        << "PolygonShape { vertices: { let v = []; for (let i = 0; i < 9; ++i)"
           " v.push(Qt.point(50 * Math.cos(i * 0.7), 50 * Math.sin(i * 0.7))); return v } }";
}

void TstColliders::unusableShapeWarns()
{
    QFETCH(QString, shape);
    QTest::ignoreMessage(QtWarningMsg, QRegularExpression("Shape not created: "));
    Scene scene(QString::fromLatin1(ShapesScene).arg(shape));
    QVERIFY(scene.world);
    QVERIFY(!b2Shape_IsValid(scene.find<QB2Fixture>("fixture")->shapeId()));
    scene.world->step();
}

void TstColliders::polygonRecoversAfterBadVertices()
{
    Scene scene(QString::fromLatin1(ShapesScene)
                    .arg("PolygonShape { vertices: [Qt.point(0, 0), Qt.point(50, 0), Qt.point(0, 50)] }"));
    QVERIFY(scene.world);
    auto *fixture = scene.find<QB2Fixture>("fixture");
    auto *polygon = qobject_cast<QB2PolygonShape *>(fixture->shape());
    QVERIFY(b2Shape_IsValid(fixture->shapeId()));
    QTest::ignoreMessage(QtWarningMsg, QRegularExpression("Shape not created: polygon"));
    polygon->setVertices(regularPolygon(9));
    QVERIFY(!b2Shape_IsValid(fixture->shapeId()));
    polygon->setVertices(regularPolygon(8));
    QCOMPARE(b2Shape_GetPolygon(fixture->shapeId()).count, 8);
}

void TstColliders::declaredChainCarriesBall()
{
    Scene scene(ChainScene);
    QVERIFY(scene.world);
    for (int i = 0; i < 180; ++i)
        scene.world->step();
    QVERIFY(qAbs(scene.find<QB2Body>("ball")->position().y() + 10) < 1);
    QCOMPARE(scene.root->property("ballTouches").toInt(), 1);
    QCOMPARE(scene.root->property("chainTouches").toInt(), 1);
    QVERIFY(scene.root->property("sameBody").toBool());
}

void TstColliders::chainSettingsReachSegments()
{
    Scene scene(ChainScene);
    QVERIFY(scene.world);
    auto *chain = scene.find<QB2Chain>("chain");
    chain->setIsLoop(true);
    chain->setFriction(0.75);
    chain->setRestitution(0.5);
    chain->setCategories(4);
    chain->setCollidesWith(2);
    chain->setEnableHitEvents(true);
    chain->setEnableContactEvents(false);

    const int count = b2Chain_GetSegmentCount(chain->chainId());
    QCOMPARE(count, 4);
    QVector<b2ShapeId> segments(count);
    b2Chain_GetSegments(chain->chainId(), segments.data(), count);
    for (const b2ShapeId &id : std::as_const(segments)) {
        QCOMPARE(b2Shape_GetFriction(id), 0.75f);
        QCOMPARE(b2Shape_GetRestitution(id), 0.5f);
        QCOMPARE(b2Shape_GetFilter(id).categoryBits, quint64(4));
        QCOMPARE(b2Shape_GetFilter(id).maskBits, quint64(2));
        QVERIFY(b2Shape_AreHitEventsEnabled(id));
        QVERIFY(!b2Shape_AreContactEventsEnabled(id));
    }
}

void TstColliders::chainFollowsPoints()
{
    Scene scene(ChainScene);
    QVERIFY(scene.world);
    auto *chain = scene.find<QB2Chain>("chain");
    const QVector<QPointF> points = chain->points();
    QVERIFY(b2Chain_IsValid(chain->chainId()));
    chain->setPoints({});
    QVERIFY(!b2Chain_IsValid(chain->chainId()));
    QTest::ignoreMessage(QtWarningMsg, QRegularExpression("Chain not created: needs at least 4"));
    chain->setPoints(points.mid(1));
    chain->setPoints(points);
    QVERIFY(b2Chain_IsValid(chain->chainId()));
}

QTEST_MAIN(TstColliders)
#include "tst_colliders.moc"

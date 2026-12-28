#include <QtTest>
#include <QQmlComponent>
#include <QQmlEngine>

#include <memory>

#include "joints/qb2joint.h"
#include "qb2body.h"
#include "qb2qmlmodule.h"
#include "qb2world.h"

namespace {

const char *JointScene = R"(
import QtQuick
import Box2D 1.0

World {
    property int ready: 0
    gravity: Qt.vector2d(0, 0)

    Body { id: a; type: Body.Static; angle: %2 }
    Body {
        id: b
        objectName: "b"
        type: Body.Dynamic
        angle: %3
        fixtures: [ Fixture { density: 1; shape: BoxShape { width: 40; height: 10 } } ]
    }
    %1 {
        objectName: "joint"
        bodyA: a
        bodyB: b
        onJointReady: ++ready
        %4
    }
}
)";

struct Scene
{
    Scene(const char *type, qreal angleA, qreal angleB, const char *extra)
    {
        QQmlComponent component(&engine);
        component.setData(QString::fromLatin1(JointScene).arg(QLatin1String(type)).arg(angleA).arg(angleB)
                              .arg(QLatin1String(extra)).toUtf8(), QUrl());
        root.reset(component.create());
        if (!root)
            qWarning() << component.errorString();
        world = qobject_cast<QB2World *>(root.get());
    }

    QQmlEngine engine;
    std::unique_ptr<QObject> root;
    QB2World *world = nullptr;
};

}

class TstJoints : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void everyJointAnnouncesItself_data();
    void everyJointAnnouncesItself();
    void referenceAngleIsHeld_data();
    void referenceAngleIsHeld();
};

void TstJoints::initTestCase()
{
    QB2QmlModule::registerTypes();
}

void TstJoints::everyJointAnnouncesItself_data()
{
    QTest::addColumn<QByteArray>("type");
    for (const char *type : {"RevoluteJoint", "DistanceJoint", "PrismaticJoint", "WeldJoint",
                             "WheelJoint", "MotorJoint", "FilterJoint"})
        QTest::newRow(type) << QByteArray(type);
}

void TstJoints::everyJointAnnouncesItself()
{
    QFETCH(QByteArray, type);
    Scene scene(type.constData(), 0, 0, "constraintHertz: 30");
    QVERIFY(scene.world);
    auto *joint = scene.root->findChild<QB2Joint *>("joint");
    QVERIFY(joint);
    QTRY_COMPARE(scene.root->property("ready").toInt(), 1);
    QVERIFY(b2Joint_IsValid(joint->jointId()));
    float hertz = 0;
    float damping = 0;
    b2Joint_GetConstraintTuning(joint->jointId(), &hertz, &damping);
    QCOMPARE(hertz, 30.0f);
    scene.world->step();
}

void TstJoints::referenceAngleIsHeld_data()
{
    QTest::addColumn<QByteArray>("type");
    QTest::addColumn<QByteArray>("extra");
    QTest::newRow("weld") << QByteArray("WeldJoint") << QByteArray();
    QTest::newRow("prismatic along x") << QByteArray("PrismaticJoint") << QByteArray();
    QTest::newRow("prismatic along y") << QByteArray("PrismaticJoint") << QByteArray("localAxisA: Qt.point(0, 1)");
}

void TstJoints::referenceAngleIsHeld()
{
    QFETCH(QByteArray, type);
    QFETCH(QByteArray, extra);
    for (const qreal reference : {0.0, 0.5}) {
        Scene scene(type.constData(), 0.25, 0.25,
                    (extra + "\nreferenceAngle: " + QByteArray::number(reference)).constData());
        QVERIFY(scene.world);
        for (int i = 0; i < 120; ++i)
            scene.world->step();
        const qreal angle = scene.root->findChild<QB2Body *>("b")->angle();
        QVERIFY2(qAbs(angle - 0.25 - reference) < 0.01, qPrintable(QString::number(angle)));
    }
}

QTEST_MAIN(TstJoints)
#include "tst_joints.moc"

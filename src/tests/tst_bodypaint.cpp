#include <QtTest>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSGImageNode>

#include <memory>

#include "qb2body.h"
#include "qb2qmlmodule.h"
#include "shapes/qb2shape.h"

namespace {

class ProbeBody : public QB2Body
{
    Q_OBJECT

public:
    using QB2Body::QB2Body;

    int frames = 0;
    int linearImageFrames = 0;

protected:
    QSGNode *updatePaintNode(QSGNode *oldNode, UpdatePaintNodeData *data) override
    {
        QSGNode *node = QB2Body::updatePaintNode(oldNode, data);
        if (node) {
            ++frames;
            auto *image = dynamic_cast<QSGImageNode *>(node);
            if (image && image->filtering() == QSGTexture::Linear)
                ++linearImageFrames;
        }
        return node;
    }
};

const char *FlippedScene = R"(
import QtQuick
import Box2D 1.0
import BodyPaintTest 1.0

Item {
    width: 200
    height: 200

    World {
        anchors.fill: parent
        gravity: Qt.vector2d(0, 0)
        transform: Scale { origin.y: 100; yScale: -0.876882195; xScale: 0.876882195 }

        ProbeBody {
            objectName: "probe"
            type: Body.Static
            position: Qt.vector2d(100, 100)
            fixtures: [
                Fixture {
                    shape: CircleShape { radius: 20; fillColor: "red" }
                }
            ]
        }
    }
}
)";

}

class TstBodyPaint : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void softwareBackendUsesSmoothImageNode();
    void onlyVisibleShapesTakeANode();
};

void TstBodyPaint::initTestCase()
{
    QB2QmlModule::registerTypes();
    qmlRegisterType<ProbeBody>("BodyPaintTest", 1, 0, "ProbeBody");
    QQuickWindow::setGraphicsApi(QSGRendererInterface::Software);
}

void TstBodyPaint::softwareBackendUsesSmoothImageNode()
{
    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(FlippedScene, QUrl());
    std::unique_ptr<QObject> root(component.create());
    QVERIFY2(root, qPrintable(component.errorString()));

    QQuickWindow window;
    window.resize(200, 200);
    window.setColor(Qt::black);
    auto *rootItem = qobject_cast<QQuickItem *>(root.get());
    QVERIFY(rootItem);
    rootItem->setParentItem(window.contentItem());
    window.show();
    QVERIFY(QTest::qWaitForWindowExposed(&window));
    QCOMPARE(window.rendererInterface()->graphicsApi(), QSGRendererInterface::Software);

    auto *probe = root->findChild<ProbeBody *>("probe");
    QVERIFY(probe);
    QTRY_VERIFY(probe->width() > 0);
    QTRY_VERIFY(probe->frames > 0);
    QCOMPARE(probe->linearImageFrames, probe->frames);

    const QPointF center = probe->mapToScene(probe->transformOriginPoint());
    const QImage shot = window.grabWindow();
    const QColor pixel = shot.pixelColor(center.toPoint());
    QVERIFY2(pixel.red() > 200 && pixel.green() < 50, qPrintable(pixel.name()));
}

void TstBodyPaint::onlyVisibleShapesTakeANode()
{
    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(FlippedScene, QUrl());
    std::unique_ptr<QObject> root(component.create());
    QVERIFY2(root, qPrintable(component.errorString()));
    auto *probe = root->findChild<ProbeBody *>("probe");
    auto *shape = root->findChild<QB2Shape *>();
    QVERIFY(probe && shape);
    shape->setRenderingEnabled(false);

    QQuickWindow window;
    window.resize(200, 200);
    window.setColor(Qt::black);
    qobject_cast<QQuickItem *>(root.get())->setParentItem(window.contentItem());
    window.show();
    QVERIFY(QTest::qWaitForWindowExposed(&window));
    QTRY_VERIFY(probe->width() > 0);
    window.grabWindow();
    QCOMPARE(probe->frames, 0);

    const auto pixel = [&]() {
        QCoreApplication::processEvents();
        return window.grabWindow().pixelColor(probe->mapToScene(probe->transformOriginPoint()).toPoint());
    };
    shape->setRenderingEnabled(true);
    QVERIFY(pixel().red() > 200);
    QVERIFY(probe->frames > 0);

    shape->setFillColor(Qt::transparent);
    shape->setStrokeWidth(0);
    const int before = probe->frames;
    QCOMPARE(pixel(), QColor(Qt::black));
    QCOMPARE(probe->frames, before);

    probe->setShowBoundingBox(true);
    pixel();
    QVERIFY(probe->frames > before);
}

QTEST_MAIN(TstBodyPaint)
#include "tst_bodypaint.moc"

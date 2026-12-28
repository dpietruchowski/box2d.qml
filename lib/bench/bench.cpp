#include <QElapsedTimer>
#include <QGuiApplication>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickWindow>

#include <algorithm>
#include <cstdio>
#include <functional>
#include <memory>

#include "qb2body.h"
#include "qb2qmlmodule.h"
#include "qb2world.h"
#include "shapes/qb2shape.h"

namespace {

constexpr int rounds = 9;

const char *MovingScene = R"(
import QtQuick
import Box2D 1.0

World {
    width: 800; height: 800
    gravity: Qt.vector2d(0, 0)
    %2
    Repeater {
        model: %1
        Body {
            type: %3
            position: Qt.vector2d(20 + (index % 40) * 20, 20 + Math.floor(index / 40) * 20)
            velocity: %4
            fixtures: [
                Fixture {
                    density: 1
                    collidesWith: 0
                    shape: CircleShape { radius: 8; renderingEnabled: %5 }
                }
            ]
        }
    }
    %6
}
)";

const char *PileScene = R"(
import QtQuick
import Box2D 1.0

World {
    width: 800; height: 800
    stepsPerTick: 8
    Body {
        type: Body.Static
        position: Qt.vector2d(400, 780)
        fixtures: [ Fixture { shape: BoxShape { width: 2000; height: 20 } } ]
    }
    Repeater {
        model: %1
        Body {
            type: Body.Dynamic
            position: Qt.vector2d(200 + (index % 20) * 20 + (index % 3), 760 - Math.floor(index / 20) * 20)
            fixtures: [ Fixture { density: 1; restitution: 0.4; shape: CircleShape { radius: 9 } } ]
        }
    }
}
)";

QString moving(int count, const char *type, const char *velocity, bool drawn, int depth = 0)
{
    QString open;
    QString close;
    for (int i = 0; i < depth; ++i) {
        open += QStringLiteral("Item { x: 3; y: 5; rotation: 2; property vector2d physicsOffset: Qt.vector2d(1, 2)\n");
        close += QLatin1Char('}');
    }
    return QString::fromLatin1(MovingScene)
        .arg(count).arg(open, QLatin1String(type), QLatin1String(velocity),
                        QLatin1String(drawn ? "true" : "false"), close);
}

class Scene
{
public:
    explicit Scene(const QString &source)
    {
        QQmlComponent component(&m_engine);
        component.setData(source.toUtf8(), QUrl());
        m_root.reset(component.create());
        if (!m_root)
            qFatal("%s", qPrintable(component.errorString()));
        world = qobject_cast<QB2World *>(m_root.get());
        QCoreApplication::processEvents();
        QCoreApplication::processEvents();
    }

private:
    QQmlEngine m_engine;
    std::unique_ptr<QObject> m_root;

public:
    QB2World *world = nullptr;
};

double median(QList<double> values)
{
    std::sort(values.begin(), values.end());
    return values.at(values.size() / 2);
}

void measureStep(const char *name, const QString &source, int steps)
{
    Scene scene(source);
    for (int i = 0; i < 60; ++i)
        scene.world->step();
    QList<double> total;
    QList<double> engine;
    for (int round = 0; round < rounds; ++round) {
        double box2d = 0;
        const auto collect = [&]() { box2d += b2World_GetProfile(scene.world->worldId()).step; };
        QElapsedTimer clock;
        clock.start();
        for (int i = 0; i < steps; ++i) {
            scene.world->step();
            collect();
        }
        total.append(clock.nsecsElapsed() / 1e3 / steps);
        engine.append(box2d * 1e3 / steps * scene.world->stepsPerTick());
    }
    const double all = median(total);
    const double inside = median(engine);
    std::printf("%-34s %10.1f %10.1f %10.1f\n", name, all, inside, all - inside);
    std::fflush(stdout);
}

void measureFrame(const char *name, const QString &source, int frames,
                  const std::function<void(QB2World *, int)> &change)
{
    Scene scene(source);
    QQuickWindow window;
    window.resize(800, 800);
    scene.world->setParentItem(window.contentItem());
    window.show();
    QCoreApplication::processEvents();
    window.grabWindow();
    QList<double> times;
    for (int round = 0; round < rounds; ++round) {
        qint64 spent = 0;
        for (int i = 0; i < frames; ++i) {
            change(scene.world, i);
            QCoreApplication::processEvents();
            QElapsedTimer clock;
            clock.start();
            window.grabWindow();
            spent += clock.nsecsElapsed();
        }
        times.append(spent / 1e3 / frames);
    }
    std::printf("%-34s %10.1f\n", name, median(times));
    std::fflush(stdout);
    scene.world->setParentItem(nullptr);
}

void measureCreation(const char *name, const QString &source)
{
    QList<double> times;
    for (int round = 0; round < rounds; ++round) {
        QElapsedTimer clock;
        clock.start();
        Scene scene(source);
        times.append(clock.nsecsElapsed() / 1e3);
    }
    std::printf("%-34s %10.1f\n", name, median(times));
    std::fflush(stdout);
}

}

int main(int argc, char **argv)
{
    qputenv("QT_QPA_PLATFORM", "offscreen");
    QQuickWindow::setGraphicsApi(QSGRendererInterface::Software);
    QGuiApplication app(argc, argv);
    QB2QmlModule::registerTypes();

    const char *slow = "Qt.vector2d(12, 9)";
    const char *still = "Qt.vector2d(0, 0)";

    std::printf("%-34s %10s %10s %10s\n", "world step [us]", "total", "box2d", "wrapper");
    measureStep("1000 moving", moving(1000, "Body.Dynamic", slow, true), 100);
    measureStep("1000 moving, 4 parents deep", moving(1000, "Body.Dynamic", slow, true, 4), 30);
    measureStep("1000 kinematic at rest", moving(1000, "Body.Kinematic", still, true), 200);
    measureStep("1000 dynamic asleep", moving(1000, "Body.Dynamic", still, true), 200);
    measureStep("1000 static", moving(1000, "Body.Static", still, true), 200);
    measureStep("400 in a pile, 8 steps per tick", QString::fromLatin1(PileScene).arg(400), 20);

    const auto step = [](QB2World *world, int) { world->step(); };
    const auto recolour = [](QB2World *world, int i) {
        for (QB2Shape *shape : world->findChildren<QB2Shape *>())
            shape->setFillColor(i % 2 ? Qt::red : Qt::blue);
        for (QQuickItem *item : world->childItems())
            for (QB2Shape *shape : item->findChildren<QB2Shape *>())
                shape->setFillColor(i % 2 ? Qt::red : Qt::blue);
    };
    std::printf("\n%-34s %10s\n", "frame [us]", "total");
    measureFrame("500 drawn, moving", moving(500, "Body.Dynamic", slow, true), 10, step);
    measureFrame("500 not drawn, moving", moving(500, "Body.Dynamic", slow, false), 10, step);
    measureFrame("500 drawn, recoloured", moving(500, "Body.Static", still, true), 10, recolour);
    measureFrame("500 not drawn, recoloured", moving(500, "Body.Static", still, false), 10, recolour);

    std::printf("\n%-34s %10s\n", "creation [us]", "total");
    measureCreation("500 bodies", moving(500, "Body.Dynamic", still, true));
    measureCreation("500 bodies, 4 parents deep", moving(500, "Body.Dynamic", still, true, 4));
    return 0;
}

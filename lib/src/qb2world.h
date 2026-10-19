#pragma once

#include <QQuickItem>
#include <QVector2D>
#include <QQmlListProperty>
#include <QTimer>
#include <QElapsedTimer>
#include <box2d/box2d.h>

class QB2Body;
class QB2Fixture;

class QB2World : public QQuickItem
{
    Q_OBJECT
    Q_PROPERTY(QVector2D gravity READ gravity WRITE setGravity NOTIFY gravityChanged)
    Q_PROPERTY(bool running READ running WRITE setRunning NOTIFY runningChanged)
    Q_PROPERTY(qreal timeStep READ timeStep WRITE setTimeStep NOTIFY timeStepChanged)
    Q_PROPERTY(int stepsPerTick READ stepsPerTick WRITE setStepsPerTick NOTIFY stepsPerTickChanged)
    Q_PROPERTY(int velocityIterations READ velocityIterations WRITE setVelocityIterations NOTIFY velocityIterationsChanged)
    Q_PROPERTY(int positionIterations READ positionIterations WRITE setPositionIterations NOTIFY positionIterationsChanged)
    Q_PROPERTY(QQmlListProperty<QB2Body> bodies READ bodies)
    Q_PROPERTY(qreal pixelsPerMeter READ pixelsPerMeter WRITE setPixelsPerMeter NOTIFY pixelsPerMeterChanged)
    Q_PROPERTY(qreal hitEventThreshold READ hitEventThreshold WRITE setHitEventThreshold NOTIFY hitEventThresholdChanged)
    Q_PROPERTY(qreal maximumLinearSpeed READ maximumLinearSpeed WRITE setMaximumLinearSpeed NOTIFY maximumLinearSpeedChanged)
    Q_PROPERTY(MaterialMixing materialMixing READ materialMixing WRITE setMaterialMixing NOTIFY materialMixingChanged)
    Q_PROPERTY(bool realTime READ realTime WRITE setRealTime NOTIFY realTimeChanged)
    Q_PROPERTY(int maxStepsPerTick READ maxStepsPerTick WRITE setMaxStepsPerTick NOTIFY maxStepsPerTickChanged)

public:
    enum MaterialMixing
    {
        DefaultMixing,
        ProductMixing
    };
    Q_ENUM(MaterialMixing)

    explicit QB2World(QQuickItem *parent = nullptr);
    ~QB2World();

    QVector2D gravity() const;
    void setGravity(const QVector2D &gravity);

    bool running() const;
    void setRunning(bool running);

    qreal timeStep() const;
    void setTimeStep(qreal timeStep);

    int stepsPerTick() const;
    void setStepsPerTick(int steps);

    int velocityIterations() const;
    void setVelocityIterations(int iterations);

    int positionIterations() const;
    void setPositionIterations(int iterations);

    QQmlListProperty<QB2Body> bodies();

    qreal pixelsPerMeter() const { return m_pixelsPerMeter; }
    void setPixelsPerMeter(qreal ppm);

    qreal hitEventThreshold() const;
    void setHitEventThreshold(qreal threshold);

    qreal maximumLinearSpeed() const;
    void setMaximumLinearSpeed(qreal speed);

    MaterialMixing materialMixing() const { return m_materialMixing; }
    void setMaterialMixing(MaterialMixing mixing);

    bool realTime() const { return m_realTime; }
    void setRealTime(bool realTime);

    int maxStepsPerTick() const { return m_maxStepsPerTick; }
    void setMaxStepsPerTick(int steps);

    b2WorldId worldId() const { return m_worldId; }

    Q_INVOKABLE void step();
    Q_INVOKABLE void setSubtreeSimulated(QQuickItem *root, bool simulated);

signals:
    void gravityChanged();
    void runningChanged();
    void timeStepChanged();
    void stepsPerTickChanged();
    void velocityIterationsChanged();
    void positionIterationsChanged();
    void pixelsPerMeterChanged();
    void hitEventThresholdChanged();
    void maximumLinearSpeedChanged();
    void materialMixingChanged();
    void realTimeChanged();
    void maxStepsPerTickChanged();
    void stepped();
    void ticked(qreal milliseconds);
    void worldReady();

private slots:
    void onStepTimer();

private:
    void dispatchEvents();
    void restartClock();
    static QB2Fixture *fixtureFromShape(b2ShapeId shapeId);

    static void appendBody(QQmlListProperty<QB2Body> *list, QB2Body *body);
    static qsizetype bodyCount(QQmlListProperty<QB2Body> *list);
    static QB2Body *body(QQmlListProperty<QB2Body> *list, qsizetype index);
    static void clearBodies(QQmlListProperty<QB2Body> *list);

    b2WorldId m_worldId;
    qreal m_pixelsPerMeter = 100.0;
    QVector2D m_gravity{0.0f, 9.8f};
    bool m_running = false;
    qreal m_timeStep = 1.0 / 60.0;
    int m_stepsPerTick = 1;
    int m_subStepCount = 4;
    QTimer *m_stepTimer = nullptr;
    QElapsedTimer m_clock;
    qint64 m_debtNs = 0;
    MaterialMixing m_materialMixing = DefaultMixing;
    bool m_realTime = false;
    int m_maxStepsPerTick = 4;
    QList<QB2Body *> m_bodies;
};

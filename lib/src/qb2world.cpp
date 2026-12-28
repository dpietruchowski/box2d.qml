#include "qb2world.h"
#include "qb2body.h"
#include "qb2collider.h"
#include "qb2simclock.h"
#include <QtGlobal>
#include <utility>

namespace {

int logBox2DAssert(const char *condition, const char *fileName, int lineNumber)
{
    qCritical("BOX2D ASSERTION: %s, %s, line %d", condition, fileName, lineNumber);
    return 1;
}

float productFriction(float frictionA, uint64_t, float frictionB, uint64_t)
{
    return frictionA * frictionB;
}

float productRestitution(float restitutionA, uint64_t, float restitutionB, uint64_t)
{
    return restitutionA * restitutionB;
}

}

QB2World::QB2World(QQuickItem *parent)
    : QQuickItem(parent)
{
    b2SetAssertFcn(logBox2DAssert);
    b2WorldDef worldDef = b2DefaultWorldDef();
    worldDef.gravity = {m_gravity.x(), m_gravity.y()};
    m_worldId = b2CreateWorld(&worldDef);

    m_stepTimer = new QTimer(this);
    m_stepTimer->setTimerType(Qt::PreciseTimer);
    connect(m_stepTimer, &QTimer::timeout, this, &QB2World::onStepTimer);

    QTimer::singleShot(0, this, [this]()
                       { emit worldReady(); });
}

QB2World::~QB2World()
{
    if (m_running)
        QB2SimClock::instance()->detach();
    if (b2World_IsValid(m_worldId))
    {
        b2DestroyWorld(m_worldId);
    }
}

QVector2D QB2World::gravity() const
{
    return m_gravity;
}

void QB2World::setGravity(const QVector2D &gravity)
{
    if (m_gravity == gravity)
        return;
    m_gravity = gravity;
    if (b2World_IsValid(m_worldId))
        b2World_SetGravity(m_worldId, {gravity.x(), gravity.y()});
    emit gravityChanged();
}

void QB2World::setPixelsPerMeter(qreal ppm)
{
    if (qFuzzyCompare(m_pixelsPerMeter, ppm))
        return;
    m_pixelsPerMeter = ppm;
    if (b2World_IsValid(m_worldId))
    {
        if (m_hitEventThreshold)
            b2World_SetHitEventThreshold(m_worldId, static_cast<float>(*m_hitEventThreshold / ppm));
        if (m_maximumLinearSpeed)
            b2World_SetMaximumLinearSpeed(m_worldId, static_cast<float>(*m_maximumLinearSpeed / ppm));
    }
    emit pixelsPerMeterChanged();
    emit hitEventThresholdChanged();
    emit maximumLinearSpeedChanged();
}

qreal QB2World::hitEventThreshold() const
{
    if (b2World_IsValid(m_worldId))
        return b2World_GetHitEventThreshold(m_worldId) * m_pixelsPerMeter;
    return 0.0;
}

void QB2World::setHitEventThreshold(qreal threshold)
{
    if (!b2World_IsValid(m_worldId))
        return;
    m_hitEventThreshold = threshold;
    const float meters = static_cast<float>(threshold / m_pixelsPerMeter);
    if (qFuzzyCompare(b2World_GetHitEventThreshold(m_worldId), meters))
        return;
    b2World_SetHitEventThreshold(m_worldId, meters);
    emit hitEventThresholdChanged();
}

qreal QB2World::maximumLinearSpeed() const
{
    if (b2World_IsValid(m_worldId))
        return b2World_GetMaximumLinearSpeed(m_worldId) * m_pixelsPerMeter;
    return 0.0;
}

void QB2World::setMaximumLinearSpeed(qreal speed)
{
    if (!b2World_IsValid(m_worldId) || speed <= 0.0)
        return;
    m_maximumLinearSpeed = speed;
    const float meters = static_cast<float>(speed / m_pixelsPerMeter);
    if (qFuzzyCompare(b2World_GetMaximumLinearSpeed(m_worldId), meters))
        return;
    b2World_SetMaximumLinearSpeed(m_worldId, meters);
    emit maximumLinearSpeedChanged();
}

void QB2World::setMaterialMixing(MaterialMixing mixing)
{
    if (m_materialMixing == mixing)
        return;
    m_materialMixing = mixing;
    if (b2World_IsValid(m_worldId))
    {
        const bool product = mixing == ProductMixing;
        b2World_SetFrictionCallback(m_worldId, product ? productFriction : nullptr);
        b2World_SetRestitutionCallback(m_worldId, product ? productRestitution : nullptr);
    }
    emit materialMixingChanged();
}

void QB2World::setRealTime(bool realTime)
{
    if (m_realTime == realTime)
        return;
    m_realTime = realTime;
    restartClock();
    emit realTimeChanged();
}

void QB2World::setMaxStepsPerTick(int steps)
{
    steps = qMax(1, steps);
    if (m_maxStepsPerTick == steps)
        return;
    m_maxStepsPerTick = steps;
    emit maxStepsPerTickChanged();
}

void QB2World::restartClock()
{
    m_clock.start();
    m_debtNs = 0;
}

bool QB2World::running() const
{
    return m_running;
}

void QB2World::setRunning(bool running)
{
    if (m_running == running)
        return;
    m_running = running;
    restartClock();
    if (running)
    {
        m_stepTimer->start(qRound(m_timeStep * 1000));
        QB2SimClock::instance()->attach();
    }
    else
    {
        m_stepTimer->stop();
        QB2SimClock::instance()->detach();
    }
    emit runningChanged();
}

qreal QB2World::timeStep() const
{
    return m_timeStep;
}

void QB2World::setTimeStep(qreal timeStep)
{
    if (qFuzzyCompare(m_timeStep, timeStep))
        return;
    m_timeStep = timeStep;
    if (m_running)
        m_stepTimer->setInterval(qRound(timeStep * 1000));
    emit timeStepChanged();
}

int QB2World::stepsPerTick() const
{
    return m_stepsPerTick;
}

// Splits every timer tick into several Box2D steps. Contacts are only
// created once per step, so fast bodies (flippers) need shorter steps
// to avoid passing through other bodies.
void QB2World::setStepsPerTick(int steps)
{
    steps = qMax(1, steps);
    if (m_stepsPerTick == steps)
        return;
    m_stepsPerTick = steps;
    emit stepsPerTickChanged();
}

void QB2World::setSubStepCount(int count)
{
    count = qMax(1, count);
    if (m_subStepCount == count)
        return;
    m_subStepCount = count;
    emit subStepCountChanged();
}

QQmlListProperty<QB2Body> QB2World::bodies()
{
    return QQmlListProperty<QB2Body>(this, this,
                                     &QB2World::appendBody,
                                     &QB2World::bodyCount,
                                     &QB2World::body,
                                     &QB2World::clearBodies);
}

void QB2World::step()
{
    if (!b2World_IsValid(m_worldId))
        return;
    // Events are reset by every b2World_Step, so dispatch them after each one.
    const float dt = static_cast<float>(m_timeStep / m_stepsPerTick);
    for (int i = 0; i < m_stepsPerTick; ++i)
    {
        b2World_Step(m_worldId, dt, m_subStepCount);
        collectMoved(i == m_stepsPerTick - 1);
        dispatchEvents();
    }
    QB2SimClock::instance()->advance(m_timeStep * 1000.0);
    updateMoved();
    emit stepped();
}

void QB2World::collectMoved(bool lastStep)
{
    const b2BodyEvents events = b2World_GetBodyEvents(m_worldId);
    for (int i = 0; i < events.moveCount; ++i)
    {
        if (lastStep || events.moveEvents[i].fellAsleep)
            m_moved.append(events.moveEvents[i].bodyId);
    }
}

void QB2World::updateMoved()
{
    const QList<b2BodyId> moved = std::exchange(m_moved, {});
    QB2Body::ParentFrames frames;
    for (const b2BodyId &id : moved)
    {
        if (b2Body_IsValid(id))
            static_cast<QB2Body *>(b2Body_GetUserData(id))->onMoved(frames);
    }
}

void QB2World::setSubtreeSimulated(QQuickItem *root, bool simulated)
{
    if (!root)
        return;
    if (auto *body = qobject_cast<QB2Body *>(root))
        body->setSimulated(simulated);
    for (QQuickItem *child : root->childItems())
        setSubtreeSimulated(child, simulated);
}

template <typename Event>
static QList<Event> copyEvents(const Event *events, int count)
{
    return QList<Event>(events, events + count);
}

void QB2World::dispatchEvents()
{
    const qreal ppm = m_pixelsPerMeter;

    const b2ContactEvents contactEvents = b2World_GetContactEvents(m_worldId);
    const b2SensorEvents sensorEvents = b2World_GetSensorEvents(m_worldId);
    const auto contactBegins = copyEvents(contactEvents.beginEvents, contactEvents.beginCount);
    const auto contactEnds = copyEvents(contactEvents.endEvents, contactEvents.endCount);
    const auto contactHits = copyEvents(contactEvents.hitEvents, contactEvents.hitCount);
    const auto sensorBegins = copyEvents(sensorEvents.beginEvents, sensorEvents.beginCount);
    const auto sensorEnds = copyEvents(sensorEvents.endEvents, sensorEvents.endCount);

    for (const b2ContactBeginTouchEvent &e : contactBegins)
    {
        QB2Collider *a = QB2Collider::fromShape(e.shapeIdA);
        QB2Collider *b = QB2Collider::fromShape(e.shapeIdB);
        if (!a || !b)
            continue;
        a->notifyBeginContact(b);
        b->notifyBeginContact(a);
    }

    for (const b2ContactEndTouchEvent &e : contactEnds)
    {
        QB2Collider *a = QB2Collider::fromShape(e.shapeIdA);
        QB2Collider *b = QB2Collider::fromShape(e.shapeIdB);
        if (!a || !b)
            continue;
        a->notifyEndContact(b);
        b->notifyEndContact(a);
    }

    for (const b2ContactHitEvent &e : contactHits)
    {
        QB2Collider *a = QB2Collider::fromShape(e.shapeIdA);
        QB2Collider *b = QB2Collider::fromShape(e.shapeIdB);
        if (!a || !b)
            continue;
        const QVector2D point(e.point.x * ppm, e.point.y * ppm);
        const QVector2D normal(e.normal.x, e.normal.y);
        const qreal speed = e.approachSpeed * ppm;
        a->notifyHit(b, point, normal, speed);
        b->notifyHit(a, point, -normal, speed);
    }

    for (const b2SensorBeginTouchEvent &e : sensorBegins)
    {
        QB2Collider *sensor = QB2Collider::fromShape(e.sensorShapeId);
        QB2Collider *visitor = QB2Collider::fromShape(e.visitorShapeId);
        if (!sensor || !visitor)
            continue;
        sensor->notifyBeginContact(visitor);
        visitor->notifyBeginContact(sensor);
    }

    for (const b2SensorEndTouchEvent &e : sensorEnds)
    {
        QB2Collider *sensor = QB2Collider::fromShape(e.sensorShapeId);
        QB2Collider *visitor = QB2Collider::fromShape(e.visitorShapeId);
        if (!sensor || !visitor)
            continue;
        sensor->notifyEndContact(visitor);
        visitor->notifyEndContact(sensor);
    }
}

void QB2World::onStepTimer()
{
    if (!m_realTime)
    {
        step();
        return;
    }
    const qint64 stepNs = qMax<qint64>(1, qRound64(m_timeStep * 1e9));
    m_debtNs += m_clock.nsecsElapsed();
    m_clock.start();
    int steps = 0;
    QElapsedTimer tickClock;
    tickClock.start();
    while (m_debtNs >= stepNs && steps < m_maxStepsPerTick)
    {
        step();
        m_debtNs -= stepNs;
        ++steps;
    }
    if (m_debtNs >= stepNs)
        m_debtNs = 0;
    if (steps > 0)
        emit ticked(tickClock.nsecsElapsed() / 1e6);
}

void QB2World::appendBody(QQmlListProperty<QB2Body> *list, QB2Body *body)
{
    QB2World *world = qobject_cast<QB2World *>(list->object);
    if (world && body)
    {
        world->m_bodies.append(body);
        body->setParent(world);
    }
}

qsizetype QB2World::bodyCount(QQmlListProperty<QB2Body> *list)
{
    QB2World *world = qobject_cast<QB2World *>(list->object);
    return world ? world->m_bodies.count() : 0;
}

QB2Body *QB2World::body(QQmlListProperty<QB2Body> *list, qsizetype index)
{
    QB2World *world = qobject_cast<QB2World *>(list->object);
    return world ? world->m_bodies.at(index) : nullptr;
}

void QB2World::clearBodies(QQmlListProperty<QB2Body> *list)
{
    QB2World *world = qobject_cast<QB2World *>(list->object);
    if (world)
        world->m_bodies.clear();
}

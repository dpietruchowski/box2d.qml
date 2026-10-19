#include "qb2simclock.h"

#include <QtMath>

namespace
{
constexpr qint64 idleGapMs = 50;
constexpr int idlePollMs = 20;
}

QB2SimClock *QB2SimClock::instance()
{
    static QB2SimClock *clock = new QB2SimClock();
    return clock;
}

QB2SimClock::QB2SimClock()
{
    m_wall.start();
    m_idle.setInterval(idlePollMs);
    connect(&m_idle, &QTimer::timeout, this, &QB2SimClock::onIdle);
    m_idle.start();
}

double QB2SimClock::now() const
{
    return m_now;
}

void QB2SimClock::advance(double ms)
{
    m_now += ms;
    m_lastWall = m_wall.elapsed();
    if (m_tickPending)
        return;
    m_tickPending = true;
    QMetaObject::invokeMethod(this, [this]() { flush(); }, Qt::QueuedConnection);
}

void QB2SimClock::flush()
{
    if (!m_tickPending)
        return;
    m_tickPending = false;
    emit ticked();
}

void QB2SimClock::attach()
{
    ++m_drivers;
}

void QB2SimClock::detach()
{
    m_drivers = qMax(0, m_drivers - 1);
    m_lastWall = m_wall.elapsed();
}

void QB2SimClock::onIdle()
{
    if (m_drivers > 0)
        return;
    const qint64 wall = m_wall.elapsed();
    const qint64 gap = wall - m_lastWall;
    if (gap < idleGapMs)
        return;
    advance(static_cast<double>(gap));
}

QB2SimTimer::QB2SimTimer(QObject *parent)
    : QObject(parent)
{
}

void QB2SimTimer::setInterval(int interval)
{
    if (m_interval == interval)
        return;
    m_interval = interval;
    if (m_running)
        m_due = QB2SimClock::instance()->now() + m_interval;
    emit intervalChanged();
}

void QB2SimTimer::classBegin()
{
    m_complete = false;
}

void QB2SimTimer::componentComplete()
{
    m_complete = true;
    if (!m_running)
        return;
    arm();
    if (m_triggeredOnStart)
        emit triggered();
}

void QB2SimTimer::setRunning(bool running)
{
    if (m_running == running)
        return;
    m_running = running;
    if (!m_complete)
    {
        emit runningChanged();
        return;
    }
    if (m_running)
        arm();
    else
        unlink();
    emit runningChanged();
    if (m_running && m_triggeredOnStart)
        emit triggered();
}

void QB2SimTimer::setRepeat(bool repeat)
{
    if (m_repeat == repeat)
        return;
    m_repeat = repeat;
    emit repeatChanged();
}

void QB2SimTimer::setTriggeredOnStart(bool on)
{
    if (m_triggeredOnStart == on)
        return;
    m_triggeredOnStart = on;
    emit triggeredOnStartChanged();
}

void QB2SimTimer::start()
{
    setRunning(true);
}

void QB2SimTimer::stop()
{
    setRunning(false);
}

void QB2SimTimer::restart()
{
    if (!m_running)
    {
        setRunning(true);
        return;
    }
    arm();
    if (m_triggeredOnStart)
        emit triggered();
}

void QB2SimTimer::arm()
{
    QB2SimClock *clock = QB2SimClock::instance();
    m_due = clock->now() + qMax(0, m_interval);
    if (!m_link)
        m_link = connect(clock, &QB2SimClock::ticked, this, &QB2SimTimer::onTick);
}

void QB2SimTimer::unlink()
{
    disconnect(m_link);
    m_link = {};
}

void QB2SimTimer::onTick()
{
    if (!m_running)
        return;
    const double now = QB2SimClock::instance()->now();
    if (now < m_due)
        return;
    if (m_repeat)
    {
        m_due += qMax(1, m_interval);
        if (m_due <= now)
            m_due = now + qMax(1, m_interval);
    }
    else
    {
        m_running = false;
        unlink();
        emit runningChanged();
    }
    emit triggered();
}

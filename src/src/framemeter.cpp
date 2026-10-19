#include "framemeter.h"

#include <QMutexLocker>
#include <QQuickWindow>
#include <QStringList>
#include <QtMath>

FrameMeter::FrameMeter(QObject *parent)
    : QObject(parent)
{
    m_clock.start();
    m_publishClock.start();
    m_timer.setInterval(1000);
    connect(&m_timer, &QTimer::timeout, this, &FrameMeter::publish);
    m_timer.start();
}

void FrameMeter::attach(QQuickWindow *window)
{
    if (!window || m_window == window)
        return;
    m_window = window;
    connect(window, &QQuickWindow::frameSwapped, this, &FrameMeter::frameSwapped, Qt::DirectConnection);
}

void FrameMeter::mark(const QString &label)
{
    QMutexLocker locker(&m_mutex);
    m_marks[label] += 1;
}

void FrameMeter::frameSwapped()
{
    const qint64 now = m_clock.nsecsElapsed();
    QMutexLocker locker(&m_mutex);
    if (m_lastFrameNs >= 0)
    {
        const qint64 span = now - m_lastFrameNs;
        m_frames += 1;
        m_sumNs += span;
        m_worstNs = qMax(m_worstNs, span);
        if (span > qint64(SlowFrameMs * 1e6))
            m_slow += 1;
    }
    m_lastFrameNs = now;
}

void FrameMeter::publish()
{
    int frames = 0;
    qint64 sum = 0;
    qint64 worst = 0;
    int slow = 0;
    QHash<QString, int> marks;
    const qint64 elapsedMs = m_publishClock.restart();
    {
        QMutexLocker locker(&m_mutex);
        frames = m_frames;
        sum = m_sumNs;
        worst = m_worstNs;
        slow = m_slow;
        marks.swap(m_marks);
        m_frames = 0;
        m_sumNs = 0;
        m_worstNs = 0;
        m_slow = 0;
        if (m_lastFrameNs >= 0 && m_clock.nsecsElapsed() - m_lastFrameNs > 200000000)
            m_lastFrameNs = -1;
    }

    m_fps = elapsedMs > 0 ? qRound(frames * 1000.0 / elapsedMs) : 0;
    m_averageMs = frames > 0 ? sum / 1e6 / frames : 0;
    m_worstMs = worst / 1e6;
    m_slowFrames = slow;
    emit updated();

    if (frames == 0)
        return;
    QStringList labels;
    for (auto it = marks.cbegin(); it != marks.cend(); ++it)
        labels.append(QStringLiteral("%1x%2").arg(it.key()).arg(it.value()));
    labels.sort();
    qInfo().noquote() << QStringLiteral("PERF fps=%1 avg=%2ms worst=%3ms slow=%4 %5")
                             .arg(m_fps)
                             .arg(m_averageMs, 0, 'f', 1)
                             .arg(m_worstMs, 0, 'f', 1)
                             .arg(m_slowFrames)
                             .arg(labels.join(QLatin1Char(' ')));
}

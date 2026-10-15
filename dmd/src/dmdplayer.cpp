#include "dmdplayer.h"

#include <algorithm>

void DmdPlayer::measure(Active &active, const DmdRenderOptions &options)
{
    const Request &request = active.request;
    active.passMs = DmdRenderer::passLengthMs(*request.doc, options);
    const int loops = request.loops == DocumentLoops ? request.doc->loop : request.loops;
    const bool endless = active.background || loops <= 0 || active.passMs < 0;
    active.totalMs = endless ? -1 : active.passMs * loops;
}

void DmdPlayer::start(const Request &request, bool background, qint64 startMs, const DmdRenderOptions &options)
{
    Active active;
    active.request = request;
    active.startMs = startMs;
    active.background = background;
    measure(active, options);
    m_current = active;
    if (!background)
        m_events.append({ Event::Started, request.name });
}

void DmdPlayer::finishCurrent()
{
    if (m_current && !m_current->background)
        m_events.append({ Event::Finished, m_current->request.name });
    m_current.reset();
}

void DmdPlayer::startNext(qint64 startMs, const DmdRenderOptions &options)
{
    if (!m_queue.isEmpty())
        start(m_queue.takeFirst(), false, startMs, options);
    else if (m_background)
        start(*m_background, true, startMs, options);
}

void DmdPlayer::setBackground(const Request &request, qint64 now, const DmdRenderOptions &options)
{
    m_background = request;
    if (!m_current || m_current->background)
        start(request, true, now, options);
}

void DmdPlayer::clearBackground(qint64 now, const DmdRenderOptions &options)
{
    m_background.reset();
    if (m_current && m_current->background) {
        m_current.reset();
        startNext(now, options);
    }
}

void DmdPlayer::play(const Request &request, bool interrupt, qint64 now, const DmdRenderOptions &options)
{
    if (!request.doc)
        return;
    if (!m_current || m_current->background) {
        start(request, false, now, options);
    } else if ((interrupt && request.priority > m_current->request.priority)
               || (m_current->totalMs < 0 && request.priority >= m_current->request.priority)) {
        finishCurrent();
        start(request, false, now, options);
    } else {
        auto it = m_queue.begin();
        while (it != m_queue.end() && it->priority >= request.priority)
            ++it;
        m_queue.insert(it, request);
    }
}

void DmdPlayer::clear(qint64 now, const DmdRenderOptions &options)
{
    m_queue.clear();
    if (m_current && !m_current->background) {
        finishCurrent();
        startNext(now, options);
    }
}

void DmdPlayer::remeasure(const DmdRenderOptions &options)
{
    if (m_current)
        measure(*m_current, options);
}

void DmdPlayer::advance(qint64 now, const DmdRenderOptions &options)
{
    while (m_current && !m_current->background && m_current->totalMs >= 0) {
        const qint64 end = m_current->startMs + m_current->totalMs;
        if (now < end)
            break;
        finishCurrent();
        startNext(end, options);
    }
}

const DmdDocument *DmdPlayer::document() const
{
    return m_current ? m_current->request.doc.get() : nullptr;
}

bool DmdPlayer::isBackground() const
{
    return m_current && m_current->background;
}

QString DmdPlayer::sceneName() const
{
    return m_current ? m_current->request.name : QString();
}

qint64 DmdPlayer::sceneTime(qint64 now) const
{
    if (!m_current)
        return 0;
    const qint64 t = std::max<qint64>(0, now - m_current->startMs);
    return m_current->passMs > 0 ? t % m_current->passMs : t;
}

qint64 DmdPlayer::msUntilEnd(qint64 now) const
{
    if (!m_current || m_current->totalMs < 0)
        return -1;
    return std::max<qint64>(0, m_current->startMs + m_current->totalMs - now);
}

qint64 DmdPlayer::msUntilUpdate(qint64 now) const
{
    if (!m_current)
        return -1;
    qint64 next = -1;
    auto consider = [&next](qint64 delta) {
        if (delta >= 0 && (next < 0 || delta < next))
            next = delta;
    };
    const qint64 t = sceneTime(now);
    consider(DmdRenderer::msUntilChange(*m_current->request.doc, t));
    if (m_current->passMs > 0 && next >= 0)
        consider(m_current->passMs - t);
    consider(msUntilEnd(now));
    return next;
}

QVector<DmdPlayer::Event> DmdPlayer::takeEvents()
{
    QVector<Event> events;
    events.swap(m_events);
    return events;
}

#pragma once

#include "dmddocument.h"
#include "dmdrenderer.h"

#include <QList>
#include <QString>
#include <QVector>

#include <memory>
#include <optional>

class DmdPlayer
{
public:
    static constexpr int DocumentLoops = -2;

    struct Request
    {
        QString name;
        std::shared_ptr<const DmdDocument> doc;
        int priority = 0;
        int loops = DocumentLoops;
    };

    struct Event
    {
        enum Type { Started, Finished };
        Type type;
        QString name;
    };

    void setBackground(const Request &request, qint64 now, const DmdRenderOptions &options);
    void clearBackground(qint64 now, const DmdRenderOptions &options);
    void play(const Request &request, bool interrupt, qint64 now, const DmdRenderOptions &options);
    void clear(qint64 now, const DmdRenderOptions &options);
    void remeasure(const DmdRenderOptions &options);
    void advance(qint64 now, const DmdRenderOptions &options);

    const DmdDocument *document() const;
    bool isBackground() const;
    bool isIdle() const { return !m_current.has_value(); }
    QString sceneName() const;
    int queued() const { return int(m_queue.size()); }
    qint64 sceneTime(qint64 now) const;
    qint64 msUntilEnd(qint64 now) const;
    qint64 msUntilUpdate(qint64 now) const;
    QVector<Event> takeEvents();

private:
    struct Active
    {
        Request request;
        qint64 startMs = 0;
        qint64 passMs = -1;
        qint64 totalMs = -1;
        bool background = false;
    };

    static void measure(Active &active, const DmdRenderOptions &options);
    void start(const Request &request, bool background, qint64 startMs, const DmdRenderOptions &options);
    void finishCurrent();
    void startNext(qint64 startMs, const DmdRenderOptions &options);

    std::optional<Active> m_current;
    std::optional<Request> m_background;
    QList<Request> m_queue;
    QVector<Event> m_events;
};

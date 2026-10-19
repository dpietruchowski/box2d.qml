#pragma once

#include <QElapsedTimer>
#include <QHash>
#include <QMutex>
#include <QObject>
#include <QPointer>
#include <QTimer>

class QQuickWindow;

class FrameMeter : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int fps READ fps NOTIFY updated)
    Q_PROPERTY(qreal averageMs READ averageMs NOTIFY updated)
    Q_PROPERTY(qreal worstMs READ worstMs NOTIFY updated)
    Q_PROPERTY(int slowFrames READ slowFrames NOTIFY updated)
    Q_PROPERTY(qreal slowThresholdMs READ slowThresholdMs CONSTANT)

public:
    explicit FrameMeter(QObject *parent = nullptr);

    void attach(QQuickWindow *window);
    void watchStalls();

    int fps() const { return m_fps; }
    qreal averageMs() const { return m_averageMs; }
    qreal worstMs() const { return m_worstMs; }
    int slowFrames() const { return m_slowFrames; }
    qreal slowThresholdMs() const { return SlowFrameMs; }

    Q_INVOKABLE void mark(const QString &label);
    Q_INVOKABLE void begin(const QString &label);
    Q_INVOKABLE void end(const QString &label);
    Q_INVOKABLE void sample(const QString &label, qreal milliseconds);

signals:
    void updated();

private:
    static constexpr qreal SlowFrameMs = 20.0;
    static constexpr int StallProbeMs = 5;
    static constexpr qreal StallMs = 25.0;

    struct Section
    {
        int count = 0;
        qreal totalMs = 0;
        qreal worstMs = 0;
    };

    void frameSwapped();
    void probeStall();
    void publish();

    QPointer<QQuickWindow> m_window;
    QMutex m_mutex;
    QElapsedTimer m_clock;
    QElapsedTimer m_publishClock;
    qint64 m_lastFrameNs = -1;
    int m_frames = 0;
    qint64 m_sumNs = 0;
    qint64 m_worstNs = 0;
    int m_slow = 0;
    QHash<QString, int> m_marks;
    QHash<QString, qint64> m_openSections;
    QHash<QString, Section> m_sections;
    QTimer m_timer;
    QTimer m_stallProbe;
    QElapsedTimer m_stallClock;
    int m_stalls = 0;
    qreal m_worstStallMs = 0;

    int m_fps = 0;
    qreal m_averageMs = 0;
    qreal m_worstMs = 0;
    int m_slowFrames = 0;
};

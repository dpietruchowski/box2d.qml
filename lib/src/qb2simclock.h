#pragma once

#include <QObject>
#include <QTimer>
#include <QElapsedTimer>
#include <QQmlParserStatus>

class QB2SimClock : public QObject
{
    Q_OBJECT
    Q_PROPERTY(double now READ now NOTIFY ticked)

public:
    static QB2SimClock *instance();

    double now() const;
    void advance(double ms);
    Q_INVOKABLE void flush();
    void attach();
    void detach();

signals:
    void ticked();

private:
    QB2SimClock();
    void onIdle();

    double m_now = 0;
    qint64 m_lastWall = 0;
    bool m_tickPending = false;
    int m_drivers = 0;
    QElapsedTimer m_wall;
    QTimer m_idle;
};

class QB2SimTimer : public QObject, public QQmlParserStatus
{
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(int interval READ interval WRITE setInterval NOTIFY intervalChanged)
    Q_PROPERTY(bool running READ running WRITE setRunning NOTIFY runningChanged)
    Q_PROPERTY(bool repeat READ repeat WRITE setRepeat NOTIFY repeatChanged)
    Q_PROPERTY(bool triggeredOnStart READ triggeredOnStart WRITE setTriggeredOnStart NOTIFY triggeredOnStartChanged)

public:
    explicit QB2SimTimer(QObject *parent = nullptr);

    int interval() const { return m_interval; }
    void setInterval(int interval);
    bool running() const { return m_running; }
    void setRunning(bool running);
    bool repeat() const { return m_repeat; }
    void setRepeat(bool repeat);
    bool triggeredOnStart() const { return m_triggeredOnStart; }
    void setTriggeredOnStart(bool on);

    void classBegin() override;
    void componentComplete() override;

    Q_INVOKABLE void start();
    Q_INVOKABLE void stop();
    Q_INVOKABLE void restart();

signals:
    void triggered();
    void intervalChanged();
    void runningChanged();
    void repeatChanged();
    void triggeredOnStartChanged();

private:
    void arm();
    void unlink();
    void onTick();

    int m_interval = 1000;
    bool m_running = false;
    bool m_repeat = false;
    bool m_triggeredOnStart = false;
    bool m_complete = true;
    double m_due = 0;
    QMetaObject::Connection m_link;
};

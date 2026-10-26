#pragma once

#include <QElapsedTimer>
#include <QObject>
#include <QString>

#include <memory>
#include <vector>

#ifdef Q_OS_ANDROID
#include <QThread>

#include <atomic>

#include "platform/soundpool.h"
#elif defined(HAVE_QT_MULTIMEDIA)
#include <QThread>

class QAudioSink;
class SoundMixer;
#endif

class GameSound : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)

public:
    explicit GameSound(QObject *parent = nullptr);
    ~GameSound() override;

    Q_INVOKABLE void play(const QString &name, qreal volume = 1.0);
    Q_INVOKABLE bool has(const QString &name) const;
    Q_INVOKABLE QStringList names() const;

    bool enabled() const { return m_enabled; }
    void setEnabled(bool enabled);

signals:
    void enabledChanged();

private:
    struct Voice;

    void load(const QString &name, int copies, qint64 minIntervalMs);
    void start(Voice &voice, qreal volume);
    Voice *find(const QString &name) const;
    bool throttled(Voice &voice) const;

    std::vector<std::unique_ptr<Voice>> m_voices;
    bool m_enabled = true;
#ifdef Q_OS_ANDROID
    SoundPool m_pool;
    QThread m_thread;
    QObject m_worker;
    std::atomic<int> m_pending { 0 };
#elif defined(HAVE_QT_MULTIMEDIA)
    QThread m_thread;
    SoundMixer *m_mixer = nullptr;
    QAudioSink *m_sink = nullptr;
#endif
};

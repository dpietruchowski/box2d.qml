#include "gamesound.h"

#include <QStringList>

#if !defined(Q_OS_ANDROID) && defined(HAVE_QT_MULTIMEDIA)
#include <QAudioFormat>
#include <QAudioSink>
#include <QDebug>
#include <QFile>
#include <QIODevice>
#include <QMediaDevices>
#include <QMutex>
#include <QtEndian>

#include <algorithm>
#include <cmath>
#endif

namespace
{

constexpr qint64 DefaultIntervalMs = 40;
constexpr int DefaultCopies = 2;
[[maybe_unused]] constexpr int MaxPendingPlays = 6;

struct Entry
{
    const char *name;
    int copies;
    qint64 intervalMs;
};

constexpr Entry registry[] = {
    { "flipper_up", 3, 30 },
    { "flipper_down", 3, 30 },
    { "ding", 3, 40 },
    { "bump", 3, 40 },
    { "thud", 2, 80 },
    { "reward", 1, 0 },
    { "launch", 1, 0 },
    { "level_up", 1, 0 },
    { "ball_lost", 1, 0 },
    { "game_over", 1, 0 },
    { "new_record", 1, 0 },
    { "wood_knock", DefaultCopies, DefaultIntervalMs },
    { "wood_creak", DefaultCopies, 120 },
    { "wood_break", 1, 200 },
    { "bell_small", DefaultCopies, DefaultIntervalMs },
    { "bell_ding", DefaultCopies, DefaultIntervalMs },
    { "bong", 1, 200 },
    { "chime_up", 1, 200 },
    { "match_strike", 1, 200 },
    { "flame_whoosh", 1, 200 },
    { "kettle_whistle", 1, 400 },
    { "purr", 1, 400 },
    { "squeak", DefaultCopies, 80 },
    { "metal_ding", DefaultCopies, DefaultIntervalMs },
    { "spark", DefaultCopies, DefaultIntervalMs },
    { "tick", 3, 30 },
    { "clock_ring", 1, 400 },
    { "radio_static", 1, 400 },
    { "radio_beep", DefaultCopies, 80 },
    { "page_turn", DefaultCopies, 120 },
    { "lock_rattle", 1, 200 },
    { "flour_puff", DefaultCopies, 120 },
    { "rope_creak", 1, 200 },
    { "wind_gust", 1, 400 },
    { "thunder", 1, 400 },
    { "rain_iron", 1, 400 },
    { "ship_horn", 1, 800 },
    { "glass_wipe", 1, 200 },
    { "gear_clank", DefaultCopies, 80 },
    { "splash", 1, 200 },
    { "item_get", 1, 0 },
    { "light_on", 1, 0 },
    { "stairs_open", 1, 0 },
    { "ball_save", 1, 0 },
    { "chime_1", 1, 0 },
    { "chime_2", 1, 0 },
    { "chime_3", 1, 0 },
    { "chime_4", 1, 0 },
    { "chime_5", 1, 0 },
    { "chime_6", 1, 0 },
    { "chime_7", 1, 0 },
    { "chime_8", 1, 0 },
    { "chime_chord", 1, 0 },
};

struct Alias
{
    const char *name;
    const char *target;
};

constexpr Alias aliases[] = {
    { "hit", "bump" },
    { "chime", "chime_up" },
    { "planks_fall", "thud" },
    { "radio_hiss", "radio_static" },
    { "siren", "ship_horn" },
    { "pane_wipe", "glass_wipe" },
    { "wind", "wind_gust" },
    { "gear_tick", "tick" },
    { "gear_grind", "gear_clank" },
    { "bell_bong", "bong" },
};

QString resolveAlias(const QString &name)
{
    for (const Alias &alias : aliases)
    {
        if (name == QLatin1String(alias.name))
            return QLatin1String(alias.target);
    }
    return name;
}

#if !defined(Q_OS_ANDROID) && defined(HAVE_QT_MULTIMEDIA)

constexpr int SampleRate = 44100;
constexpr qsizetype SinkBufferBytes = SampleRate * 2 * 40 / 1000;
constexpr size_t MaxClips = 24;
constexpr float LimiterCeiling = 29000.0f;
constexpr float LimiterRelease = 1.0f / (SampleRate * 0.2f);

std::vector<qint16> readWav(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        return {};
    const QByteArray bytes = file.readAll();
    if (bytes.size() < 12 || !bytes.startsWith("RIFF") || bytes.mid(8, 4) != "WAVE")
        return {};
    qsizetype offset = 12;
    bool pcm16Mono = false;
    while (offset + 8 <= bytes.size())
    {
        const char *chunk = bytes.constData() + offset;
        const qsizetype size = qFromLittleEndian<quint32>(chunk + 4);
        const char *body = chunk + 8;
        const qsizetype available = std::min(size, bytes.size() - offset - 8);
        if (bytes.mid(offset, 4) == "fmt " && available >= 16)
        {
            pcm16Mono = qFromLittleEndian<quint16>(body) == 1
                && qFromLittleEndian<quint16>(body + 2) == 1
                && qFromLittleEndian<quint32>(body + 4) == quint32(SampleRate)
                && qFromLittleEndian<quint16>(body + 14) == 16;
        }
        else if (bytes.mid(offset, 4) == "data" && pcm16Mono)
        {
            std::vector<qint16> samples(size_t(available / 2));
            for (size_t i = 0; i < samples.size(); ++i)
                samples[i] = qFromLittleEndian<qint16>(body + 2 * i);
            return samples;
        }
        offset += 8 + size + (size & 1);
    }
    return {};
}

#endif

}  // namespace

#if !defined(Q_OS_ANDROID) && defined(HAVE_QT_MULTIMEDIA)

class SoundMixer : public QIODevice
{
public:
    void trigger(const std::vector<qint16> *samples, int limit, float gain)
    {
        QMutexLocker lock(&m_lock);
        Clip *oldest = nullptr;
        int playing = 0;
        for (Clip &clip : m_clips)
        {
            if (clip.samples != samples)
                continue;
            ++playing;
            if (!oldest || clip.position > oldest->position)
                oldest = &clip;
        }
        if (oldest && playing >= limit)
        {
            oldest->position = 0;
            oldest->gain = gain;
            return;
        }
        if (m_clips.size() < MaxClips)
            m_clips.push_back({ samples, 0, gain });
    }

    bool isSequential() const override { return true; }
    qint64 bytesAvailable() const override { return SinkBufferBytes + QIODevice::bytesAvailable(); }

protected:
    qint64 readData(char *data, qint64 maxSize) override
    {
        const size_t frames = size_t(maxSize / qint64(sizeof(qint16)));
        m_mix.assign(frames, 0.0f);
        {
            QMutexLocker lock(&m_lock);
            for (Clip &clip : m_clips)
            {
                const std::vector<qint16> &samples = *clip.samples;
                const size_t count = std::min(frames, samples.size() - clip.position);
                for (size_t i = 0; i < count; ++i)
                    m_mix[i] += float(samples[clip.position + i]) * clip.gain;
                clip.position += count;
            }
            m_clips.erase(std::remove_if(m_clips.begin(), m_clips.end(),
                                         [](const Clip &clip) { return clip.position >= clip.samples->size(); }),
                          m_clips.end());
        }
        float peak = 0.0f;
        for (float value : m_mix)
            peak = std::max(peak, std::abs(value));
        const float target = peak > LimiterCeiling ? LimiterCeiling / peak : 1.0f;
        if (target < m_gain)
            m_gain = target;
        auto *out = reinterpret_cast<qint16 *>(data);
        for (size_t i = 0; i < frames; ++i)
        {
            m_gain += (target - m_gain) * LimiterRelease;
            out[i] = qint16(std::clamp(m_mix[i] * m_gain, -32768.0f, 32767.0f));
        }
        return qint64(frames * sizeof(qint16));
    }

    qint64 writeData(const char *, qint64) override { return -1; }

private:
    struct Clip
    {
        const std::vector<qint16> *samples = nullptr;
        size_t position = 0;
        float gain = 1.0f;
    };

    QMutex m_lock;
    std::vector<Clip> m_clips;
    std::vector<float> m_mix;
    float m_gain = 1.0f;
};

#endif

struct GameSound::Voice
{
    QString name;
    qint64 minIntervalMs = 0;
    QElapsedTimer lastPlayed;
#if defined(Q_OS_ANDROID)
    int soundId = 0;
#elif defined(HAVE_QT_MULTIMEDIA)
    std::vector<qint16> samples;
    int copies = 1;
#endif
};

GameSound::GameSound(QObject *parent)
    : QObject(parent)
{
    for (const Entry &entry : registry)
        load(QString::fromLatin1(entry.name), entry.copies, entry.intervalMs);
#if defined(Q_OS_ANDROID)
    m_worker.moveToThread(&m_thread);
    m_thread.start();
#elif defined(HAVE_QT_MULTIMEDIA)
    if (qEnvironmentVariable("QT_QPA_PLATFORM") == QLatin1String("offscreen"))
        return;
    m_mixer = new SoundMixer;
    m_mixer->moveToThread(&m_thread);
    m_thread.start();
    QMetaObject::invokeMethod(m_mixer, [this] {
        QAudioFormat format;
        format.setSampleRate(SampleRate);
        format.setChannelCount(1);
        format.setSampleFormat(QAudioFormat::Int16);
        m_sink = new QAudioSink(QMediaDevices::defaultAudioOutput(), format);
        m_sink->setBufferSize(SinkBufferBytes);
        m_mixer->open(QIODevice::ReadOnly);
        m_sink->start(m_mixer);
    }, Qt::BlockingQueuedConnection);
#endif
}

GameSound::~GameSound()
{
#if defined(Q_OS_ANDROID)
    m_thread.quit();
    m_thread.wait();
#elif defined(HAVE_QT_MULTIMEDIA)
    if (!m_mixer)
        return;
    QMetaObject::invokeMethod(m_mixer, [this] {
        m_sink->stop();
        delete m_sink;
        m_sink = nullptr;
    }, Qt::BlockingQueuedConnection);
    m_thread.quit();
    m_thread.wait();
    delete m_mixer;
#endif
}

bool GameSound::has(const QString &name) const
{
    return find(name) != nullptr;
}

QStringList GameSound::names() const
{
    QStringList list;
    for (const Entry &entry : registry)
        list.append(QString::fromLatin1(entry.name));
    return list;
}

void GameSound::setEnabled(bool enabled)
{
    if (m_enabled == enabled)
        return;
    m_enabled = enabled;
    emit enabledChanged();
}

void GameSound::play(const QString &name, qreal volume)
{
    static const bool silent = qEnvironmentVariable("QT_QPA_PLATFORM") == QLatin1String("offscreen");
    if (silent || !m_enabled)
        return;
    Voice *voice = find(name);
    if (!voice || throttled(*voice))
        return;
    start(*voice, qBound<qreal>(0.0, volume, 1.0));
}

GameSound::Voice *GameSound::find(const QString &name) const
{
    const QString target = resolveAlias(name);
    for (const auto &voice : m_voices)
    {
        if (voice->name == target)
            return voice.get();
    }
    return nullptr;
}

bool GameSound::throttled(Voice &voice) const
{
    if (voice.lastPlayed.isValid() && voice.lastPlayed.elapsed() < voice.minIntervalMs)
        return true;
    voice.lastPlayed.start();
    return false;
}

#if defined(Q_OS_ANDROID)

void GameSound::load(const QString &name, int, qint64 minIntervalMs)
{
    auto voice = std::make_unique<Voice>();
    voice->name = name;
    voice->minIntervalMs = minIntervalMs;
    voice->soundId = m_pool.load(QStringLiteral(":/sounds/%1.wav").arg(name));
    m_voices.push_back(std::move(voice));
}

void GameSound::start(Voice &voice, qreal volume)
{
    if (voice.soundId <= 0 || m_pending.load() >= MaxPendingPlays)
        return;
    m_pending.fetch_add(1);
    const int soundId = voice.soundId;
    QMetaObject::invokeMethod(&m_worker, [this, soundId, volume] {
        m_pool.play(soundId, float(volume));
        m_pending.fetch_sub(1);
    }, Qt::QueuedConnection);
}

#elif defined(HAVE_QT_MULTIMEDIA)

void GameSound::load(const QString &name, int copies, qint64 minIntervalMs)
{
    auto voice = std::make_unique<Voice>();
    voice->name = name;
    voice->minIntervalMs = minIntervalMs;
    voice->copies = std::max(1, copies);
    voice->samples = readWav(QStringLiteral(":/sounds/%1.wav").arg(name));
    if (voice->samples.empty())
        qWarning() << "GameSound: cannot read" << name;
    m_voices.push_back(std::move(voice));
}

void GameSound::start(Voice &voice, qreal volume)
{
    if (!m_mixer || voice.samples.empty())
        return;
    m_mixer->trigger(&voice.samples, voice.copies, float(volume));
}

#else

void GameSound::load(const QString &name, int, qint64 minIntervalMs)
{
    auto voice = std::make_unique<Voice>();
    voice->name = name;
    voice->minIntervalMs = minIntervalMs;
    m_voices.push_back(std::move(voice));
}

void GameSound::start(Voice &, qreal) {}

#endif

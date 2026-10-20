#include "gamesound.h"

#include <QStringList>

#if !defined(Q_OS_ANDROID) && defined(HAVE_QT_MULTIMEDIA)
#include <QSoundEffect>
#include <QUrl>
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

}  // namespace

struct GameSound::Voice
{
    QString name;
    qint64 minIntervalMs = 0;
    QElapsedTimer lastPlayed;
#if defined(Q_OS_ANDROID)
    int soundId = 0;
#elif defined(HAVE_QT_MULTIMEDIA)
    std::vector<std::unique_ptr<QSoundEffect>> copies;
    size_t next = 0;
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
#endif
}

GameSound::~GameSound()
{
#if defined(Q_OS_ANDROID)
    m_thread.quit();
    m_thread.wait();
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

void GameSound::play(const QString &name, qreal volume)
{
    static const bool silent = qEnvironmentVariable("QT_QPA_PLATFORM") == QLatin1String("offscreen");
    if (silent)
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
    for (int i = 0; i < copies; ++i)
    {
        auto effect = std::make_unique<QSoundEffect>();
        effect->setSource(QUrl(QStringLiteral("qrc:/sounds/%1.wav").arg(name)));
        voice->copies.push_back(std::move(effect));
    }
    m_voices.push_back(std::move(voice));
}

void GameSound::start(Voice &voice, qreal volume)
{
    QSoundEffect *effect = voice.copies[voice.next].get();
    voice.next = (voice.next + 1) % voice.copies.size();
    effect->setVolume(volume);
    effect->play();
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

#include "gamesound.h"

#if !defined(Q_OS_ANDROID) && defined(HAVE_QT_MULTIMEDIA)
#include <QSoundEffect>
#include <QUrl>
#endif

namespace
{

constexpr int TickMaxPoints = 50;
constexpr int BumpMaxPoints = 300;
constexpr int ThudMaxPoints = 1000;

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
    load(QStringLiteral("flipper_up"), 3, 30);
    load(QStringLiteral("flipper_down"), 3, 30);
    load(QStringLiteral("ding"), 3, 40);
    load(QStringLiteral("bump"), 3, 40);
    load(QStringLiteral("thud"), 2, 80);
    load(QStringLiteral("reward"), 1, 0);
    load(QStringLiteral("launch"), 1, 0);
    load(QStringLiteral("level_up"), 1, 0);
    load(QStringLiteral("ball_lost"), 1, 0);
    load(QStringLiteral("game_over"), 1, 0);
    load(QStringLiteral("new_record"), 1, 0);
}

GameSound::~GameSound() = default;

void GameSound::flipperUp() { play(QStringLiteral("flipper_up")); }

void GameSound::flipperDown() { play(QStringLiteral("flipper_down")); }

void GameSound::scored(int points)
{
    if (points <= TickMaxPoints)
        play(QStringLiteral("ding"));
    else if (points <= BumpMaxPoints)
        play(QStringLiteral("bump"));
    else if (points <= ThudMaxPoints)
        play(QStringLiteral("thud"));
    else
        play(QStringLiteral("reward"));
}

void GameSound::launched() { play(QStringLiteral("launch")); }

void GameSound::levelUp() { play(QStringLiteral("level_up")); }

void GameSound::multiplierRaised() { play(QStringLiteral("reward")); }

void GameSound::ballLost() { play(QStringLiteral("ball_lost")); }

void GameSound::gameOver(bool newRecord)
{
    play(newRecord ? QStringLiteral("new_record") : QStringLiteral("game_over"));
}

GameSound::Voice *GameSound::find(const QString &name) const
{
    for (const auto &voice : m_voices)
    {
        if (voice->name == name)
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

void GameSound::play(const QString &name)
{
    Voice *voice = find(name);
    if (!voice || voice->soundId <= 0 || throttled(*voice))
        return;

    m_pool.play(voice->soundId);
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

void GameSound::play(const QString &name)
{
    Voice *voice = find(name);
    if (!voice || throttled(*voice))
        return;

    QSoundEffect *effect = voice->copies[voice->next].get();
    voice->next = (voice->next + 1) % voice->copies.size();
    effect->play();
}

#else

void GameSound::load(const QString &, int, qint64) {}

void GameSound::play(const QString &) {}

#endif

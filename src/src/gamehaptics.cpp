#include "gamehaptics.h"

namespace
{

constexpr int TickMaxPoints = 50;
constexpr int ClickMaxPoints = 300;
constexpr int HeavyClickMaxPoints = 1000;

// Light pulses closer together than this blur into one buzz.
constexpr qint64 MinLightIntervalMs = 40;

bool isLight(Haptics::Effect effect)
{
    return effect == Haptics::Effect::Tick || effect == Haptics::Effect::Click;
}

}  // namespace

GameHaptics::GameHaptics(QObject *parent)
    : QObject(parent)
    , m_available(Haptics::isAvailable())
{
}

void GameHaptics::flipper() { play(Haptics::Effect::Tick); }

void GameHaptics::scored(int points)
{
    if (points <= TickMaxPoints)
        play(Haptics::Effect::Tick);
    else if (points <= ClickMaxPoints)
        play(Haptics::Effect::Click);
    else if (points <= HeavyClickMaxPoints)
        play(Haptics::Effect::HeavyClick);
    else
        play(Haptics::Effect::Reward);
}

void GameHaptics::launched() { play(Haptics::Effect::HeavyClick); }

void GameHaptics::levelUp() { play(Haptics::Effect::LevelUp); }

void GameHaptics::multiplierRaised() { play(Haptics::Effect::Reward); }

void GameHaptics::ballLost() { play(Haptics::Effect::DoubleClick); }

void GameHaptics::gameOver(bool newRecord)
{
    play(newRecord ? Haptics::Effect::Mastery : Haptics::Effect::HeavyClick);
}

void GameHaptics::play(Haptics::Effect effect)
{
    if (!m_available)
        return;

    if (isLight(effect))
    {
        if (m_lastLight.isValid() && m_lastLight.elapsed() < MinLightIntervalMs)
            return;
        m_lastLight.start();
    }
    Haptics::play(effect);
}

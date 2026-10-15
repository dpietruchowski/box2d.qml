#include "gamesettings.h"

namespace
{

constexpr double DefaultTapSensitivity = 3.0;

}

GameSettings::GameSettings(QObject *parent)
    : QObject(parent)
{
}

int GameSettings::highScore() const
{
    return m_settings.value("highScore", 0).toInt();
}

void GameSettings::setHighScore(int score)
{
    if (score == highScore())
        return;
    m_settings.setValue("highScore", score);
    emit highScoreChanged();
}

double GameSettings::tapSensitivity() const
{
    return m_settings.value("tapSensitivity", DefaultTapSensitivity).toDouble();
}

void GameSettings::setTapSensitivity(double sensitivity)
{
    if (sensitivity == tapSensitivity())
        return;
    m_settings.setValue("tapSensitivity", sensitivity);
    emit tapSensitivityChanged();
}

bool GameSettings::tapEnabled() const
{
    return m_settings.value("tapEnabled", true).toBool();
}

void GameSettings::setTapEnabled(bool enabled)
{
    if (enabled == tapEnabled())
        return;
    m_settings.setValue("tapEnabled", enabled);
    emit tapEnabledChanged();
}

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

bool GameSettings::flag(const char *key, bool fallback) const
{
    return m_settings.value(key, fallback).toBool();
}

bool GameSettings::storeFlag(const char *key, bool value, bool fallback)
{
    if (value == flag(key, fallback))
        return false;
    m_settings.setValue(key, value);
    return true;
}

bool GameSettings::tapEnabled() const
{
    return flag("tapEnabled");
}

void GameSettings::setTapEnabled(bool enabled)
{
    if (storeFlag("tapEnabled", enabled))
        emit tapEnabledChanged();
}

QString GameSettings::language() const
{
    return m_settings.value("language").toString();
}

void GameSettings::setLanguage(const QString &language)
{
    if (language == this->language())
        return;
    m_settings.setValue("language", language);
    emit languageChanged();
}

bool GameSettings::musicEnabled() const
{
    return flag("musicEnabled");
}

void GameSettings::setMusicEnabled(bool enabled)
{
    if (storeFlag("musicEnabled", enabled))
        emit musicEnabledChanged();
}

bool GameSettings::soundEnabled() const
{
    return flag("soundEnabled");
}

void GameSettings::setSoundEnabled(bool enabled)
{
    if (storeFlag("soundEnabled", enabled))
        emit soundEnabledChanged();
}

bool GameSettings::vibrationEnabled() const
{
    return flag("vibrationEnabled");
}

void GameSettings::setVibrationEnabled(bool enabled)
{
    if (storeFlag("vibrationEnabled", enabled))
        emit vibrationEnabledChanged();
}

bool GameSettings::oneHandEnabled() const
{
    return flag("oneHandEnabled", false);
}

void GameSettings::setOneHandEnabled(bool enabled)
{
    if (storeFlag("oneHandEnabled", enabled, false))
        emit oneHandEnabledChanged();
}

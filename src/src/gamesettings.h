#pragma once

#include <QObject>
#include <QSettings>

class GameSettings : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int highScore READ highScore WRITE setHighScore NOTIFY highScoreChanged)
    Q_PROPERTY(double tapSensitivity READ tapSensitivity WRITE setTapSensitivity NOTIFY tapSensitivityChanged)
    Q_PROPERTY(bool tapEnabled READ tapEnabled WRITE setTapEnabled NOTIFY tapEnabledChanged)
    Q_PROPERTY(QString language READ language WRITE setLanguage NOTIFY languageChanged)
    Q_PROPERTY(bool musicEnabled READ musicEnabled WRITE setMusicEnabled NOTIFY musicEnabledChanged)
    Q_PROPERTY(bool soundEnabled READ soundEnabled WRITE setSoundEnabled NOTIFY soundEnabledChanged)
    Q_PROPERTY(bool vibrationEnabled READ vibrationEnabled WRITE setVibrationEnabled NOTIFY vibrationEnabledChanged)
    Q_PROPERTY(bool oneHandEnabled READ oneHandEnabled WRITE setOneHandEnabled NOTIFY oneHandEnabledChanged)

public:
    explicit GameSettings(QObject *parent = nullptr);

    int highScore() const;
    void setHighScore(int score);
    double tapSensitivity() const;
    void setTapSensitivity(double sensitivity);
    bool tapEnabled() const;
    void setTapEnabled(bool enabled);
    QString language() const;
    void setLanguage(const QString &language);
    bool musicEnabled() const;
    void setMusicEnabled(bool enabled);
    bool soundEnabled() const;
    void setSoundEnabled(bool enabled);
    bool vibrationEnabled() const;
    void setVibrationEnabled(bool enabled);
    bool oneHandEnabled() const;
    void setOneHandEnabled(bool enabled);

signals:
    void highScoreChanged();
    void tapSensitivityChanged();
    void tapEnabledChanged();
    void languageChanged();
    void musicEnabledChanged();
    void soundEnabledChanged();
    void vibrationEnabledChanged();
    void oneHandEnabledChanged();

private:
    bool flag(const char *key, bool fallback = true) const;
    bool storeFlag(const char *key, bool value, bool fallback = true);

    QSettings m_settings;
};

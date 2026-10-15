#pragma once

#include <QObject>
#include <QSettings>

class GameSettings : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int highScore READ highScore WRITE setHighScore NOTIFY highScoreChanged)
    Q_PROPERTY(double tapSensitivity READ tapSensitivity WRITE setTapSensitivity NOTIFY tapSensitivityChanged)
    Q_PROPERTY(bool tapEnabled READ tapEnabled WRITE setTapEnabled NOTIFY tapEnabledChanged)

public:
    explicit GameSettings(QObject *parent = nullptr);

    int highScore() const;
    void setHighScore(int score);
    double tapSensitivity() const;
    void setTapSensitivity(double sensitivity);
    bool tapEnabled() const;
    void setTapEnabled(bool enabled);

signals:
    void highScoreChanged();
    void tapSensitivityChanged();
    void tapEnabledChanged();

private:
    QSettings m_settings;
};

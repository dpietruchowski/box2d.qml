#pragma once

#include <QElapsedTimer>
#include <QObject>
#include <QStringList>
#include <QTimer>

#include "platform/haptics.h"

class TapSensor;

class GameHaptics : public QObject
{
    Q_OBJECT

public:
    explicit GameHaptics(TapSensor *tapSensor = nullptr, QObject *parent = nullptr);

    Q_INVOKABLE void play(const QString &name);
    Q_INVOKABLE void pattern(const QStringList &names, int intervalMs);
    Q_INVOKABLE QStringList names() const;

private:
    void emitEffect(Haptics::Effect effect);
    void nextInPattern();

    TapSensor *m_tapSensor;
    bool m_available;
    QElapsedTimer m_lastLight;
    QTimer m_patternTimer;
    QStringList m_pattern;
};

#pragma once

#include <QElapsedTimer>
#include <QObject>

#include "platform/haptics.h"

// Game events mapped to device haptics through the shared Haptics backend,
// registered for QML as the Pinball.GameHaptics singleton.
class GameHaptics : public QObject
{
    Q_OBJECT

public:
    explicit GameHaptics(QObject *parent = nullptr);

    Q_INVOKABLE void flipper();
    Q_INVOKABLE void scored(int points);
    Q_INVOKABLE void launched();
    Q_INVOKABLE void levelUp();
    Q_INVOKABLE void multiplierRaised();
    Q_INVOKABLE void ballLost();
    Q_INVOKABLE void gameOver(bool newRecord);

private:
    void play(Haptics::Effect effect);

    bool m_available;
    QElapsedTimer m_lastLight;
};

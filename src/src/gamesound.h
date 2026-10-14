#pragma once

#include <QElapsedTimer>
#include <QObject>
#include <QString>

#include <memory>
#include <vector>

#ifdef Q_OS_ANDROID
#include "platform/soundpool.h"
#endif

// Game events played as sound effects, registered for QML as the
// Pinball.GameSound singleton. Android uses the system SoundPool, other
// platforms Qt Multimedia when it is available and stay silent otherwise.
class GameSound : public QObject
{
    Q_OBJECT

public:
    explicit GameSound(QObject *parent = nullptr);
    ~GameSound() override;

    Q_INVOKABLE void flipperUp();
    Q_INVOKABLE void flipperDown();
    Q_INVOKABLE void scored(int points);
    Q_INVOKABLE void launched();
    Q_INVOKABLE void levelUp();
    Q_INVOKABLE void multiplierRaised();
    Q_INVOKABLE void ballLost();
    Q_INVOKABLE void gameOver(bool newRecord);

private:
    struct Voice;

    void load(const QString &name, int copies, qint64 minIntervalMs);
    void play(const QString &name);
    Voice *find(const QString &name) const;
    bool throttled(Voice &voice) const;

    std::vector<std::unique_ptr<Voice>> m_voices;
#ifdef Q_OS_ANDROID
    SoundPool m_pool;
#endif
};

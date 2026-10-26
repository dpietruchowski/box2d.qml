#include "gamehaptics.h"

#include <QHash>

#include "tapsensor.h"

namespace
{

constexpr qint64 MinLightIntervalMs = 40;
constexpr int PurrPulses = 6;
constexpr int PurrIntervalMs = 120;
constexpr int SuppressMarginMs = 100;
constexpr int MaxPendingLight = 3;

int effectDurationMs(Haptics::Effect effect)
{
    switch (effect)
    {
    case Haptics::Effect::Tick:
        return 20;
    case Haptics::Effect::Click:
    case Haptics::Effect::KeyPress:
        return 30;
    case Haptics::Effect::HeavyClick:
        return 60;
    case Haptics::Effect::DoubleClick:
        return 120;
    case Haptics::Effect::Reward:
        return 200;
    case Haptics::Effect::LevelUp:
        return 300;
    case Haptics::Effect::Mastery:
    case Haptics::Effect::LongPress:
        return 500;
    }
    return 100;
}

bool isLight(Haptics::Effect effect)
{
    return effect == Haptics::Effect::Tick || effect == Haptics::Effect::Click;
}

const QHash<QString, Haptics::Effect> &effects()
{
    static const QHash<QString, Haptics::Effect> table{
        { QStringLiteral("flipper"), Haptics::Effect::Tick },
        { QStringLiteral("tick"), Haptics::Effect::Tick },
        { QStringLiteral("hit"), Haptics::Effect::Click },
        { QStringLiteral("launch"), Haptics::Effect::HeavyClick },
        { QStringLiteral("item_get"), Haptics::Effect::Reward },
        { QStringLiteral("light_on"), Haptics::Effect::LevelUp },
        { QStringLiteral("stairs"), Haptics::Effect::DoubleClick },
        { QStringLiteral("ball_lost"), Haptics::Effect::HeavyClick },
        { QStringLiteral("finale"), Haptics::Effect::Mastery },
    };
    return table;
}

}  // namespace

GameHaptics::GameHaptics(TapSensor *tapSensor, QObject *parent)
    : QObject(parent)
    , m_tapSensor(tapSensor)
    , m_available(Haptics::isAvailable())
{
    m_patternTimer.setSingleShot(false);
    connect(&m_patternTimer, &QTimer::timeout, this, &GameHaptics::nextInPattern);
    if (m_available)
    {
        m_worker.moveToThread(&m_thread);
        m_thread.start();
    }
}

GameHaptics::~GameHaptics()
{
    m_thread.quit();
    m_thread.wait();
}

QStringList GameHaptics::names() const
{
    QStringList list = effects().keys();
    list.append(QStringLiteral("purr"));
    list.sort();
    return list;
}

void GameHaptics::play(const QString &name)
{
    if (name == QLatin1String("purr"))
    {
        pattern(QStringList(PurrPulses, QStringLiteral("tick")), PurrIntervalMs);
        return;
    }
    const auto found = effects().constFind(name);
    if (found != effects().constEnd())
        emitEffect(found.value());
}

void GameHaptics::pattern(const QStringList &names, int intervalMs)
{
    m_patternTimer.stop();
    m_pattern = names;
    if (m_pattern.isEmpty())
        return;
    m_patternTimer.setInterval(qMax(1, intervalMs));
    nextInPattern();
    if (!m_pattern.isEmpty())
        m_patternTimer.start();
}

void GameHaptics::nextInPattern()
{
    if (m_pattern.isEmpty())
    {
        m_patternTimer.stop();
        return;
    }
    const QString name = m_pattern.takeFirst();
    const auto found = effects().constFind(name);
    if (found != effects().constEnd())
        emitEffect(found.value());
    if (m_pattern.isEmpty())
        m_patternTimer.stop();
}

bool GameHaptics::available() const
{
    return m_available;
}

bool GameHaptics::enabled() const
{
    return m_enabled;
}

void GameHaptics::setEnabled(bool enabled)
{
    if (m_enabled == enabled)
        return;
    m_enabled = enabled;
    if (!enabled)
    {
        m_patternTimer.stop();
        m_pattern.clear();
    }
    emit enabledChanged();
}

void GameHaptics::emitEffect(Haptics::Effect effect)
{
    if (!m_available || !m_enabled)
        return;

    if (isLight(effect))
    {
        if (m_lastLight.isValid() && m_lastLight.elapsed() < MinLightIntervalMs)
            return;
        if (m_pending.load() >= MaxPendingLight)
            return;
        m_lastLight.start();
    }
    if (m_tapSensor)
        m_tapSensor->suppress(effectDurationMs(effect) + SuppressMarginMs);
    m_pending.fetch_add(1);
    QMetaObject::invokeMethod(&m_worker, [this, effect] {
        Haptics::play(effect);
        m_pending.fetch_sub(1);
    }, Qt::QueuedConnection);
}

#pragma once

#include <QHash>
#include <QJsonArray>
#include <QJsonObject>
#include <QObject>
#include <QSet>
#include <QSettings>
#include <QString>
#include <QTimer>
#include <QVariantMap>
#include <memory>
#include <vector>

class QuestState : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int revision READ revision NOTIFY changed)
    Q_PROPERTY(bool finaleDone READ finaleDone WRITE setFinaleDone NOTIFY changed)
    Q_PROPERTY(int highScore READ highScore WRITE setHighScore NOTIFY changed)
    Q_PROPERTY(int floorCount READ floorCount CONSTANT)

public:
    struct Condition
    {
        QString name;
        int threshold = 0;
        bool counter = false;
    };

    struct Step
    {
        QString id;
        QString produces;
        QString hint;
        QString element;
        std::vector<Condition> needs;
    };

    struct Floor
    {
        int index = 0;
        QString id;
        QString name;
        QString intro;
        QString theme;
        int entrySide = 0;
        int stairsSide = 0;
        std::vector<Step> steps;
        std::vector<Condition> stairs;
        std::vector<Condition> done;
    };

    static constexpr int stateVersion = 1;
    static constexpr int saveDelayMs = 500;

    explicit QuestState(const QString &settingsPath = QString(), QObject *parent = nullptr);
    ~QuestState() override;

    bool loadData(const QString &floorsPath, const QString &textsPath);
    const std::vector<Floor> &floors() const { return m_floors; }
    QStringList textIds() const { return m_texts.keys(); }
    static Condition parseCondition(const QString &text);

    int revision() const { return m_revision; }
    int floorCount() const { return int(m_floors.size()); }
    bool finaleDone() const { return m_finaleDone; }
    void setFinaleDone(bool done);
    int highScore() const { return m_highScore; }
    void setHighScore(int score);

    Q_INVOKABLE bool has(const QString &flag) const;
    Q_INVOKABLE void set(const QString &flag);
    Q_INVOKABLE void clear(const QString &flag);

    Q_INVOKABLE int count(const QString &name) const;
    Q_INVOKABLE int add(const QString &name, int delta = 1, int max = -1);

    Q_INVOKABLE QString itemState(const QString &id) const;
    Q_INVOKABLE void give(const QString &id);
    Q_INVOKABLE void use(const QString &id);

    Q_INVOKABLE bool lightOn(int floor) const;
    Q_INVOKABLE void lightFloor(int floor);
    Q_INVOKABLE int litCount() const;

    Q_INVOKABLE bool satisfied(const QString &condition) const;
    Q_INVOKABLE bool stairsOpen(int floor) const;
    Q_INVOKABLE bool floorDone(int floor) const;
    Q_INVOKABLE int nextStopUp(int floor) const;
    Q_INVOKABLE QVariantMap nextStep(int floor) const;
    Q_INVOKABLE QVariantMap step(const QString &id) const;
    Q_INVOKABLE QVariantMap floorInfo(int floor) const;

    Q_INVOKABLE bool seen(const QString &textId) const;
    Q_INVOKABLE void markSeen(const QString &textId);
    Q_INVOKABLE bool visited(int floor) const;
    Q_INVOKABLE void markVisited(int floor);

    Q_INVOKABLE QVariantMap text(const QString &id) const;

    Q_INVOKABLE void resetNight();
    Q_INVOKABLE void devGrant(const QString &what);
    Q_INVOKABLE void save();

signals:
    void changed();
    void flagSet(const QString &flag);
    void counterChanged(const QString &name, int value);
    void stairsOpened(int floor);

private:
    bool conditionMet(const Condition &condition) const;
    bool allMet(const std::vector<Condition> &conditions) const;
    bool stepComplete(const Floor &floor, const Step &step) const;
    int counterTarget(const QString &name) const;
    const Floor *floorAt(int index) const;
    void grant(const Condition &condition);
    void touch();
    void checkStairs();
    void restore();
    void applyStateObject(const QJsonObject &object);
    QJsonObject stateObject() const;

    std::unique_ptr<QSettings> m_settings;
    std::vector<Floor> m_floors;
    QHash<QString, QVariantMap> m_texts;
    QHash<QString, int> m_targets;
    QSet<QString> m_flags;
    QHash<QString, int> m_counters;
    QSet<QString> m_seen;
    QSet<int> m_visited;
    QSet<int> m_stairsAnnounced;
    bool m_finaleDone = false;
    int m_highScore = 0;
    int m_revision = 0;
    bool m_dirty = false;
    bool m_restoring = false;
    QTimer m_saveTimer;
};

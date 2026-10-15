#include <QtTest>

#include <QDir>
#include <QMap>
#include <QSet>
#include <QTemporaryDir>

#include "queststate.h"

namespace {

constexpr int maxTextLength = 120;
constexpr int maxShortLength = 40;

}

class TstStoryData : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void floorLayout();
    void textsExist();
    void textLimits();
    void conditionsAreProduced();
    void doneCoversStairs();
    void noItemFromAbove();
    void itemSymbolsExist();
    void gameWalk();

private:
    int counterTarget(const QString &name) const;
    int producerFloor(const QString &name) const;

    QTemporaryDir m_dir;
    std::unique_ptr<QuestState> m_state;
    const std::vector<QuestState::Floor> *m_floors = nullptr;
};

void TstStoryData::initTestCase()
{
    QVERIFY(m_dir.isValid());
    m_state = std::make_unique<QuestState>(m_dir.filePath(QStringLiteral("state.ini")));
    const QString root = QStringLiteral(STORY_DIR);
    QVERIFY(m_state->loadData(root + QStringLiteral("/floors.json"), root + QStringLiteral("/texts_pl.json")));
    m_floors = &m_state->floors();
}

int TstStoryData::counterTarget(const QString &name) const
{
    int target = 0;
    auto scan = [&](const std::vector<QuestState::Condition> &conditions) {
        for (const QuestState::Condition &condition : conditions)
            if (condition.counter && condition.name == name)
                target = std::max(target, condition.threshold);
    };
    for (const QuestState::Floor &floor : *m_floors) {
        scan(floor.stairs);
        scan(floor.done);
        for (const QuestState::Step &step : floor.steps)
            scan(step.needs);
    }
    return target;
}

int TstStoryData::producerFloor(const QString &name) const
{
    for (const QuestState::Floor &floor : *m_floors)
        for (const QuestState::Step &step : floor.steps)
            if (step.produces == name)
                return floor.index;
    return -1;
}

void TstStoryData::floorLayout()
{
    QCOMPARE(int(m_floors->size()), 10);
    QSet<QString> stepIds;
    QSet<QString> floorIds;
    for (size_t i = 0; i < m_floors->size(); ++i) {
        const QuestState::Floor &floor = (*m_floors)[i];
        QCOMPARE(floor.index, int(i) + 1);
        QVERIFY(!floor.id.isEmpty());
        QVERIFY(!floor.name.isEmpty());
        QVERIFY(!floor.theme.isEmpty());
        QVERIFY2(!floorIds.contains(floor.id), qPrintable(floor.id));
        floorIds.insert(floor.id);
        QVERIFY(!floor.steps.empty());
        QVERIFY(!floor.done.empty());
        QVERIFY(floor.entrySide >= -1 && floor.entrySide <= 1);
        QVERIFY(floor.stairsSide >= -1 && floor.stairsSide <= 1);
        for (const QuestState::Step &step : floor.steps) {
            QVERIFY2(!stepIds.contains(step.id), qPrintable(step.id));
            stepIds.insert(step.id);
            QVERIFY2(!step.produces.isEmpty(), qPrintable(step.id));
            QVERIFY2(!step.element.isEmpty(), qPrintable(step.id));
            QVERIFY2(step.id.startsWith(QStringLiteral("f%1.").arg(floor.index)), qPrintable(step.id));
        }
        if (floor.index < 10)
            QVERIFY2(!floor.stairs.empty(), qPrintable(floor.id));
    }
    QVERIFY(m_floors->back().stairs.empty());
}

void TstStoryData::textsExist()
{
    const QStringList ids = m_state->textIds();
    for (const QuestState::Floor &floor : *m_floors) {
        QVERIFY2(ids.contains(floor.intro), qPrintable(floor.intro));
        for (const QuestState::Step &step : floor.steps)
            QVERIFY2(ids.contains(step.hint), qPrintable(step.id + " -> " + step.hint));
    }
    for (const QString &id : ids) {
        const QVariantMap entry = m_state->text(id);
        QVERIFY2(!entry.value("text").toString().isEmpty(), qPrintable(id));
        for (const QString &key : entry.keys())
            QVERIFY2(QStringList({ "text", "short", "icon", "cutscene", "draft" }).contains(key), qPrintable(id + ": " + key));
    }
}

void TstStoryData::textLimits()
{
    for (const QString &id : m_state->textIds()) {
        const QVariantMap entry = m_state->text(id);
        QVERIFY2(entry.value("text").toString().size() <= maxTextLength, qPrintable(id));
        QVERIFY2(entry.value("short").toString().size() <= maxShortLength, qPrintable(id));
    }
}

void TstStoryData::conditionsAreProduced()
{
    QSet<QString> produced;
    for (const QuestState::Floor &floor : *m_floors)
        for (const QuestState::Step &step : floor.steps)
            produced.insert(step.produces);
    auto check = [&](const std::vector<QuestState::Condition> &conditions, const QString &where) {
        for (const QuestState::Condition &condition : conditions)
            QVERIFY2(produced.contains(condition.name), qPrintable(where + ": " + condition.name));
    };
    for (const QuestState::Floor &floor : *m_floors) {
        check(floor.stairs, floor.id + " stairs");
        check(floor.done, floor.id + " done");
        for (const QuestState::Step &step : floor.steps)
            check(step.needs, step.id);
    }
}

void TstStoryData::doneCoversStairs()
{
    for (const QuestState::Floor &floor : *m_floors) {
        for (const QuestState::Condition &stair : floor.stairs) {
            bool covered = false;
            for (const QuestState::Condition &done : floor.done)
                if (done.name == stair.name && done.threshold >= stair.threshold)
                    covered = true;
            QVERIFY2(covered, qPrintable(floor.id + ": " + stair.name));
        }
    }
}

void TstStoryData::noItemFromAbove()
{
    for (const QuestState::Floor &floor : *m_floors) {
        auto check = [&](const std::vector<QuestState::Condition> &conditions, const QString &where) {
            for (const QuestState::Condition &condition : conditions) {
                const int origin = producerFloor(condition.name);
                QVERIFY2(origin >= 1 && origin <= floor.index, qPrintable(where + " needs " + condition.name + " from floor " + QString::number(origin)));
            }
        };
        check(floor.stairs, floor.id + " stairs");
        check(floor.done, floor.id + " done");
        for (const QuestState::Step &step : floor.steps)
            check(step.needs, step.id);
    }
}

void TstStoryData::itemSymbolsExist()
{
    const QDir symbols(QStringLiteral(SYMBOLS_DIR));
    for (const QuestState::Floor &floor : *m_floors)
        for (const QuestState::Step &step : floor.steps)
            if (step.produces.startsWith(QStringLiteral("item.")))
                QVERIFY2(symbols.exists(step.produces.mid(5) + QStringLiteral(".svg")), qPrintable(step.produces));
}

void TstStoryData::gameWalk()
{
    QuestState &quest = *m_state;
    quest.resetNight();

    int passes = 0;
    bool progress = true;
    while (progress) {
        progress = false;
        ++passes;
        QVERIFY2(passes < 50, "the walk does not converge");
        int reachable = 1;
        while (reachable < 10 && quest.stairsOpen(reachable))
            ++reachable;
        for (int index = 1; index <= reachable; ++index) {
            for (const QuestState::Step &step : (*m_floors)[size_t(index - 1)].steps) {
                const int target = counterTarget(step.produces);
                const bool done = target > 0 ? quest.count(step.produces) >= target : quest.has(step.produces);
                if (done)
                    continue;
                bool ready = true;
                for (const QuestState::Condition &condition : step.needs)
                    ready = ready && quest.satisfied(condition.counter ? QStringLiteral("%1>=%2").arg(condition.name).arg(condition.threshold) : condition.name);
                if (!ready)
                    continue;
                if (target > 0)
                    quest.add(step.produces, target - quest.count(step.produces));
                else
                    quest.set(step.produces);
                progress = true;
            }
        }
    }

    for (const QuestState::Floor &floor : *m_floors) {
        for (const QuestState::Step &step : floor.steps) {
            const int target = counterTarget(step.produces);
            const bool done = target > 0 ? quest.count(step.produces) >= target : quest.has(step.produces);
            QVERIFY2(done, qPrintable("deadlock at " + step.id));
        }
        QVERIFY2(quest.floorDone(floor.index), qPrintable(floor.id));
    }
    QVERIFY(quest.lightOn(10));
    QCOMPARE(quest.litCount(), 10);
    QCOMPARE(quest.nextStopUp(1), 10);
}

QTEST_GUILESS_MAIN(TstStoryData)

#include "tst_storydata.moc"

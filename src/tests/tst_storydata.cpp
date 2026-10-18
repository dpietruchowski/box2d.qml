#include <QtTest>

#include <QDir>
#include <QMap>
#include <QSet>
#include <QTemporaryDir>

#include "dmdfont.h"
#include "queststate.h"

namespace {

constexpr int panelWidth = 128;
constexpr int iconWidth = 32;
constexpr int textMargin = 2;
constexpr int linesPerPage = 2;
constexpr int maxTextPages = 3;
constexpr int maxShortPages = 1;

}

class TstStoryData : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void floorLayout();
    void textsExist();
    void textLimits();
    void storyFilesExist();
    void conditionsAreProduced();
    void producersAreTyped();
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
        for (const QuestState::Step &step : floor.steps) {
            QVERIFY2(ids.contains(step.hint), qPrintable(step.id + " -> " + step.hint));
            QVERIFY2(!m_state->text(step.hint).value("goal").toString().isEmpty(), qPrintable(step.hint + ": goal"));
        }
    }
    for (const QString &id : ids) {
        const QVariantMap entry = m_state->text(id);
        QVERIFY2(!entry.value("text").toString().isEmpty(), qPrintable(id));
        for (const QString &key : entry.keys())
            QVERIFY2(QStringList({ "text", "short", "goal", "icon", "cutscene", "draft" }).contains(key), qPrintable(id + ": " + key));
    }
}

void TstStoryData::textLimits()
{
    const auto font = DmdFont::load(QStringLiteral("5x7"), QString(), nullptr);
    QVERIFY(font);
    for (const QString &id : m_state->textIds()) {
        const QVariantMap entry = m_state->text(id);
        const int width = panelWidth - 2 * textMargin - (entry.value("icon").toString().isEmpty() ? 0 : iconWidth);
        const int textPages = int(font->paginate(entry.value("text").toString(), width, linesPerPage).size());
        QVERIFY2(textPages <= maxTextPages, qPrintable(QStringLiteral("%1 needs %2 pages").arg(id).arg(textPages)));
        if (entry.contains("short")) {
            const int shortPages = int(font->paginate(entry.value("short").toString(), width, linesPerPage).size());
            QVERIFY2(shortPages <= maxShortPages, qPrintable(QStringLiteral("%1 short needs %2 pages").arg(id).arg(shortPages)));
        }
        if (entry.contains("goal")) {
            const int goalLines = int(font->paginate(entry.value("goal").toString(), panelWidth - 2 * textMargin, 1).size());
            QVERIFY2(goalLines == 1, qPrintable(QStringLiteral("%1 goal needs %2 lines").arg(id).arg(goalLines)));
        }
    }
}

void TstStoryData::storyFilesExist()
{
    const QDir story(QStringLiteral(DMD_STORY_DIR));
    for (const QString &id : m_state->textIds()) {
        const QVariantMap entry = m_state->text(id);
        const QString icon = entry.value("icon").toString();
        if (!icon.isEmpty())
            QVERIFY2(story.exists(QStringLiteral("icons/%1.dmd").arg(icon)), qPrintable(id + ": icon " + icon));
        const QString cutscene = entry.value("cutscene").toString();
        if (!cutscene.isEmpty())
            QVERIFY2(story.exists(cutscene + QStringLiteral(".dmd")), qPrintable(id + ": cutscene " + cutscene));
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

void TstStoryData::producersAreTyped()
{
    const QSet<QString> flagOnly{ "f3.cat", "f4.photo1", "f4.photo2", "f4.photo3", "f4.photo4", "f5.telegraph" };
    QSet<QString> referenced;
    auto collect = [&](const std::vector<QuestState::Condition> &conditions) {
        for (const QuestState::Condition &condition : conditions)
            if (!condition.counter)
                referenced.insert(condition.name);
    };
    for (const QuestState::Floor &floor : *m_floors) {
        collect(floor.stairs);
        collect(floor.done);
        for (const QuestState::Step &step : floor.steps)
            collect(step.needs);
    }
    for (const QuestState::Floor &floor : *m_floors)
        for (const QuestState::Step &step : floor.steps) {
            const bool isCounter = counterTarget(step.produces) > 0;
            const bool isFlag = referenced.contains(step.produces) || flagOnly.contains(step.produces);
            QVERIFY2(isCounter != isFlag, qPrintable(step.id + " produces " + step.produces + " that is neither a flag nor a counter with a target"));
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

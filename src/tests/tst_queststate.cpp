#include <QtTest>

#include <QSignalSpy>
#include <QTemporaryDir>

#include "queststate.h"

class TstQuestState : public QObject
{
    Q_OBJECT

private slots:
    void init();
    void flags();
    void counters();
    void items();
    void conditions();
    void stairsAndDone();
    void nextStopUp();
    void nextStep();
    void stepState();
    void stairsOpenedOnce();
    void addNeverLowers();
    void finalFloorCompletes();
    void optionalStepsComeLast();
    void persistence();
    void debouncedSave();
    void destructorSaves();
    void versionMismatch();
    void resetNight();
    void devGrant();
    void texts();

private:
    QString settingsPath() const { return m_dir.filePath(QStringLiteral("state.ini")); }
    std::unique_ptr<QuestState> create() const;

    QTemporaryDir m_dir;
};

std::unique_ptr<QuestState> TstQuestState::create() const
{
    auto quest = std::make_unique<QuestState>(settingsPath());
    const QString root = QStringLiteral(STORY_DIR);
    if (!quest->loadData(root + QStringLiteral("/floors.json"), root + QStringLiteral("/texts_pl.json")))
        return nullptr;
    return quest;
}

void TstQuestState::init()
{
    QFile::remove(settingsPath());
}

void TstQuestState::flags()
{
    auto quest = create();
    QVERIFY(quest);
    QSignalSpy spy(quest.get(), &QuestState::flagSet);
    QVERIFY(!quest->has("item.matches"));
    quest->set("item.matches");
    quest->set("item.matches");
    QVERIFY(quest->has("item.matches"));
    QCOMPARE(spy.count(), 1);
    QCOMPARE(spy.first().first().toString(), QStringLiteral("item.matches"));
    quest->clear("item.matches");
    QVERIFY(!quest->has("item.matches"));
    quest->set("item.matches");
    QCOMPARE(spy.count(), 2);
}

void TstQuestState::counters()
{
    auto quest = create();
    QVERIFY(quest);
    QSignalSpy spy(quest.get(), &QuestState::counterChanged);
    QCOMPARE(quest->count("f3.firewood"), 0);
    QCOMPARE(quest->add("f3.firewood", 5, 12), 5);
    QCOMPARE(quest->add("f3.firewood", 5, 12), 10);
    QCOMPARE(quest->add("f3.firewood", 5, 12), 12);
    QCOMPARE(quest->add("f3.firewood", 5, 12), 12);
    QCOMPARE(spy.count(), 3);
    QCOMPARE(spy.last().at(1).toInt(), 12);
    QCOMPARE(quest->add("f1.drawers"), 1);
    QCOMPARE(quest->add("f1.drawers", -5), 0);
}

void TstQuestState::items()
{
    auto quest = create();
    QVERIFY(quest);
    QCOMPARE(quest->itemState("key"), QStringLiteral("none"));
    quest->give("key");
    QCOMPARE(quest->itemState("key"), QStringLiteral("held"));
    QVERIFY(quest->has("item.key"));
    quest->use("key");
    QCOMPARE(quest->itemState("key"), QStringLiteral("used"));
}

void TstQuestState::conditions()
{
    const QuestState::Condition flag = QuestState::parseCondition("light.2");
    QVERIFY(!flag.counter);
    QCOMPARE(flag.name, QStringLiteral("light.2"));
    const QuestState::Condition counter = QuestState::parseCondition("f7.compass>=4");
    QVERIFY(counter.counter);
    QCOMPARE(counter.name, QStringLiteral("f7.compass"));
    QCOMPARE(counter.threshold, 4);

    auto quest = create();
    QVERIFY(quest);
    QVERIFY(!quest->satisfied("f7.compass>=4"));
    quest->add("f7.compass", 3);
    QVERIFY(!quest->satisfied("f7.compass>=4"));
    quest->add("f7.compass");
    QVERIFY(quest->satisfied("f7.compass>=4"));
    QVERIFY(!quest->satisfied("light.7"));
    quest->lightFloor(7);
    QVERIFY(quest->satisfied("light.7"));
    QVERIFY(quest->lightOn(7));
    QCOMPARE(quest->litCount(), 1);
}

void TstQuestState::stairsAndDone()
{
    auto quest = create();
    QVERIFY(quest);
    QVERIFY(!quest->stairsOpen(1));
    QVERIFY(!quest->floorDone(1));
    quest->lightFloor(1);
    QVERIFY(!quest->stairsOpen(1));
    QVERIFY(!quest->floorDone(1));
    quest->give("key");
    QVERIFY(quest->stairsOpen(1));
    QVERIFY(quest->floorDone(1));

    QVERIFY(!quest->stairsOpen(2));
    quest->lightFloor(2);
    QVERIFY(!quest->stairsOpen(2));
    quest->give("kerosene");
    QVERIFY(!quest->stairsOpen(2));
    QVERIFY(!quest->floorDone(2));
    quest->give("rope");
    QVERIFY(quest->stairsOpen(2));
    QVERIFY(quest->floorDone(2));

    QVERIFY(!quest->stairsOpen(10));
    QVERIFY(!quest->stairsOpen(0));
    QVERIFY(!quest->stairsOpen(11));
    QVERIFY(!quest->floorDone(11));
}

void TstQuestState::nextStopUp()
{
    auto quest = create();
    QVERIFY(quest);
    QCOMPARE(quest->nextStopUp(1), 2);
    quest->devGrant("done.2");
    QCOMPARE(quest->nextStopUp(1), 3);
    quest->devGrant("done.3");
    quest->devGrant("done.4");
    QCOMPARE(quest->nextStopUp(1), 5);
    QCOMPARE(quest->nextStopUp(4), 5);
    quest->devGrant("done.5");
    quest->devGrant("done.6");
    quest->devGrant("done.7");
    quest->devGrant("done.8");
    quest->devGrant("done.9");
    QCOMPARE(quest->nextStopUp(1), 10);
    QCOMPARE(quest->nextStopUp(9), 10);
    QCOMPARE(quest->nextStopUp(10), 10);
}

void TstQuestState::nextStep()
{
    auto quest = create();
    QVERIFY(quest);
    QCOMPARE(quest->nextStep(1).value("id").toString(), QStringLiteral("f1.drawers"));
    quest->add("f1.drawers", 3);
    QCOMPARE(quest->nextStep(1).value("id").toString(), QStringLiteral("f1.matches"));
    quest->give("matches");
    QCOMPARE(quest->nextStep(1).value("id").toString(), QStringLiteral("f1.lamp"));
    QCOMPARE(quest->nextStep(1).value("hint").toString(), QStringLiteral("f1.hint.lamp"));
    quest->lightFloor(1);
    QCOMPARE(quest->nextStep(1).value("id").toString(), QStringLiteral("f1.barrel"));
    QCOMPARE(quest->nextStep(1).value("element").toString(), QStringLiteral("f1.barrel"));
    quest->add("f1.barrel", 5);
    QCOMPARE(quest->nextStep(1).value("id").toString(), QStringLiteral("f1.barrel"));
    quest->add("f1.barrel", 1);
    QCOMPARE(quest->nextStep(1).value("id").toString(), QStringLiteral("f1.key"));
    QVERIFY(quest->nextStep(99).isEmpty());

    QCOMPARE(quest->nextStep(2).value("id").toString(), QStringLiteral("f2.lamp"));
    quest->lightFloor(2);
    QCOMPARE(quest->nextStep(2).value("id").toString(), QStringLiteral("f2.shelf"));
    quest->add("f2.kerosene", 5);
    QCOMPARE(quest->nextStep(2).value("id").toString(), QStringLiteral("f2.kerosene"));
}

void TstQuestState::stepState()
{
    auto quest = create();
    QVERIFY(quest);
    QVERIFY(quest->step("nope").isEmpty());
    QVariantMap lamp = quest->step("f1.lamp");
    QCOMPARE(lamp.value("floor").toInt(), 1);
    QCOMPARE(lamp.value("hint").toString(), QStringLiteral("f1.hint.lamp"));
    QVERIFY(!lamp.value("ready").toBool());
    QVERIFY(!lamp.value("done").toBool());
    QVERIFY(quest->step("f1.drawers").value("ready").toBool());
    quest->add("f1.drawers", 2);
    QVERIFY(!quest->step("f1.drawers").value("done").toBool());
    quest->add("f1.drawers");
    QVERIFY(quest->step("f1.drawers").value("done").toBool());
    QVERIFY(!quest->step("f1.matches").value("done").toBool());
    quest->give("matches");
    QVERIFY(quest->step("f1.lamp").value("ready").toBool());
    quest->lightFloor(1);
    QVERIFY(quest->step("f1.lamp").value("done").toBool());
}

void TstQuestState::stairsOpenedOnce()
{
    auto quest = create();
    QVERIFY(quest);
    QSignalSpy spy(quest.get(), &QuestState::stairsOpened);
    quest->give("key");
    quest->lightFloor(1);
    QCOMPARE(spy.count(), 1);
    QCOMPARE(spy.first().first().toInt(), 1);
    quest->clear("light.1");
    quest->lightFloor(1);
    QCOMPARE(spy.count(), 1);
    quest->lightFloor(2);
    quest->give("kerosene");
    quest->give("rope");
    QCOMPARE(spy.count(), 2);
    QCOMPARE(spy.last().first().toInt(), 2);
}

void TstQuestState::addNeverLowers()
{
    auto quest = create();
    QVERIFY(quest);
    quest->add("f3.firewood", 14);
    QCOMPARE(quest->add("f3.firewood", 1, 12), 14);
    QCOMPARE(quest->count("f3.firewood"), 14);
    QCOMPARE(quest->add("f3.firewood", -4, 12), 10);
}

void TstQuestState::finalFloorCompletes()
{
    auto quest = create();
    QVERIFY(quest);
    quest->add("f10.kerosene", 2);
    quest->set("f10.wick");
    quest->lightFloor(10);
    QCOMPARE(quest->nextStep(10).value("id").toString(), QStringLiteral("f10.ship"));
    QVERIFY(!quest->floorDone(10));
    quest->add("f10.ship", 5);
    QCOMPARE(quest->nextStep(10).value("id").toString(), QStringLiteral("f10.ship"));
    quest->add("f10.ship");
    QVERIFY(quest->nextStep(10).isEmpty());
    QVERIFY(quest->floorDone(10));
}

void TstQuestState::optionalStepsComeLast()
{
    auto quest = create();
    QVERIFY(quest);
    QCOMPARE(quest->nextStep(4).value("id").toString(), QStringLiteral("f4.lamp"));
    quest->devGrant("items");
    QCOMPARE(quest->nextStep(4).value("id").toString(), QStringLiteral("f4.lamp"));
    quest->lightFloor(4);
    QCOMPARE(quest->nextStep(4).value("id").toString(), QStringLiteral("f4.photo1"));
    QVERIFY(quest->floorDone(4));
    QVERIFY(quest->step("f4.box").value("done").toBool());
    QVERIFY(quest->step("f1.drawers").value("done").toBool());
    QVERIFY(!quest->step("f2.lamp").value("done").toBool());
}

void TstQuestState::debouncedSave()
{
    auto quest = create();
    QVERIFY(quest);
    quest->set("item.key");
    QVERIFY(!QSettings(settingsPath(), QSettings::IniFormat).contains("lighthouse/state"));
    QTRY_VERIFY_WITH_TIMEOUT(QSettings(settingsPath(), QSettings::IniFormat).contains("lighthouse/state"), 2000);
    auto other = create();
    QVERIFY(other);
    QVERIFY(other->has("item.key"));
}

void TstQuestState::destructorSaves()
{
    {
        auto quest = create();
        QVERIFY(quest);
        quest->set("item.rope");
        quest->add("f2.ropes", 2);
    }
    auto quest = create();
    QVERIFY(quest);
    QVERIFY(quest->has("item.rope"));
    QCOMPARE(quest->count("f2.ropes"), 2);
}

void TstQuestState::persistence()
{
    {
        auto quest = create();
        QVERIFY(quest);
        quest->set("item.matches");
        quest->add("f1.drawers", 2);
        quest->markSeen("f1.intro");
        quest->markVisited(3);
        quest->setHighScore(4200);
        quest->setFinaleDone(true);
        quest->give("key");
        quest->lightFloor(1);
        quest->save();
    }
    auto quest = create();
    QVERIFY(quest);
    QVERIFY(quest->has("item.matches"));
    QCOMPARE(quest->count("f1.drawers"), 2);
    QVERIFY(quest->seen("f1.intro"));
    QVERIFY(!quest->seen("f2.intro"));
    QVERIFY(quest->visited(3));
    QVERIFY(!quest->visited(2));
    QCOMPARE(quest->highScore(), 4200);
    QVERIFY(quest->finaleDone());
    QSignalSpy spy(quest.get(), &QuestState::stairsOpened);
    quest->lightFloor(1);
    QCOMPARE(spy.count(), 0);
}

void TstQuestState::versionMismatch()
{
    {
        QSettings settings(settingsPath(), QSettings::IniFormat);
        settings.setValue("lighthouse/state", QByteArray("{\"version\":99,\"flags\":[\"item.key\"]}"));
    }
    auto quest = create();
    QVERIFY(quest);
    QVERIFY(!quest->has("item.key"));
    {
        QSettings settings(settingsPath(), QSettings::IniFormat);
        settings.setValue("lighthouse/state", QByteArray("not json"));
    }
    quest = create();
    QVERIFY(quest);
    QVERIFY(!quest->has("item.key"));
}

void TstQuestState::resetNight()
{
    auto quest = create();
    QVERIFY(quest);
    quest->set("item.key");
    quest->add("f1.drawers", 2);
    quest->markSeen("f1.intro");
    quest->setHighScore(100);
    quest->setFinaleDone(true);
    const int revision = quest->revision();
    quest->resetNight();
    QVERIFY(quest->revision() > revision);
    QVERIFY(!quest->has("item.key"));
    QCOMPARE(quest->count("f1.drawers"), 0);
    QVERIFY(!quest->seen("f1.intro"));
    QVERIFY(!quest->finaleDone());
    QCOMPARE(quest->highScore(), 100);
}

void TstQuestState::devGrant()
{
    auto quest = create();
    QVERIFY(quest);
    quest->devGrant("items");
    for (const char *item : { "matches", "key", "kerosene", "rope", "logbook", "wick", "oilcan" })
        QCOMPARE(quest->itemState(item), QStringLiteral("held"));
    quest->devGrant("lit.5");
    QVERIFY(quest->lightOn(5));
    quest->devGrant("stairs.7");
    QVERIFY(quest->stairsOpen(7));
    QVERIFY(quest->floorDone(7));
    quest->devGrant("f3.firewood>=12");
    QCOMPARE(quest->count("f3.firewood"), 12);
    quest->devGrant("custom.flag");
    QVERIFY(quest->has("custom.flag"));
}

void TstQuestState::texts()
{
    auto quest = create();
    QVERIFY(quest);
    const QVariantMap intro = quest->text("f1.intro");
    QVERIFY(intro.value("text").toString().contains(QStringLiteral("Sztormowa")));
    QCOMPARE(intro.value("cutscene").toString(), QStringLiteral("intro"));
    QVERIFY(quest->text("missing").isEmpty());
    QCOMPARE(quest->floorInfo(3).value("id").toString(), QStringLiteral("kitchen"));
    QCOMPARE(quest->floorInfo(3).value("name").toString(), QStringLiteral("Kuchnia"));
    QCOMPARE(quest->floorCount(), 10);
}

QTEST_GUILESS_MAIN(TstQuestState)

#include "tst_queststate.moc"

#include <QTest>

#include <dmdfont.h>
#include <dmdplayer.h>

namespace {

DmdRenderOptions panelOptions()
{
    DmdRenderOptions options;
    options.panel = QSize(16, 8);
    return options;
}

DmdPlayer::Request scene(const QString &name, const QByteArray &text, int priority = 0,
                         int loops = DmdPlayer::DocumentLoops)
{
    DmdPlayer::Request r;
    r.name = name;
    r.doc = std::make_shared<const DmdDocument>(DmdDocument::parse(QString::fromUtf8(text)));
    r.priority = priority;
    r.loops = loops;
    return r;
}

QByteArray timed(int ms, const QByteArray &extra = QByteArray())
{
    return "dmd 1\nsize 2x1\nduration " + QByteArray::number(ms) + "\n" + extra + "frame\n#.\nend\n";
}

QStringList names(const QVector<DmdPlayer::Event> &events)
{
    QStringList out;
    for (const auto &e : events)
        out << (e.type == DmdPlayer::Event::Started ? "+" : "-") + e.name;
    return out;
}

}

class TstDmdPlayer : public QObject
{
    Q_OBJECT

private slots:
    void staticSceneNeverEnds();
    void durationEndsScene();
    void loopsFromFileAndOption();
    void animationLength();
    void scrollingTextLength();
    void returnsToBackground();
    void queueOrderedByPriority();
    void interruptNeedsHigherPriority();
    void endlessSceneYields();
    void clearDropsQueue();
    void sceneTimeWraps();
    void largeJumpRunsChain();
    void remeasureFollowsVariables();
    void updateFollowsAnimation();
};

void TstDmdPlayer::remeasureFollowsVariables()
{
    DmdRenderOptions options = panelOptions();
    options.variables.insert(QStringLiteral("v"), QStringLiteral("1"));
    DmdPlayer p;
    p.play(scene("s", "dmd 1\ntext \"{v}\" font=3x5 scroll=left speed=1000 loop=1\n"), false, 0, options);
    const qint64 shortEnd = p.msUntilEnd(0);

    options.variables.insert(QStringLiteral("v"), QStringLiteral("1111111"));
    p.remeasure(options);
    QVERIFY(p.msUntilEnd(0) > shortEnd);
}

void TstDmdPlayer::updateFollowsAnimation()
{
    DmdPlayer p;
    QCOMPARE(p.msUntilUpdate(0), qint64(-1));

    p.setBackground(scene("bg", "dmd 1\ntext \"HI\" font=3x5\n"), 0, panelOptions());
    QCOMPARE(p.msUntilUpdate(0), qint64(-1));

    p.play(scene("blink", "dmd 1\nduration 1000\ntext \"HI\" font=3x5 blink=300\n"), false, 0, panelOptions());
    QCOMPARE(p.msUntilUpdate(0), qint64(300));
    QCOMPARE(p.msUntilUpdate(950), qint64(50));

    p.play(scene("still", timed(500)), false, 0, panelOptions());
    p.advance(1000, panelOptions());
    QCOMPARE(p.sceneName(), QString("still"));
    QCOMPARE(p.msUntilUpdate(1100), qint64(400));
}

void TstDmdPlayer::staticSceneNeverEnds()
{
    DmdPlayer p;
    p.play(scene("a", "dmd 1\nsize 2x1\nframe\n#.\nend\n"), false, 0, panelOptions());
    QCOMPARE(names(p.takeEvents()), QStringList{ "+a" });
    p.advance(10000000, panelOptions());
    QCOMPARE(p.sceneName(), QString("a"));
    QCOMPARE(p.msUntilEnd(10000000), qint64(-1));
    QVERIFY(p.takeEvents().isEmpty());
}

void TstDmdPlayer::durationEndsScene()
{
    DmdPlayer p;
    p.play(scene("a", timed(500)), false, 1000, panelOptions());
    p.takeEvents();
    QCOMPARE(p.msUntilEnd(1200), qint64(300));
    p.advance(1499, panelOptions());
    QVERIFY(p.takeEvents().isEmpty());
    QVERIFY(!p.isIdle());
    p.advance(1500, panelOptions());
    QCOMPARE(names(p.takeEvents()), QStringList{ "-a" });
    QVERIFY(p.isIdle());
}

void TstDmdPlayer::loopsFromFileAndOption()
{
    const QByteArray looped = "dmd 1\nsize 2x1\nloop 2\n" + timed(100).mid(6);
    DmdPlayer p;
    p.play(scene("file", looped), false, 0, panelOptions());
    p.advance(199, panelOptions());
    QVERIFY(!p.isIdle());
    p.advance(200, panelOptions());
    QVERIFY(p.isIdle());

    p.takeEvents();
    p.play(scene("opt", looped, 0, 5), false, 0, panelOptions());
    QCOMPARE(p.msUntilEnd(0), qint64(500));

    p.clear(0, panelOptions());
    p.play(scene("forever", looped, 0, -1), false, 0, panelOptions());
    QCOMPARE(p.msUntilEnd(0), qint64(-1));
    p.clear(0, panelOptions());
    p.play(scene("zero", looped, 0, 0), false, 0, panelOptions());
    QCOMPARE(p.msUntilEnd(0), qint64(-1));
}

void TstDmdPlayer::animationLength()
{
    const QByteArray anim = "dmd 1\nsize 2x1\nfps 10\nframe\n#.\nend\nframe\n.#\nend\nframe\n##\nend\n";
    DmdPlayer p;
    p.play(scene("anim", anim), false, 0, panelOptions());
    QCOMPARE(p.msUntilEnd(0), qint64(300));
}

void TstDmdPlayer::scrollingTextLength()
{
    QString error;
    const auto font = DmdFont::load(QStringLiteral("3x5"), QString(), &error);
    QVERIFY2(font, qPrintable(error));
    const qint64 width = font->textWidth(QStringLiteral("HI"));

    const auto once = scene("t", "dmd 1\ntext \"HI\" font=3x5 color=# scroll=left speed=10\n");
    QCOMPARE(DmdRenderer::passLengthMs(*once.doc, panelOptions()), (16 + width) * 100);

    const auto twice = scene("t", "dmd 1\ntext \"HI\" font=3x5 color=# scroll=left speed=10 loop=2 gap=3\n");
    QCOMPARE(DmdRenderer::passLengthMs(*twice.doc, panelOptions()), (width + 3 + 16 + width) * 100);

    const auto endless = scene("t", "dmd 1\ntext \"HI\" font=3x5 color=# scroll=left speed=10 loop=0\n");
    QCOMPARE(DmdRenderer::passLengthMs(*endless.doc, panelOptions()), qint64(-1));

    const auto statik = scene("t", "dmd 1\ntext \"HI\" font=3x5 color=#\n");
    QCOMPARE(DmdRenderer::passLengthMs(*statik.doc, panelOptions()), qint64(-1));
}

void TstDmdPlayer::returnsToBackground()
{
    DmdPlayer p;
    p.setBackground(scene("score", "dmd 1\nsize 2x1\nframe\n.#\nend\n"), 0, panelOptions());
    QVERIFY(p.isBackground());
    QCOMPARE(p.sceneName(), QString("score"));
    QVERIFY(p.takeEvents().isEmpty());

    p.play(scene("jackpot", timed(300)), false, 100, panelOptions());
    QVERIFY(!p.isBackground());
    p.advance(399, panelOptions());
    QCOMPARE(p.sceneName(), QString("jackpot"));
    p.advance(400, panelOptions());
    QVERIFY(p.isBackground());
    QCOMPARE(names(p.takeEvents()), (QStringList{ "+jackpot", "-jackpot" }));
}

void TstDmdPlayer::queueOrderedByPriority()
{
    DmdPlayer p;
    p.play(scene("a", timed(100), 0), false, 0, panelOptions());
    p.play(scene("b", timed(100), 1), false, 0, panelOptions());
    p.play(scene("c", timed(100), 5), false, 0, panelOptions());
    p.play(scene("d", timed(100), 1), false, 0, panelOptions());
    QCOMPARE(p.queued(), 3);
    p.takeEvents();

    p.advance(100, panelOptions());
    QCOMPARE(p.sceneName(), QString("c"));
    p.advance(200, panelOptions());
    QCOMPARE(p.sceneName(), QString("b"));
    p.advance(300, panelOptions());
    QCOMPARE(p.sceneName(), QString("d"));
    p.advance(400, panelOptions());
    QVERIFY(p.isIdle());
    QCOMPARE(names(p.takeEvents()),
             (QStringList{ "-a", "+c", "-c", "+b", "-b", "+d", "-d" }));
}

void TstDmdPlayer::interruptNeedsHigherPriority()
{
    DmdPlayer p;
    p.play(scene("a", timed(1000), 1), false, 0, panelOptions());
    p.takeEvents();

    p.play(scene("low", timed(100), 0), true, 10, panelOptions());
    QCOMPARE(p.sceneName(), QString("a"));
    p.play(scene("same", timed(100), 1), true, 10, panelOptions());
    QCOMPARE(p.sceneName(), QString("a"));
    QCOMPARE(p.queued(), 2);

    p.play(scene("high", timed(100), 2), true, 20, panelOptions());
    QCOMPARE(p.sceneName(), QString("high"));
    QCOMPARE(names(p.takeEvents()), (QStringList{ "-a", "+high" }));

    p.advance(120, panelOptions());
    QCOMPARE(p.sceneName(), QString("same"));
}

void TstDmdPlayer::endlessSceneYields()
{
    DmdPlayer p;
    p.play(scene("forever", "dmd 1\nsize 2x1\nframe\n#.\nend\n", 1), false, 0, panelOptions());
    p.takeEvents();

    p.play(scene("low", timed(100), 0), true, 10, panelOptions());
    QCOMPARE(p.sceneName(), QString("forever"));
    QCOMPARE(p.queued(), 1);

    p.play(scene("same", timed(100), 1), false, 20, panelOptions());
    QCOMPARE(p.sceneName(), QString("same"));
    QCOMPARE(names(p.takeEvents()), (QStringList{ "-forever", "+same" }));

    p.advance(120, panelOptions());
    QCOMPARE(p.sceneName(), QString("low"));
}

void TstDmdPlayer::clearDropsQueue()
{
    DmdPlayer p;
    p.setBackground(scene("bg", "dmd 1\nsize 2x1\nframe\n#.\nend\n"), 0, panelOptions());
    p.play(scene("a", timed(1000)), false, 0, panelOptions());
    p.play(scene("b", timed(1000)), false, 0, panelOptions());
    p.takeEvents();
    p.clear(10, panelOptions());
    QVERIFY(p.isBackground());
    QCOMPARE(p.queued(), 0);
    QCOMPARE(names(p.takeEvents()), QStringList{ "-a" });
}

void TstDmdPlayer::sceneTimeWraps()
{
    DmdPlayer p;
    p.play(scene("a", timed(300), 0, 3), false, 1000, panelOptions());
    QCOMPARE(p.sceneTime(1000), qint64(0));
    QCOMPARE(p.sceneTime(1250), qint64(250));
    QCOMPARE(p.sceneTime(1350), qint64(50));
    QCOMPARE(p.sceneTime(1650), qint64(50));
}

void TstDmdPlayer::largeJumpRunsChain()
{
    DmdPlayer p;
    p.setBackground(scene("bg", "dmd 1\nsize 2x1\nframe\n#.\nend\n"), 0, panelOptions());
    p.play(scene("a", timed(100)), false, 0, panelOptions());
    p.play(scene("b", timed(100)), false, 0, panelOptions());
    p.takeEvents();
    p.advance(10000, panelOptions());
    QCOMPARE(names(p.takeEvents()), (QStringList{ "-a", "+b", "-b" }));
    QVERIFY(p.isBackground());
}

QTEST_APPLESS_MAIN(TstDmdPlayer)

#include "tst_dmdplayer.moc"

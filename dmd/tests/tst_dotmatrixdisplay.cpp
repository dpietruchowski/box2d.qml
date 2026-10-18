#include <QGuiApplication>
#include <QImage>
#include <QQuickWindow>
#include <QSGRendererInterface>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

#include <dotmatrixdisplay.h>

namespace {

QString writeFile(const QTemporaryDir &dir, const QString &name, const QByteArray &content)
{
    const QString path = dir.filePath(name);
    QFile f(path);
    if (f.open(QIODevice::WriteOnly))
        f.write(content);
    return path;
}

}

class TstDotMatrixDisplay : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void rendersDotsAndGaps();
    void panelFollowsDensity();
    void explicitPanelWins();
    void uploadsOnlyWhenBufferChanges();
    void reportsParseErrors();
    void glowSpillsIntoGap();
    void scrollingTextUploadsOnlyOnSteps();
    void eventsReturnToBackground();
    void showTextBuildsScene();
    void pauseStopsClock();
    void realClockEndsScene();

private:
    QTemporaryDir m_dir;
};

void TstDotMatrixDisplay::initTestCase()
{
    QVERIFY(m_dir.isValid());
}

void TstDotMatrixDisplay::rendersDotsAndGaps()
{
    const QString path = writeFile(m_dir, "rgb.dmd", "dmd 1\nsize 4x2\nframe\nRGB.\n.BGR\nend\n");
    QQuickWindow window;
    window.resize(80, 40);
    DotMatrixDisplay display;
    display.setParentItem(window.contentItem());
    display.setSize(QSizeF(80, 40));
    display.setDotDensity(20);
    display.setDotShape(DotMatrixDisplay::Square);
    display.setDotGap(0.5);
    display.setGlow(0);
    display.setOffColor(QColor("#101010"));
    display.setSource(QUrl::fromLocalFile(path));
    window.show();
    QVERIFY(QTest::qWaitForWindowExposed(&window));
    QCOMPARE(display.columns(), 4);
    QCOMPARE(display.rows(), 2);

    const QImage shot = window.grabWindow().convertToFormat(QImage::Format_RGB32);
    QCOMPARE(shot.size(), QSize(80, 40));
    QCOMPARE(QColor(shot.pixel(10, 10)), QColor(Qt::red));
    QCOMPARE(QColor(shot.pixel(30, 10)), QColor(Qt::green));
    QCOMPARE(QColor(shot.pixel(50, 10)), QColor(Qt::blue));
    QCOMPARE(QColor(shot.pixel(70, 10)), QColor("#101010"));
    QCOMPARE(QColor(shot.pixel(10, 30)), QColor("#101010"));
    QCOMPARE(QColor(shot.pixel(30, 30)), QColor(Qt::blue));
    QCOMPARE(QColor(shot.pixel(1, 1)), QColor(Qt::black));
    QCOMPARE(QColor(shot.pixel(20, 10)), QColor(Qt::black));
}

void TstDotMatrixDisplay::panelFollowsDensity()
{
    QQuickWindow window;
    DotMatrixDisplay display;
    display.setParentItem(window.contentItem());
    display.setSize(QSizeF(100, 50));
    display.setDotDensity(10);
    QCOMPARE(display.columns(), 10);
    QCOMPARE(display.rows(), 5);
    display.setDotDensity(5);
    QCOMPARE(display.columns(), 20);
    QCOMPARE(display.rows(), 10);
    display.setSize(QSizeF(50, 50));
    QCOMPARE(display.columns(), 10);
}

void TstDotMatrixDisplay::explicitPanelWins()
{
    QQuickWindow window;
    DotMatrixDisplay display;
    display.setParentItem(window.contentItem());
    display.setSize(QSizeF(100, 50));
    display.setColumns(32);
    display.setRows(8);
    display.setDotDensity(2);
    QCOMPARE(display.columns(), 32);
    QCOMPARE(display.rows(), 8);
    display.resetColumns();
    QCOMPARE(display.columns(), 50);
    QCOMPARE(display.rows(), 8);
}

void TstDotMatrixDisplay::uploadsOnlyWhenBufferChanges()
{
    const QString path = writeFile(m_dir, "still.dmd", "dmd 1\nsize 2x1\nframe\nR.\nend\n");
    QQuickWindow window;
    window.resize(40, 20);
    DotMatrixDisplay display;
    display.setParentItem(window.contentItem());
    display.setSize(QSizeF(40, 20));
    display.setDotDensity(20);
    display.setSource(QUrl::fromLocalFile(path));
    window.show();
    QVERIFY(QTest::qWaitForWindowExposed(&window));
    QTRY_VERIFY(display.textureUploads() >= 1);
    const int before = display.textureUploads();

    display.setPlaying(false);
    for (int t = 0; t < 40; ++t) {
        display.advance(16);
        window.grabWindow();
    }
    QCOMPARE(display.textureUploads(), before);

    display.setVariables({ { "a", "b" } });
    window.grabWindow();
    QCOMPARE(display.textureUploads(), before);

    display.setBrightness(0.5);
    window.grabWindow();
    QCOMPARE(display.textureUploads(), before + 1);
}

void TstDotMatrixDisplay::reportsParseErrors()
{
    const QString path = writeFile(m_dir, "bad.dmd", "dmd 1\nsize 2x1\nbogus\n");
    DotMatrixDisplay display;
    QSignalSpy spy(&display, &DotMatrixDisplay::parseError);
    display.setSource(QUrl::fromLocalFile(path));
    QVERIFY(spy.count() >= 1);
    QCOMPARE(spy.first().at(0).toInt(), 3);
}

void TstDotMatrixDisplay::glowSpillsIntoGap()
{
    const QString path = writeFile(m_dir, "one.dmd", "dmd 1\nsize 3x1\nframe\n.R.\nend\n");
    auto grab = [&](qreal glow) {
        QQuickWindow window;
        window.resize(60, 20);
        DotMatrixDisplay display;
        display.setParentItem(window.contentItem());
        display.setSize(QSizeF(60, 20));
        display.setDotDensity(20);
        display.setDotShape(DotMatrixDisplay::Square);
        display.setDotGap(0.5);
        display.setOffColor(Qt::black);
        display.setGlow(glow);
        display.setSource(QUrl::fromLocalFile(path));
        window.show();
        if (!QTest::qWaitForWindowExposed(&window))
            return QImage();
        return window.grabWindow().convertToFormat(QImage::Format_RGB32);
    };
    const QImage without = grab(0);
    const QImage with = grab(1);
    QCOMPARE(QColor(without.pixel(1, 10)), QColor(Qt::black));
    QVERIFY(qRed(with.pixel(1, 10)) > 0);
    QCOMPARE(QColor(with.pixel(30, 10)), QColor(Qt::red));
}

void TstDotMatrixDisplay::scrollingTextUploadsOnlyOnSteps()
{
    QQuickWindow window;
    window.resize(64, 16);
    DotMatrixDisplay display;
    display.setParentItem(window.contentItem());
    display.setSize(QSizeF(64, 16));
    display.setDotDensity(2);
    display.setPlaying(false);
    window.show();
    QVERIFY(QTest::qWaitForWindowExposed(&window));
    display.showText(QStringLiteral("HELLO"),
                     { { "font", "5x7" }, { "scroll", "left" }, { "speed", 20 }, { "loop", 0 } });
    window.grabWindow();
    const int before = display.textureUploads();

    display.advance(10);
    window.grabWindow();
    QCOMPARE(display.textureUploads(), before);

    display.advance(50);
    window.grabWindow();
    QCOMPARE(display.textureUploads(), before + 1);
}

void TstDotMatrixDisplay::eventsReturnToBackground()
{
    const QString bg = writeFile(m_dir, "bg.dmd", "dmd 1\nname score\nsize 2x1\nframe\n.R\nend\n");
    const QString boom = writeFile(m_dir, "boom.dmd", "dmd 1\nname boom\nsize 2x1\nduration 300\nframe\nR.\nend\n");
    DotMatrixDisplay display;
    display.setPlaying(false);
    QSignalSpy started(&display, &DotMatrixDisplay::sceneStarted);
    QSignalSpy finished(&display, &DotMatrixDisplay::sceneFinished);
    display.setBackground(QUrl::fromLocalFile(bg).toString());
    QCOMPARE(display.sceneName(), QString("score"));
    QCOMPARE(started.count(), 0);

    display.show(boom, { { "priority", 5 } });
    QCOMPARE(display.sceneName(), QString("boom"));
    QCOMPARE(started.count(), 1);
    QCOMPARE(started.first().first().toString(), QString("boom"));

    display.advance(299);
    QCOMPARE(finished.count(), 0);
    display.advance(1);
    QCOMPARE(finished.count(), 1);
    QCOMPARE(finished.first().first().toString(), QString("boom"));
    QCOMPARE(display.sceneName(), QString("score"));

    display.enqueue(boom);
    display.enqueue(boom, { { "loops", 2 } });
    display.advance(300);
    QCOMPARE(display.sceneName(), QString("boom"));
    display.advance(600);
    QCOMPARE(display.sceneName(), QString("score"));
    QCOMPARE(finished.count(), 3);

    display.show(boom);
    display.clear();
    QCOMPARE(display.sceneName(), QString("score"));
}

void TstDotMatrixDisplay::showTextBuildsScene()
{
    DotMatrixDisplay display;
    display.setPlaying(false);
    QSignalSpy errors(&display, &DotMatrixDisplay::parseError);
    display.showText(QStringLiteral("SAY \"HI\" \\ now"),
                     { { "font", "3x5" }, { "color", "#ffaa00" }, { "duration", 100 }, { "name", "msg" } });
    QCOMPARE(errors.count(), 0);
    QCOMPARE(display.sceneName(), QString("msg"));
    display.advance(100);
    QCOMPARE(display.sceneName(), QString());

    display.showText(QStringLiteral("X"), { { "font", "nonexistent" } });
    QVERIFY(errors.count() >= 1);
    QCOMPARE(display.sceneName(), QString());
}

void TstDotMatrixDisplay::pauseStopsClock()
{
    const QString path = writeFile(m_dir, "short.dmd", "dmd 1\nsize 2x1\nduration 60\nframe\nR.\nend\n");
    DotMatrixDisplay display;
    QQuickWindow window;
    display.setParentItem(window.contentItem());
    display.setSize(QSizeF(16, 8));
    display.setPlaying(false);
    display.show(path);
    QTest::qWait(150);
    QCOMPARE(display.sceneName(), QString("short"));
    display.setPlaying(true);
    QTest::qWait(10);
    QCOMPARE(display.sceneName(), QString("short"));
}

void TstDotMatrixDisplay::realClockEndsScene()
{
    const QString path = writeFile(m_dir, "real.dmd", "dmd 1\nsize 2x1\nduration 60\nframe\nR.\nend\n");
    QQuickWindow window;
    window.resize(16, 8);
    DotMatrixDisplay display;
    display.setParentItem(window.contentItem());
    display.setSize(QSizeF(16, 8));
    window.show();
    QVERIFY(QTest::qWaitForWindowExposed(&window));
    QSignalSpy finished(&display, &DotMatrixDisplay::sceneFinished);
    display.show(path);
    QCOMPARE(display.sceneName(), QString("real"));
    QTRY_COMPARE_WITH_TIMEOUT(finished.count(), 1, 2000);
    QCOMPARE(display.sceneName(), QString());
}

int main(int argc, char **argv)
{
    QQuickWindow::setGraphicsApi(QSGRendererInterface::Software);
    QGuiApplication app(argc, argv);
    TstDotMatrixDisplay test;
    return QTest::qExec(&test, argc, argv);
}

#include "tst_dotmatrixdisplay.moc"

#include <QtTest>

#include <dmdrenderer.h>

namespace {

const QRgb offRgb = 0xff1a0d00;

DmdDocument parse(const QByteArray &text)
{
    const DmdDocument doc = DmdDocument::parse(QString::fromUtf8(text), QStringLiteral("scene.dmd"));
    if (!doc.isValid()) {
        for (const DmdMessage &m : doc.messages())
            qWarning("%s", qPrintable(m.toString()));
    }
    return doc;
}

DmdRenderOptions options(int w, int h)
{
    DmdRenderOptions o;
    o.panel = QSize(w, h);
    return o;
}

QStringList dump(const QImage &img)
{
    QStringList rows;
    for (int y = 0; y < img.height(); ++y) {
        QString row;
        for (int x = 0; x < img.width(); ++x) {
            switch (img.pixel(x, y)) {
            case offRgb: row += '.'; break;
            case 0xffffffff: row += '#'; break;
            case 0xff808080: row += '+'; break;
            case 0xff404040: row += '-'; break;
            case 0xffff0000: row += 'R'; break;
            case 0xff00ff00: row += 'G'; break;
            case 0xff0000ff: row += 'B'; break;
            default: row += '?'; break;
            }
        }
        rows << row;
    }
    return rows;
}

}

class TstDmdRenderer : public QObject
{
    Q_OBJECT

private slots:
    void paletteColours();
    void tint();
    void transparencyAndLayers();
    void translucentColour();
    void fillModes();
    void canvasLargerThanPanel();
    void brightness();
    void frameTimeline();
    void staticTextAlignment();
    void scrollLeft();
    void scrollRightUpDown();
    void scrollLoops();
    void blinkAndWindow();
    void variables();
    void deterministic();
    void msUntilChange();
};

void TstDmdRenderer::msUntilChange()
{
    const auto still = parse("dmd 1\ntext \"HI\" font=3x5\n");
    QCOMPARE(DmdRenderer::msUntilChange(still, 0), qint64(-1));
    QCOMPARE(DmdRenderer::msUntilChange(still, 5000), qint64(-1));

    const auto frames = parse("dmd 1\nsize 1x1\nframe ms=100\n#\nend\nframe ms=300\n.\nend\n");
    QCOMPARE(DmdRenderer::msUntilChange(frames, 0), qint64(100));
    QCOMPARE(DmdRenderer::msUntilChange(frames, 150), qint64(250));
    QCOMPARE(DmdRenderer::msUntilChange(frames, 450), qint64(50));

    const auto blink = parse("dmd 1\ntext \"HI\" font=3x5 blink=250\n");
    QCOMPARE(DmdRenderer::msUntilChange(blink, 0), qint64(250));
    QCOMPARE(DmdRenderer::msUntilChange(blink, 300), qint64(200));

    const auto scroll = parse("dmd 1\ntext \"HI\" font=3x5 scroll=left speed=40\n");
    QCOMPARE(DmdRenderer::msUntilChange(scroll, 0), qint64(25));
    QCOMPARE(DmdRenderer::msUntilChange(scroll, 30), qint64(20));

    const auto window = parse("dmd 1\ntext \"HI\" font=3x5 from=500 to=800\n");
    QCOMPARE(DmdRenderer::msUntilChange(window, 0), qint64(500));
    QCOMPARE(DmdRenderer::msUntilChange(window, 600), qint64(200));
    QCOMPARE(DmdRenderer::msUntilChange(window, 900), qint64(-1));
}

void TstDmdRenderer::paletteColours()
{
    const auto doc = parse(
        "dmd 1\nsize 7x1\nframe\n#+-.RGB\nend\n");
    QCOMPARE(dump(DmdRenderer::render(doc, 0, options(7, 1))), QStringList{ "#+-.RGB" });
}

void TstDmdRenderer::tint()
{
    const auto doc = parse("dmd 1\nsize 5x1\nframe\n#+-WK\nend\n");
    DmdRenderOptions o = options(5, 1);
    o.tint = QColor(0xff, 0x88, 0x00);
    const QImage img = DmdRenderer::render(doc, 0, o);
    QCOMPARE(img.pixel(0, 0), QRgb(0xffff8800));
    QCOMPARE(img.pixel(1, 0), QRgb(0xff804400));
    QCOMPARE(img.pixel(2, 0), QRgb(0xff402200));
    QCOMPARE(img.pixel(3, 0), QRgb(0xffff8800));
    QCOMPARE(img.pixel(4, 0), QRgb(0xff000000));

    o.tint = Qt::transparent;
    QCOMPARE(DmdRenderer::render(doc, 0, o).pixel(0, 0), QRgb(0xffffffff));
}

void TstDmdRenderer::transparencyAndLayers()
{
    const auto doc = parse(
        "dmd 1\n"
        "size 3x3\n"
        "text \"I\" font=3x5 x=0 y=-1 color=R\n"
        "frame\n"
        "_._\n"
        "___\n"
        "..G\n"
        "end\n");
    QVERIFY(doc.isValid());
    QCOMPARE(dump(DmdRenderer::render(doc, 0, options(3, 3))), (QStringList{
        "...",
        ".R.",
        "..G" }));
}

void TstDmdRenderer::translucentColour()
{
    const auto doc = parse(
        "dmd 1\nsize 2x1\n"
        "palette\n  X #80ffffff\nend\n"
        "frame\nX#\nend\n");
    DmdRenderOptions o = options(2, 1);
    o.offColor = Qt::black;
    const QImage img = DmdRenderer::render(doc, 0, o);
    QCOMPARE(img.pixel(0, 0), QRgb(0xff808080));
    QCOMPARE(img.pixel(1, 0), QRgb(0xffffffff));
}

void TstDmdRenderer::fillModes()
{
    const auto doc = parse("dmd 1\nsize 2x2\nframe\n#R\nG#\nend\n");
    DmdRenderOptions o = options(6, 4);

    o.fillMode = DmdFillMode::Center;
    QCOMPARE(dump(DmdRenderer::render(doc, 0, o)), (QStringList{
        "......", "..#R..", "..G#..", "......" }));

    o.fillMode = DmdFillMode::Fit;
    QCOMPARE(dump(DmdRenderer::render(doc, 0, o)), (QStringList{
        ".##RR.", ".##RR.", ".GG##.", ".GG##." }));

    o.fillMode = DmdFillMode::Stretch;
    QCOMPARE(dump(DmdRenderer::render(doc, 0, o)), (QStringList{
        "###RRR", "###RRR", "GGG###", "GGG###" }));

    o.fillMode = DmdFillMode::Tile;
    QCOMPARE(dump(DmdRenderer::render(doc, 0, o)), (QStringList{
        "#R#R#R", "G#G#G#", "#R#R#R", "G#G#G#" }));
}

void TstDmdRenderer::canvasLargerThanPanel()
{
    const auto doc = parse("dmd 1\nsize 4x2\nframe\n#RGB\nBGR#\nend\n");
    DmdRenderOptions o = options(2, 2);
    QCOMPARE(dump(DmdRenderer::render(doc, 0, o)), (QStringList{ "RG", "GR" }));
    o.fillMode = DmdFillMode::Fit;
    QCOMPARE(dump(DmdRenderer::render(doc, 0, o)), (QStringList{ "RG", "GR" }));
}

void TstDmdRenderer::brightness()
{
    const auto doc = parse("dmd 1\nsize 2x1\nframe\n#.\nend\n");
    DmdRenderOptions o = options(2, 1);
    o.offColor = Qt::black;
    o.brightness = 0.5;
    QImage img = DmdRenderer::render(doc, 0, o);
    QCOMPARE(img.pixel(0, 0), QRgb(0xff808080));
    QCOMPARE(img.pixel(1, 0), QRgb(0xff000000));
    o.brightness = 0.0;
    QCOMPARE(DmdRenderer::render(doc, 0, o).pixel(0, 0), QRgb(0xff000000));
    o.brightness = 7;
    QCOMPARE(DmdRenderer::render(doc, 0, o).pixel(0, 0), QRgb(0xffffffff));

    o.offColor = QColor(0x20, 0x20, 0x20);
    o.brightness = 0.0;
    QCOMPARE(DmdRenderer::render(doc, 0, o).pixel(0, 0), QRgb(0xff202020));
}

void TstDmdRenderer::frameTimeline()
{
    const auto doc = parse(
        "dmd 1\nsize 1x1\nfps 10\n"
        "frame\nR\nend\nframe ms=200\nG\nend\nframe\nB\nend\n");
    QCOMPARE(doc.imageLengthMs(), 400);
    const int expected[][2] = { { 0, 0 }, { 99, 0 }, { 100, 1 }, { 299, 1 }, { 300, 2 }, { 399, 2 },
                                { 400, 0 }, { 750, 2 }, { -1, 2 }, { -101, 1 } };
    for (const auto &e : expected)
        QCOMPARE(DmdRenderer::frameIndexAt(doc, e[0]), e[1]);
    QCOMPARE(dump(DmdRenderer::render(doc, 150, options(1, 1))), QStringList{ "G" });
    QCOMPARE(DmdRenderer::frameIndexAt(parse("dmd 1\n"), 0), -1);
}

void TstDmdRenderer::staticTextAlignment()
{
    auto render = [](const char *args) {
        const auto doc = parse(QByteArray("dmd 1\ntext \"I\" font=3x5 color=# ") + args + "\n");
        return dump(DmdRenderer::render(doc, 0, options(7, 7)));
    };

    QCOMPARE(render(""), (QStringList{ ".......", "..###..", "...#...", "...#...", "...#...", "..###..", "......." }));
    QCOMPARE(render("x=left y=top"), (QStringList{ "###....", ".#.....", ".#.....", ".#.....", "###....", ".......", "......." }));
    QCOMPARE(render("x=right y=bottom"), (QStringList{ ".......", ".......", "....###", ".....#.", ".....#.", ".....#.", "....###" }));
    QCOMPARE(render("x=1 y=0"), (QStringList{ ".###...", "..#....", "..#....", "..#....", ".###...", ".......", "......." }));
    QCOMPARE(render("x=-1 y=0"), (QStringList{ "##.....", "#......", "#......", "#......", "##.....", ".......", "......." }));
}

namespace {

QList<int> litColumns(const QImage &img)
{
    QList<int> cols;
    for (int x = 0; x < img.width(); ++x) {
        for (int y = 0; y < img.height(); ++y) {
            if (img.pixel(x, y) != offRgb) {
                cols << x;
                break;
            }
        }
    }
    return cols;
}

QList<int> litRows(const QImage &img)
{
    QList<int> rows;
    for (int y = 0; y < img.height(); ++y) {
        for (int x = 0; x < img.width(); ++x) {
            if (img.pixel(x, y) != offRgb) {
                rows << y;
                break;
            }
        }
    }
    return rows;
}

QImage renderAt(const DmdDocument &doc, qint64 t, int w, int h)
{
    return DmdRenderer::render(doc, t, options(w, h));
}

}

void TstDmdRenderer::scrollLeft()
{
    const auto doc = parse("dmd 1\ntext \"I\" font=3x5 color=# scroll=left speed=10 y=top\n");
    QVERIFY(doc.isValid());
    QCOMPARE(litColumns(renderAt(doc, 0, 10, 5)), QList<int>());
    QCOMPARE(litColumns(renderAt(doc, 99, 10, 5)), QList<int>());
    QCOMPARE(litColumns(renderAt(doc, 100, 10, 5)), (QList<int>{ 9 }));
    QCOMPARE(litColumns(renderAt(doc, 300, 10, 5)), (QList<int>{ 7, 8, 9 }));
    QCOMPARE(litColumns(renderAt(doc, 1000, 10, 5)), (QList<int>{ 0, 1, 2 }));
    QCOMPARE(litColumns(renderAt(doc, 1200, 10, 5)), (QList<int>{ 0 }));
    QCOMPARE(litColumns(renderAt(doc, 1300, 10, 5)), QList<int>());
    QCOMPARE(litColumns(renderAt(doc, 9000, 10, 5)), QList<int>());

    QCOMPARE(renderAt(doc, 100, 10, 5), renderAt(doc, 199, 10, 5));
}

void TstDmdRenderer::scrollRightUpDown()
{
    auto doc = parse("dmd 1\ntext \"I\" font=3x5 color=# scroll=right speed=10 y=top\n");
    QCOMPARE(litColumns(renderAt(doc, 0, 10, 5)), QList<int>());
    QCOMPARE(litColumns(renderAt(doc, 100, 10, 5)), (QList<int>{ 0 }));
    QCOMPARE(litColumns(renderAt(doc, 500, 10, 5)), (QList<int>{ 2, 3, 4 }));
    QCOMPARE(litColumns(renderAt(doc, 1300, 10, 5)), QList<int>());

    doc = parse("dmd 1\ntext \"I\" font=3x5 color=# scroll=up speed=10 x=left\n");
    QCOMPARE(litRows(renderAt(doc, 0, 3, 7)), QList<int>());
    QCOMPARE(litRows(renderAt(doc, 200, 3, 7)), (QList<int>{ 5, 6 }));
    QCOMPARE(litRows(renderAt(doc, 700, 3, 7)), (QList<int>{ 0, 1, 2, 3, 4 }));
    QCOMPARE(litRows(renderAt(doc, 1100, 3, 7)), (QList<int>{ 0 }));
    QCOMPARE(litRows(renderAt(doc, 1200, 3, 7)), QList<int>());

    doc = parse("dmd 1\ntext \"I\" font=3x5 color=# scroll=down speed=10 x=left\n");
    QCOMPARE(litRows(renderAt(doc, 0, 3, 7)), QList<int>());
    QCOMPARE(litRows(renderAt(doc, 200, 3, 7)), (QList<int>{ 0, 1 }));
    QCOMPARE(litRows(renderAt(doc, 1200, 3, 7)), QList<int>());
}

void TstDmdRenderer::scrollLoops()
{
    auto doc = parse("dmd 1\ntext \"I\" font=3x5 color=# scroll=left speed=10 y=top loop=2\n");
    QCOMPARE(litColumns(renderAt(doc, 1300, 10, 5)), QList<int>());
    QCOMPARE(litColumns(renderAt(doc, 1400, 10, 5)), (QList<int>{ 9 }));
    QCOMPARE(litColumns(renderAt(doc, 2600, 10, 5)), QList<int>());
    QCOMPARE(litColumns(renderAt(doc, 3900, 10, 5)), QList<int>());

    doc = parse("dmd 1\ntext \"I\" font=3x5 color=# scroll=left speed=10 y=top loop=0\n");
    QCOMPARE(litColumns(renderAt(doc, 1400, 10, 5)), (QList<int>{ 9 }));
    QCOMPARE(litColumns(renderAt(doc, 13 * 100 * 1000 + 100, 10, 5)), (QList<int>{ 9 }));

    doc = parse("dmd 1\ntext \"I\" font=3x5 color=# scroll=left speed=10 y=top loop=0 gap=2\n");
    QCOMPARE(litColumns(renderAt(doc, 600, 10, 5)), (QList<int>{ 4, 5, 6, 9 }));
}

void TstDmdRenderer::blinkAndWindow()
{
    const auto blink = parse("dmd 1\ntext \"I\" font=3x5 color=# blink=300 y=top x=left\n");
    QCOMPARE(litColumns(renderAt(blink, 0, 3, 5)).size(), 3);
    QCOMPARE(litColumns(renderAt(blink, 299, 3, 5)).size(), 3);
    QCOMPARE(litColumns(renderAt(blink, 300, 3, 5)).size(), 0);
    QCOMPARE(litColumns(renderAt(blink, 599, 3, 5)).size(), 0);
    QCOMPARE(litColumns(renderAt(blink, 600, 3, 5)).size(), 3);

    const auto window = parse("dmd 1\ntext \"I\" font=3x5 color=# from=1000 to=2000 blink=300 y=top x=left\n");
    QCOMPARE(litColumns(renderAt(window, 999, 3, 5)).size(), 0);
    QCOMPARE(litColumns(renderAt(window, 1000, 3, 5)).size(), 3);
    QCOMPARE(litColumns(renderAt(window, 1300, 3, 5)).size(), 0);
    QCOMPARE(litColumns(renderAt(window, 1600, 3, 5)).size(), 3);
    QCOMPARE(litColumns(renderAt(window, 2000, 3, 5)).size(), 0);
    QCOMPARE(litColumns(renderAt(window, 2300, 3, 5)).size(), 0);
}

void TstDmdRenderer::variables()
{
    QHash<QString, QString> v{ { "score", "1,200" }, { "ball", "2" } };
    QCOMPARE(DmdRenderer::substitute("S {score} B{ball}", v), QStringLiteral("S 1,200 B2"));
    QCOMPARE(DmdRenderer::substitute("{nope} {score}", v), QStringLiteral("{nope} 1,200"));
    QCOMPARE(DmdRenderer::substitute("no variables", v), QStringLiteral("no variables"));
    QCOMPARE(DmdRenderer::substitute("{score}", {}), QStringLiteral("{score}"));

    const auto doc = parse("dmd 1\ntext \"{n}\" font=3x5 color=# x=left y=top\n");
    DmdRenderOptions o = options(3, 5);
    o.variables.insert("n", "1");
    const QImage one = DmdRenderer::render(doc, 0, o);
    o.variables.insert("n", "7");
    const QImage seven = DmdRenderer::render(doc, 0, o);
    QCOMPARE(dump(one), (QStringList{ ".#.", "##.", ".#.", ".#.", "###" }));
    QCOMPARE(dump(seven), (QStringList{ "###", "..#", ".#.", ".#.", ".#." }));
}

void TstDmdRenderer::deterministic()
{
    const auto doc = parse(
        "dmd 1\nsize 8x5\nframe\n#.#.#.#.\nend\n"
        "text \"AB\" font=3x5 scroll=left speed=17 loop=0\n");
    for (qint64 t : { 0, 333, 1234, 98765 })
        QCOMPARE(renderAt(doc, t, 8, 5), renderAt(doc, t, 8, 5));
}

QTEST_APPLESS_MAIN(TstDmdRenderer)

#include "tst_dmdrenderer.moc"

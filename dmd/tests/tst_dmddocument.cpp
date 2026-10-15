#include <QtTest>

#include <dmddocument.h>

namespace {

DmdDocument parse(const QByteArray &text, const QHash<QString, QString> &files = {})
{
    DmdSourceLoader loader = [files](const QString &path, QString *out, QString *error) {
        const auto it = files.constFind(path);
        if (it == files.constEnd()) {
            *error = QStringLiteral("no such file '%1'").arg(path);
            return false;
        }
        *out = it.value();
        return true;
    };
    return DmdDocument::parse(QString::fromUtf8(text), QStringLiteral("scene.dmd"), loader);
}

QStringList dump(const DmdDocument &doc)
{
    QStringList out;
    for (const DmdMessage &m : doc.messages()) {
        out << QStringLiteral("%1 %2").arg(m.severity == DmdMessage::Error ? "error" : "warning", m.toString());
    }
    return out;
}

}

class TstDmdDocument : public QObject
{
    Q_OBJECT

private slots:
    void minimalScene();
    void specPacman();
    void specJackpot();
    void emptyFile();
    void headerRules();
    void commentsAndWhitespace();
    void rowAndFrameShape();
    void unknownPaletteChar();
    void paletteDefaultsAndOverrides();
    void paletteErrors();
    void unknownCommandAndStrayEnd();
    void frameNeedsSize();
    void missingEnd();
    void sizeLimits();
    void fpsAndTiming();
    void repeatAndShift();
    void frameLimit();
    void includeFiles();
    void includeProblems();
    void textLayers();
    void textErrors();
    void fontFile();
    void fontErrors();
    void loadMissingFile();
};

void TstDmdDocument::minimalScene()
{
    const auto doc = parse(
        "dmd 1\n"
        "size 4x2\n"
        "frame\n"
        "#..#\n"
        "+__-\n"
        "end\n");
    QVERIFY2(doc.isValid(), qPrintable(dump(doc).join('\n')));
    QCOMPARE(doc.messages().size(), 0);
    QCOMPARE(doc.version, 1);
    QCOMPARE(doc.size, QSize(4, 2));
    QCOMPARE(doc.frames.size(), 1);
    QCOMPARE(doc.layers.size(), 1);
    QCOMPARE(doc.layers.first().kind, DmdLayer::Image);

    const DmdFrame &f = doc.frames.first();
    QCOMPARE(f.width, 4);
    QCOMPARE(f.height, 2);
    QCOMPARE(f.cells.size(), 8);
    QCOMPARE(doc.entries[uchar(f.cells[1])].kind, DmdPaletteEntry::Off);
    QCOMPARE(doc.entries[uchar(f.cells[5])].kind, DmdPaletteEntry::None);
    QCOMPARE(doc.entries[uchar(f.cells[0])].kind, DmdPaletteEntry::Base);
    QCOMPARE(doc.entries[uchar(f.cells[0])].percent, 100);
    QCOMPARE(doc.entries[uchar(f.cells[4])].percent, 50);
    QCOMPARE(doc.entries[uchar(f.cells[7])].percent, 25);
}

void TstDmdDocument::specPacman()
{
    const auto doc = parse(
        "dmd 1                      // nagłówek z wersją formatu\n"
        "name pacman                // opcjonalna nazwa\n"
        "size 16x16\n"
        "fps 8\n"
        "loop 0\n"
        "\n"
        "palette\n"
        "  . off\n"
        "  _ none\n"
        "  Y #ffd800\n"
        "  W #ffffff\n"
        "  K #000000\n"
        "end\n"
        "\n"
        "frame\n"
        ".....YYYYYY.....\n"
        "...YYYYYYYYYY...\n"
        "..YYYYYYYYYYYY..\n"
        ".YYYYYYKYYYYYY..\n"
        ".YYYYYYYYYYY....\n"
        "YYYYYYYYYY......\n"
        "YYYYYYYY........\n"
        "YYYYYYYYYY......\n"
        ".YYYYYYYYYYY....\n"
        ".YYYYYYYYYYYYY..\n"
        "..YYYYYYYYYYYY..\n"
        "...YYYYYYYYYY...\n"
        ".....YYYYYY.....\n"
        "................\n"
        "................\n"
        "................\n"
        "end\n");
    QVERIFY2(doc.isValid(), qPrintable(dump(doc).join('\n')));
    QCOMPARE(doc.messages().size(), 0);
    QCOMPARE(doc.name, QStringLiteral("pacman"));
    QCOMPARE(doc.fps, 8);
    QCOMPARE(doc.loop, 0);
    QCOMPARE(doc.frames.size(), 1);
    QCOMPARE(doc.frameDurationMs(doc.frames.first()), 125);
    const DmdPaletteEntry eye = doc.entries[uchar(doc.frames.first().cells[3 * 16 + 7])];
    QCOMPARE(eye.kind, DmdPaletteEntry::Color);
    QCOMPARE(eye.color, QRgb(0xff000000));
}

void TstDmdDocument::specJackpot()
{
    const auto doc = parse(
        "dmd 1\n"
        "name jackpot\n"
        "size 128x32\n"
        "fps 12\n"
        "loop 3\n"
        "\n"
        "palette\n"
        "  . off\n"
        "  # #ff8800\n"
        "  + #804400\n"
        "end\n"
        "\n"
        "// gwiazdka migająca w lewym rogu\n"
        "frame x=2 y=8\n"
        "..#..\n"
        ".###.\n"
        "#####\n"
        ".###.\n"
        "..#..\n"
        "end\n"
        "frame x=2 y=8\n"
        ".....\n"
        "..+..\n"
        ".+++.\n"
        "..+..\n"
        ".....\n"
        "end\n"
        "\n"
        "text \"JACKPOT\" font=8x8 color=# x=center y=4 blink=300\n"
        "text \"SCORE {score}\" font=3x5 color=+ y=bottom scroll=left speed=40 from=1000\n");
    QVERIFY2(doc.isValid(), qPrintable(dump(doc).join('\n')));
    QCOMPARE(dump(doc), QStringList());

    QCOMPARE(doc.size, QSize(128, 32));
    QCOMPARE(doc.loop, 3);
    QCOMPARE(doc.frames.size(), 2);
    QCOMPARE(doc.frames[0].width, 5);
    QCOMPARE(doc.frames[0].height, 5);
    QCOMPARE(doc.frames[0].x, 2);
    QCOMPARE(doc.frames[0].y, 8);

    QCOMPARE(doc.layers.size(), 3);
    QCOMPARE(doc.layers[0].kind, DmdLayer::Image);
    QCOMPARE(doc.layers[1].kind, DmdLayer::Text);
    QCOMPARE(doc.layers[2].kind, DmdLayer::Text);

    QCOMPARE(doc.texts.size(), 2);
    const DmdTextLayer &a = doc.texts[0];
    QCOMPARE(a.text, QStringLiteral("JACKPOT"));
    QCOMPARE(a.font, QStringLiteral("8x8"));
    QCOMPARE(a.x.kind, DmdCoord::Center);
    QCOMPARE(a.y.kind, DmdCoord::Number);
    QCOMPARE(a.y.value, 4);
    QCOMPARE(a.blinkMs, 300);
    QCOMPARE(doc.entries[a.color].kind, DmdPaletteEntry::Color);
    QCOMPARE(doc.entries[a.color].color, QRgb(0xffff8800));

    const DmdTextLayer &b = doc.texts[1];
    QCOMPARE(b.text, QStringLiteral("SCORE {score}"));
    QCOMPARE(b.scroll, DmdTextLayer::Left);
    QCOMPARE(b.speed, 40);
    QCOMPARE(b.fromMs, 1000);
    QCOMPARE(b.y.kind, DmdCoord::End);
    QCOMPARE(doc.entries[b.color].color, QRgb(0xff804400));
}

void TstDmdDocument::emptyFile()
{
    const auto doc = parse("");
    QCOMPARE(dump(doc), QStringList{ "error line 1: empty file: the first line must be 'dmd 1'" });
    QVERIFY(!doc.isValid());
}

void TstDmdDocument::headerRules()
{
    QVERIFY(parse("// scene\n\n# more\ndmd 1\nsize 1x1\nframe\n#\nend\n").isValid());

    auto doc = parse("size 4x4\ndmd 1\n");
    QCOMPARE(dump(doc), QStringList{ "error line 1: the first line must be 'dmd 1'" });

    doc = parse("dmd 2\n");
    QCOMPARE(dump(doc), QStringList{ "error line 1: unsupported format version '2', expected 'dmd 1'" });

    doc = parse("dmd 1\ndmd 1\n");
    QCOMPARE(dump(doc), QStringList{ "error line 2: duplicate 'dmd' header" });
}

void TstDmdDocument::commentsAndWhitespace()
{
    const auto doc = parse(
        "dmd 1\r\n"
        "# whole-line comment in column 0\r\n"
        "name   spaced name   // trailing comment\r\n"
        "size 3x2   // size comment\r\n"
        "palette\r\n"
        "# #123456\r\n"
        "  / #654321   // slash\r\n"
        "end\r\n"
        "frame\r\n"
        "  #//  \r\n"
        "\r\n"
        "  /#/\r\n"
        "end\r\n");
    QVERIFY2(doc.isValid(), qPrintable(dump(doc).join('\n')));
    QCOMPARE(dump(doc), QStringList());
    QCOMPARE(doc.name, QStringLiteral("spaced name"));
    const DmdFrame &f = doc.frames.first();
    QCOMPARE(doc.entries[uchar(f.cells[0])].color, QRgb(0xff123456));
    QCOMPARE(doc.entries[uchar(f.cells[1])].color, QRgb(0xff654321));
    QCOMPARE(doc.entries[uchar(f.cells[3])].color, QRgb(0xff654321));
}

void TstDmdDocument::rowAndFrameShape()
{
    auto doc = parse(
        "dmd 1\n"
        "size 4x3\n"
        "frame\n"
        "####\n"
        "###\n"
        "#####\n"
        "end\n");
    QVERIFY(doc.isValid());
    QCOMPARE(dump(doc), (QStringList{
        "warning line 5: row has 3 dots, expected 4 (padded with '_')",
        "warning line 6: row has 5 dots, expected 4 (extra dots ignored)" }));
    const DmdFrame &f = doc.frames.first();
    QCOMPARE(f.cells.size(), 12);
    QCOMPARE(doc.entries[uchar(f.cells[4 + 3])].kind, DmdPaletteEntry::None);
    QCOMPARE(doc.entries[uchar(f.cells[8 + 3])].kind, DmdPaletteEntry::Base);

    doc = parse("dmd 1\nsize 2x3\nframe\n##\n##\nend\n");
    QCOMPARE(dump(doc), QStringList{ "warning line 6: frame has 2 rows, expected 3 (padded with '_')" });
    QCOMPARE(doc.entries[uchar(doc.frames.first().cells[4])].kind, DmdPaletteEntry::None);

    doc = parse("dmd 1\nsize 2x1\nframe\n##\n##\nend\n");
    QCOMPARE(dump(doc), QStringList{ "warning line 5: frame has 2 rows, expected 1 (extra rows ignored)" });
    QCOMPARE(doc.frames.first().cells.size(), 2);
}

void TstDmdDocument::unknownPaletteChar()
{
    const auto doc = parse(
        "dmd 1\n"
        "size 4x2\n"
        "frame\n"
        "#.q#\n"
        "#.#.\n"
        "end\n");
    QVERIFY(!doc.isValid());
    QCOMPARE(dump(doc), QStringList{ "error line 4: unknown palette character 'q' at column 3" });

    const auto spaced = parse("dmd 1\nsize 3x1\nframe\n# #\nend\n");
    QCOMPARE(dump(spaced), (QStringList{
        "error line 4: unknown palette character ' ' at column 2" }));
}

void TstDmdDocument::paletteDefaultsAndOverrides()
{
    auto doc = parse("dmd 1\nsize 9x1\nframe\nRGBYOWCMK\nend\n");
    QVERIFY2(doc.isValid(), qPrintable(dump(doc).join('\n')));
    const QRgb expect[] = { 0xffff0000, 0xff00ff00, 0xff0000ff, 0xffffd800, 0xffff8800,
                            0xffffffff, 0xff00ffff, 0xffff00ff, 0xff000000 };
    for (int i = 0; i < 9; ++i) {
        const DmdPaletteEntry e = doc.entries[uchar(doc.frames.first().cells[i])];
        QCOMPARE(e.kind, DmdPaletteEntry::Color);
        QCOMPARE(e.color, expect[i]);
    }

    doc = parse(
        "dmd 1\nsize 3x1\n"
        "palette\n"
        "  X #aa112233\n"
        "  R blue\n"
        "  o off\n"
        "end\n"
        "frame\nXRo\nend\n");
    QVERIFY2(doc.isValid(), qPrintable(dump(doc).join('\n')));
    const auto &cells = doc.frames.first().cells;
    QCOMPARE(doc.entries[uchar(cells[0])].color, QRgb(0xaa112233));
    QCOMPARE(doc.entries[uchar(cells[1])].color, QRgb(0xff0000ff));
    QCOMPARE(doc.entries[uchar(cells[2])].kind, DmdPaletteEntry::Off);
    QCOMPARE(int(cells[2]), int(DmdDocument::offIndex));

    doc = parse("dmd 1\nsize 1x1\nframe\n#\nend\npalette\n  # red\nend\n");
    QCOMPARE(dump(doc), QStringList{ "warning line 6: palette after frames only applies to what follows it" });
}

void TstDmdDocument::paletteErrors()
{
    const auto doc = parse(
        "dmd 1\n"
        "size 1x1\n"
        "palette\n"
        "  AB #ff0000\n"
        "  Q nocolor\n"
        "  Z\n"
        "end\n");
    QCOMPARE(dump(doc), (QStringList{
        "error line 4: palette character must be one printable character other than a space, got 'AB'",
        "error line 5: unknown colour 'nocolor'",
        "error line 6: palette entry must be '<char> <colour>', got 'Z'" }));
}

void TstDmdDocument::unknownCommandAndStrayEnd()
{
    const auto doc = parse("dmd 1\nspin 3\nend\n");
    QCOMPARE(dump(doc), (QStringList{
        "error line 2: unknown command 'spin'",
        "error line 3: 'end' without a matching 'frame', 'palette' or 'glyph'" }));
}

void TstDmdDocument::frameNeedsSize()
{
    const auto doc = parse("dmd 1\nframe\n###\nxyz\nend\n");
    QCOMPARE(dump(doc), QStringList{ "error line 2: 'frame' needs 'size' declared before it" });
}

void TstDmdDocument::missingEnd()
{
    auto doc = parse("dmd 1\nsize 2x1\nframe\n##\n");
    QCOMPARE(dump(doc), QStringList{ "error line 3: 'frame' block is missing its 'end'" });
    doc = parse("dmd 1\npalette\n  # red\n");
    QCOMPARE(dump(doc), QStringList{ "error line 2: 'palette' block is missing its 'end'" });
}

void TstDmdDocument::sizeLimits()
{
    QVERIFY(parse("dmd 1\nsize 256x128\n").isValid());
    QCOMPARE(dump(parse("dmd 1\nsize 257x128\n")),
             QStringList{ "error line 2: size 257x128 is out of range (1x1 to 256x128)" });
    QCOMPARE(dump(parse("dmd 1\nsize 16x129\n")),
             QStringList{ "error line 2: size 16x129 is out of range (1x1 to 256x128)" });
    QCOMPARE(dump(parse("dmd 1\nsize 0x4\n")),
             QStringList{ "error line 2: size 0x4 is out of range (1x1 to 256x128)" });
    QCOMPARE(dump(parse("dmd 1\nsize big\n")),
             QStringList{ "error line 2: size must look like 'size 32x16', got 'big'" });
    QCOMPARE(dump(parse("dmd 1\nsize 4x4\nsize 5x5\n")),
             QStringList{ "error line 3: size is already declared as 4x4" });
}

void TstDmdDocument::fpsAndTiming()
{
    auto doc = parse(
        "dmd 1\nsize 1x1\nfps 4\n"
        "frame\n#\nend\n"
        "frame ms=100\n.\nend\n");
    QVERIFY(doc.isValid());
    QCOMPARE(doc.frameDurationMs(doc.frames[0]), 250);
    QCOMPARE(doc.frameDurationMs(doc.frames[1]), 100);
    QCOMPARE(doc.imageLengthMs(), 350);

    doc = parse("dmd 1\nsize 1x1\nframe\n#\nend\n");
    QCOMPARE(doc.fps, 10);
    QCOMPARE(doc.loop, 1);
    QCOMPARE(doc.frameDurationMs(doc.frames[0]), 100);

    QCOMPARE(dump(parse("dmd 1\nfps 0\n")), QStringList{ "error line 2: 'fps' must be a number from 1 to 120, got '0'" });
    QCOMPARE(dump(parse("dmd 1\nloop -1\n")), QStringList{ "error line 2: 'loop' must be a number from 0 to 1000000, got '-1'" });
    QCOMPARE(dump(parse("dmd 1\nsize 1x1\nframe ms=0\n#\nend\n")),
             QStringList{ "error line 3: 'ms' must be a number from 1 to 3600000, got '0'" });
    QCOMPARE(parse("dmd 1\nduration 1500\n").durationMs, 1500);
}

void TstDmdDocument::repeatAndShift()
{
    auto doc = parse(
        "dmd 1\nsize 2x1\nfps 10\n"
        "frame ms=40\n#.\nend\n"
        "repeat 2\n"
        "repeat 1 ms=500\n"
        "shift dx=1 dy=-2 count=3\n");
    QVERIFY2(doc.isValid(), qPrintable(dump(doc).join('\n')));
    QCOMPARE(doc.frames.size(), 1 + 2 + 1 + 3);
    QCOMPARE(doc.frames[1].durationMs, 40);
    QCOMPARE(doc.frames[2].durationMs, 40);
    QCOMPARE(doc.frames[3].durationMs, 500);
    QCOMPARE(doc.frames[3].cells, doc.frames[0].cells);
    QCOMPARE(doc.frames[4].x, 1);
    QCOMPARE(doc.frames[4].y, -2);
    QCOMPARE(doc.frames[6].x, 3);
    QCOMPARE(doc.frames[6].y, -6);
    QCOMPARE(doc.frames[6].durationMs, 500);
    QCOMPARE(doc.layers.size(), 1);

    QCOMPARE(dump(parse("dmd 1\nsize 1x1\nrepeat 2\n")),
             QStringList{ "error line 3: 'repeat' needs a frame before it" });
    QCOMPARE(dump(parse("dmd 1\nsize 1x1\nshift dx=1\n")),
             QStringList{ "error line 3: 'shift' needs a frame before it" });
    QCOMPARE(dump(parse("dmd 1\nsize 1x1\nframe\n#\nend\nrepeat x\n")),
             QStringList{ "error line 6: repeat needs a count from 1 to 512, e.g. 'repeat 3'" });
    QCOMPARE(dump(parse("dmd 1\nsize 1x1\nframe\n#\nend\nshift\n")),
             QStringList{ "warning line 6: shift without dx or dy just repeats the frame" });
    QCOMPARE(dump(parse("dmd 1\nsize 1x1\nframe\n#\nend\nshift dx=1 speed=3\n")),
             QStringList{ "warning line 6: unknown argument 'speed' ignored" });
}

void TstDmdDocument::frameLimit()
{
    auto doc = parse("dmd 1\nsize 1x1\nframe\n#\nend\nrepeat 511\n");
    QVERIFY2(doc.isValid(), qPrintable(dump(doc).join('\n')));
    QCOMPARE(doc.frames.size(), 512);

    doc = parse("dmd 1\nsize 1x1\nframe\n#\nend\nrepeat 512\n");
    QCOMPARE(dump(doc), QStringList{ "error line 6: too many frames (max 512)" });
    QCOMPARE(doc.frames.size(), 512);

    doc = parse("dmd 1\nsize 1x1\nframe\n#\nend\nrepeat 511\nrepeat 3\nshift dx=1\nframe\n#\nend\n");
    QCOMPARE(doc.errorCount(), 1);
}

void TstDmdDocument::includeFiles()
{
    const QHash<QString, QString> files{
        { "sprites.dmd",
          "dmd 1\nsize 2x2\npalette\n  S #112233\nend\n"
          "frame\nS.\n.S\nend\n"
          "frame ms=70\n.S\nS.\nend\n" },
    };
    const auto doc = parse(
        "dmd 1\n"
        "size 2x2\n"
        "frame\n##\n##\nend\n"
        "include sprites.dmd\n",
        files);
    QVERIFY2(doc.isValid(), qPrintable(dump(doc).join('\n')));
    QCOMPARE(doc.frames.size(), 3);
    QCOMPARE(doc.frames[2].durationMs, 70);
    const DmdPaletteEntry e = doc.entries[uchar(doc.frames[1].cells[0])];
    QCOMPARE(e.kind, DmdPaletteEntry::Color);
    QCOMPARE(e.color, QRgb(0xff112233));
    QCOMPARE(doc.entries[uchar(doc.frames[1].cells[1])].kind, DmdPaletteEntry::Off);
    QCOMPARE(doc.layers.size(), 1);

    const auto onlyInclude = parse("dmd 1\ninclude \"sprites.dmd\"\n", files);
    QVERIFY(onlyInclude.isValid());
    QCOMPARE(onlyInclude.size, QSize(2, 2));
    QCOMPARE(onlyInclude.frames.size(), 2);
}

void TstDmdDocument::includeProblems()
{
    const QHash<QString, QString> files{
        { "bad.dmd", "dmd 1\nsize 2x1\nframe\n#?\nend\n" },
        { "loop.dmd", "dmd 1\nsize 1x1\nframe\n#\nend\ninclude loop.dmd\n" },
        { "empty.dmd", "dmd 1\nsize 1x1\n" },
    };
    auto doc = parse("dmd 1\ninclude missing.dmd\n", files);
    QCOMPARE(dump(doc), QStringList{ "error line 2: include failed: no such file 'missing.dmd'" });

    doc = parse("dmd 1\nsize 2x1\ninclude bad.dmd\n", files);
    QCOMPARE(dump(doc), QStringList{ "error line 3: in 'bad.dmd': line 4: unknown palette character '?' at column 2" });

    doc = parse("dmd 1\nsize 1x1\ninclude empty.dmd\n", files);
    QCOMPARE(dump(doc), QStringList{ "warning line 3: 'empty.dmd' has no frames to include" });

    doc = parse("dmd 1\nsize 1x1\ninclude loop.dmd\n", files);
    QVERIFY(!doc.isValid());
    QVERIFY2(dump(doc).first().contains("includes nested deeper than 4 levels"), qPrintable(dump(doc).first()));
}

void TstDmdDocument::textLayers()
{
    auto doc = parse(
        "dmd 1\n"
        "size 32x8\n"
        "text \"HI\"\n"
        "text \"A \\\"quoted\\\" \\\\ word\" font=3x5 color=Y x=right y=2 scroll=up speed=12 loop=0 blink=250 gap=7 from=100 to=900\n"
        "text \"B\" color=#ff0000 x=-3 y=bottom scroll=NONE\n"
        "text \"C\" x=left y=top color=_   // trailing comment\n");
    QVERIFY2(doc.isValid(), qPrintable(dump(doc).join('\n')));
    QCOMPARE(dump(doc), QStringList());
    QCOMPARE(doc.texts.size(), 4);
    QCOMPARE(doc.layers.size(), 4);

    const DmdTextLayer &d = doc.texts[0];
    QCOMPARE(d.font, QStringLiteral("5x7"));
    QCOMPARE(d.x.kind, DmdCoord::Center);
    QCOMPARE(d.y.kind, DmdCoord::Center);
    QCOMPARE(d.scroll, DmdTextLayer::NoScroll);
    QCOMPARE(d.speed, 30);
    QCOMPARE(d.loop, 1);
    QCOMPARE(d.toMs, -1);
    QCOMPARE(d.gap, -1);
    QCOMPARE(doc.entries[d.color].kind, DmdPaletteEntry::Base);
    QCOMPARE(d.line, 3);

    const DmdTextLayer &a = doc.texts[1];
    QCOMPARE(a.text, QStringLiteral("A \"quoted\" \\ word"));
    QCOMPARE(a.font, QStringLiteral("3x5"));
    QCOMPARE(a.x.kind, DmdCoord::End);
    QCOMPARE(a.y.value, 2);
    QCOMPARE(a.scroll, DmdTextLayer::Up);
    QCOMPARE(a.speed, 12);
    QCOMPARE(a.loop, 0);
    QCOMPARE(a.blinkMs, 250);
    QCOMPARE(a.gap, 7);
    QCOMPARE(a.fromMs, 100);
    QCOMPARE(a.toMs, 900);
    QCOMPARE(doc.entries[a.color].color, QRgb(0xffffd800));

    QCOMPARE(doc.texts[2].x.kind, DmdCoord::Number);
    QCOMPARE(doc.texts[2].x.value, -3);
    QCOMPARE(doc.entries[doc.texts[2].color].color, QRgb(0xffff0000));
    QCOMPARE(int(doc.texts[3].color), int(DmdDocument::noneIndex));
}

void TstDmdDocument::textErrors()
{
    QCOMPARE(dump(parse("dmd 1\ntext HELLO\n")),
             QStringList{ "error line 2: 'text' needs a quoted string, e.g. text \"HELLO\"" });
    QCOMPARE(dump(parse("dmd 1\ntext \"HELLO\n")),
             QStringList{ "error line 2: text is missing its closing quote" });
    QCOMPARE(dump(parse("dmd 1\ntext \"A\" scroll=sideways\n")),
             QStringList{ "error line 2: scroll must be none, left, right, up or down, got 'sideways'" });
    QCOMPARE(dump(parse("dmd 1\ntext \"A\" x=top\n")),
             QStringList{ "error line 2: 'x' must be a number, left, center or right, got 'top'" });
    QCOMPARE(dump(parse("dmd 1\ntext \"A\" y=left\n")),
             QStringList{ "error line 2: 'y' must be a number, top, center or bottom, got 'left'" });
    QCOMPARE(dump(parse("dmd 1\ntext \"A\" speed=0\n")),
             QStringList{ "error line 2: 'speed' must be a number from 1 to 100000, got '0'" });
    QCOMPARE(dump(parse("dmd 1\ntext \"A\" from=500 to=500\n")),
             QStringList{ "error line 2: 'to' (500) must be greater than 'from' (500)" });
    QCOMPARE(dump(parse("dmd 1\ntext \"A\" color=q\n")),
             QStringList{ "error line 2: unknown palette character 'q'" });
    QCOMPARE(dump(parse("dmd 1\ntext \"A\" color=notacolor\n")),
             QStringList{ "error line 2: unknown colour 'notacolor'" });
    QCOMPARE(dump(parse("dmd 1\ntext \"A\" sparkle=1\n")),
             QStringList{ "warning line 2: unknown argument 'sparkle' ignored" });
    QCOMPARE(dump(parse("dmd 1\ntext \"A\" bold\n")),
             QStringList{ "error line 2: expected key=value, got 'bold'" });
    QCOMPARE(parse("dmd 1\ntext \"A\" speed=0\n").texts.size(), 0);
}

void TstDmdDocument::fontFile()
{
    const auto doc = parse(
        "dmd 1\n"
        "font 3x3\n"
        "glyph A\n"
        ".#.\n"
        "###\n"
        "#.#\n"
        "end\n"
        "glyph space\n"
        "...\n"
        "...\n"
        "...\n"
        "end\n"
        "glyph 0x2e\n"
        "...\n"
        "...\n"
        ".#.\n"
        "end\n"
        "glyph #\n"
        "#.#\n"
        "###\n"
        "#.#\n"
        "end\n");
    QVERIFY2(doc.isValid(), qPrintable(dump(doc).join('\n')));
    QCOMPARE(dump(doc), QStringList());
    QVERIFY(doc.isFont());
    QCOMPARE(doc.fontCell, QSize(3, 3));
    QCOMPARE(doc.glyphs.size(), 4);
    const DmdGlyph a = doc.glyphs.value('A');
    QCOMPARE(a.width, 3);
    QCOMPARE(a.height, 3);
    QCOMPARE(a.bits, QByteArray("\0\1\0\1\1\1\1\0\1", 9));
    QVERIFY(doc.glyphs.contains(' '));
    QVERIFY(doc.glyphs.contains('.'));
    QVERIFY(doc.glyphs.contains('#'));
}

void TstDmdDocument::fontErrors()
{
    QCOMPARE(dump(parse("dmd 1\nglyph A\n#\nend\n")),
             QStringList{ "error line 2: 'glyph' needs 'font' declared before it" });
    QCOMPARE(dump(parse("dmd 1\nfont 2x1\nglyph AB\n#\nend\n")),
             QStringList{ "error line 3: glyph name must be one character, 'space' or 0xNN, got 'AB'" });
    QCOMPARE(dump(parse("dmd 1\nfont five\n")),
             QStringList{ "error line 2: font must look like 'font 5x7', got 'five'" });
    QCOMPARE(dump(parse("dmd 1\nfont 2x1\nglyph A\n#x\nend\n")),
             QStringList{ "error line 4: glyph rows may only use '#' and '.', got 'x' at column 2" });
    QCOMPARE(dump(parse("dmd 1\nfont 2x2\nglyph A\n##\nend\n")),
             QStringList{ "warning line 3: glyph has 1 rows, the font is 2 high" });
    QCOMPARE(dump(parse("dmd 1\nfont 1x1\nglyph A\n#\nend\nglyph A\n.\nend\n")),
             QStringList{ "warning line 6: glyph defined twice, the later one wins" });
}

void TstDmdDocument::loadMissingFile()
{
    const auto doc = DmdDocument::load(QStringLiteral("/definitely/not/here.dmd"));
    QVERIFY(!doc.isValid());
    QCOMPARE(doc.messages().size(), 1);
    QVERIFY(doc.messages().first().text.startsWith("cannot open '/definitely/not/here.dmd'"));
}

QTEST_APPLESS_MAIN(TstDmdDocument)

#include "tst_dmddocument.moc"

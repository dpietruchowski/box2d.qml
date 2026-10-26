#include <QtTest>

#include <dmdfont.h>

namespace {

QString rowOf(const DmdBitmap &b, int row)
{
    QString s;
    for (int x = 0; x < b.width; ++x)
        s += b.bits.at(row * b.width + x) ? QLatin1Char('#') : QLatin1Char('.');
    return s;
}

QStringList rowsOf(const DmdBitmap &b)
{
    QStringList out;
    for (int y = 0; y < b.height; ++y)
        out << rowOf(b, y);
    return out;
}

}

class TstDmdFont : public QObject
{
    Q_OBJECT

private slots:
    void builtInFonts_data();
    void builtInFonts();
    void glyphsAreDistinct_data();
    void glyphsAreDistinct();
    void layout();
    void unknownCharacter();
    void fontFiles();
    void fontErrors();
    void textUsesFontValidation();
    void polishLetters();
    void lowercaseNarratorFont();
    void languageLetters_data();
    void languageLetters();
    void accentFallback();
    void wrapAndPaginate();
};

void TstDmdFont::builtInFonts_data()
{
    QTest::addColumn<QString>("name");
    QTest::addColumn<int>("width");
    QTest::addColumn<int>("height");
    QTest::newRow("3x5") << "3x5" << 3 << 5;
    QTest::newRow("5x7") << "5x7" << 5 << 7;
    QTest::newRow("8x8") << "8x8" << 8 << 8;
    QTest::newRow("10x14") << "10x14" << 10 << 14;
}

void TstDmdFont::builtInFonts()
{
    QFETCH(QString, name);
    QFETCH(int, width);
    QFETCH(int, height);

    QVERIFY(DmdFont::isBuiltIn(name));
    QString error;
    const auto font = DmdFont::load(name, QString(), &error);
    QVERIFY2(font, qPrintable(error));
    QCOMPARE(font->cellWidth(), width);
    QCOMPARE(font->height(), height);

    for (uint code = 32; code <= 126; ++code) {
        QVERIFY2(font->hasGlyph(code), qPrintable(QStringLiteral("missing glyph %1").arg(code)));
        const DmdBitmap b = font->render(QString(QChar(code)));
        QCOMPARE(b.height, height);
        if (code != 32) {
            QVERIFY2(b.width >= 1 && b.width <= width, qPrintable(QStringLiteral("glyph %1 is %2 wide").arg(code).arg(b.width)));
            QVERIFY2(b.bits.contains('\1'), qPrintable(QStringLiteral("glyph %1 is blank").arg(code)));
        }
    }
    if (name == QLatin1String("5x7") || name == QLatin1String("10x14"))
        return;
    for (char c = 'a'; c <= 'z'; ++c) {
        const QString lower = QString(1, QLatin1Char(c));
        QCOMPARE(rowsOf(font->render(lower)), rowsOf(font->render(lower.toUpper())));
    }
}

void TstDmdFont::glyphsAreDistinct_data()
{
    QTest::addColumn<QString>("name");
    QTest::newRow("3x5") << "3x5";
    QTest::newRow("5x7") << "5x7";
    QTest::newRow("8x8") << "8x8";
    QTest::newRow("10x14") << "10x14";
}

void TstDmdFont::glyphsAreDistinct()
{
    QFETCH(QString, name);
    const auto font = DmdFont::load(name, QString(), nullptr);
    QVERIFY(font);
    QHash<QString, QChar> seen;
    for (uint code = 33; code <= 126; ++code) {
        const QChar c(code);
        if (c.isLower())
            continue;
        const QString key = rowsOf(font->render(QString(c))).join('/');
        QVERIFY2(!seen.contains(key),
                 qPrintable(QStringLiteral("'%1' and '%2' look the same").arg(c, seen.value(key))));
        seen.insert(key, c);
    }
}

void TstDmdFont::layout()
{
    const auto font = DmdFont::load(QStringLiteral("5x7"), QString(), nullptr);
    QVERIFY(font);

    QCOMPARE(font->textWidth(QString()), 0);
    QVERIFY(font->render(QString()).isEmpty());

    const DmdBitmap i = font->render(QStringLiteral("I"));
    QCOMPARE(i.width, 3);
    QCOMPARE(rowsOf(i), (QStringList{ "###", ".#.", ".#.", ".#.", ".#.", ".#.", "###" }));
    QCOMPARE(font->advance('I'), 4);

    QCOMPARE(font->textWidth(QStringLiteral("H")), 5);
    QCOMPARE(font->textWidth(QStringLiteral("HI")), 5 + 1 + 3);
    const DmdBitmap hi = font->render(QStringLiteral("HI"));
    QCOMPARE(hi.width, 9);
    QCOMPARE(rowOf(hi, 0), QStringLiteral("#...#.###"));
    QCOMPARE(rowOf(hi, 3), QStringLiteral("#####..#."));

    QCOMPARE(font->advance(' '), 3);
    QCOMPARE(font->textWidth(QStringLiteral("I I")), 4 + 3 + 3);
    QCOMPARE(font->textWidth(QStringLiteral("I ")), 4 + 3);
    QCOMPARE(font->textWidth(QStringLiteral(" ")), 3);
}

void TstDmdFont::unknownCharacter()
{
    const auto font = DmdFont::load(QStringLiteral("5x7"), QString(), nullptr);
    QVERIFY(font);
    for (const QString &odd : { QString(QChar(0x2603)), QString(QChar(0x4e2d)), QStringLiteral("\n") }) {
        QCOMPARE(rowsOf(font->render(odd)), rowsOf(font->render(QStringLiteral("?"))));
        QCOMPARE(font->textWidth(odd), font->textWidth(QStringLiteral("?")));
    }
}

void TstDmdFont::fontFiles()
{
    QTemporaryDir dir;
    QVERIFY(dir.isValid());
    QFile file(dir.filePath("tiny.dmd"));
    QVERIFY(file.open(QIODevice::WriteOnly));
    file.write("dmd 1\nfont 3x2\nglyph A\n#.#\n###\nend\nglyph ?\n.#.\n.#.\nend\n");
    file.close();

    QString error;
    const auto font = DmdFont::load(QStringLiteral("tiny.dmd"), dir.filePath("scene.dmd"), &error);
    QVERIFY2(font, qPrintable(error));
    QCOMPARE(font->height(), 2);
    QCOMPARE(rowsOf(font->render(QStringLiteral("A"))), (QStringList{ "#.#", "###" }));
    QCOMPARE(rowsOf(font->render(QStringLiteral("B"))), (QStringList{ "#", "#" }));
    QVERIFY(DmdFont::load(QStringLiteral("tiny.dmd"), dir.filePath("other.dmd"), &error) == font);
}

void TstDmdFont::fontErrors()
{
    QTemporaryDir dir;
    QVERIFY(dir.isValid());
    auto write = [&](const char *name, const char *text) {
        QFile f(dir.filePath(name));
        QVERIFY(f.open(QIODevice::WriteOnly));
        f.write(text);
    };
    write("scene.dmd", "dmd 1\nsize 1x1\nframe\n#\nend\n");
    write("broken.dmd", "dmd 1\nfont 2x1\nglyph A\n#?\nend\n");

    QString error;
    QVERIFY(!DmdFont::load(QStringLiteral("bogus"), QString(), &error));
    QCOMPARE(error, QStringLiteral("unknown font 'bogus' (built-in: 3x5, 5x7, 8x8, 10x14, or the path of a .dmd font file)"));

    QVERIFY(!DmdFont::load(QStringLiteral("scene.dmd"), dir.filePath("x.dmd"), &error));
    QCOMPARE(error, QStringLiteral("'scene.dmd' is not a font file (it has no 'font' line)"));

    QVERIFY(!DmdFont::load(QStringLiteral("broken.dmd"), dir.filePath("x.dmd"), &error));
    QCOMPARE(error, QStringLiteral("font 'broken.dmd' has errors: line 4: glyph rows may only use '#' and '.', got '?' at column 2"));

    QVERIFY(!DmdFont::load(QStringLiteral("missing.dmd"), dir.filePath("x.dmd"), &error));
    QVERIFY2(error.startsWith(QLatin1String("font 'missing.dmd' has errors: cannot open")), qPrintable(error));
}

void TstDmdFont::textUsesFontValidation()
{
    const auto doc = DmdDocument::parse(QStringLiteral("dmd 1\ntext \"A\" font=nope\ntext \"B\" font=5x7\n"));
    QCOMPARE(doc.errorCount(), 1);
    QCOMPARE(doc.messages().first().line, 2);
    QVERIFY(doc.messages().first().text.startsWith(QLatin1String("unknown font 'nope'")));
    QCOMPARE(doc.texts.size(), 1);
}

void TstDmdFont::polishLetters()
{
    const QString sample = QStringLiteral("Zażółć gęślą jaźń ŻÓŁW");
    for (const QString &name : { QStringLiteral("3x5"), QStringLiteral("5x7"), QStringLiteral("8x8"),
                                 QStringLiteral("10x14") }) {
        const auto font = DmdFont::load(name, QString(), nullptr);
        QVERIFY(font);
        const QStringList unknown = rowsOf(font->render(QStringLiteral("?")));
        for (const QChar c : sample) {
            if (c.isSpace())
                continue;
            if (name != QLatin1String("5x7") && name != QLatin1String("10x14"))
                QCOMPARE(rowsOf(font->render(QString(c.toLower()))), rowsOf(font->render(QString(c.toUpper()))));
            QVERIFY2(rowsOf(font->render(QString(c))) != unknown,
                     qPrintable(QStringLiteral("%1: '%2' is drawn as '?'").arg(name, QString(c))));
        }
    }
}

void TstDmdFont::lowercaseNarratorFont()
{
    const auto font = DmdFont::load(QStringLiteral("5x7"), QString(), nullptr);
    QVERIFY(font);
    QHash<QString, QChar> seen;
    const QString letters = QStringLiteral("abcdefghijklmnopqrstuvwxyząćęłńóśźż");
    for (const QChar c : letters) {
        QVERIFY2(font->hasGlyph(c.unicode()), qPrintable(QString(c)));
        const QStringList rows = rowsOf(font->render(QString(c)));
        QCOMPARE(rows.size(), 7);
        QVERIFY2(rows.join(QString()).contains('#'), qPrintable(QString(c)));
        QVERIFY2(rows != rowsOf(font->render(QString(c.toUpper()))), qPrintable(QStringLiteral("'%1' looks like its capital").arg(c)));
        const QString key = rows.join('/');
        QVERIFY2(!seen.contains(key), qPrintable(QStringLiteral("'%1' and '%2' look the same").arg(c, seen.value(key))));
        seen.insert(key, c);
    }
}

void TstDmdFont::languageLetters_data()
{
    QTest::addColumn<QString>("name");
    QTest::addColumn<QString>("letters");
    const QString upper = QStringLiteral("ÀÁÂÃÄÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜĞİŞŒÆБГДЖЗИЙЛПУФЦЧШЩЪЫЬЭЮЯ¡¿");
    const QString lower = QStringLiteral("àáâãäçèéêëìíîïñòóôõöùúûüğışœæßбвгджзийклмнптфцчшщъыьэюя");
    QTest::newRow("5x7 upper") << "5x7" << upper;
    QTest::newRow("5x7 lower") << "5x7" << lower;
    QTest::newRow("10x14 upper") << "10x14" << upper;
    QTest::newRow("3x5 upper") << "3x5" << QString(upper).remove(QRegularExpression(QStringLiteral("[ÎŒÆ]")));
}

void TstDmdFont::languageLetters()
{
    QFETCH(QString, name);
    QFETCH(QString, letters);
    const auto font = DmdFont::load(name, QString(), nullptr);
    QVERIFY(font);
    QHash<QString, QChar> seen;
    for (const QChar c : letters) {
        QVERIFY2(font->hasGlyph(c.unicode()), qPrintable(QString(c)));
        const QString base = QString(c).normalized(QString::NormalizationForm_D).left(1);
        if (base != QString(c) && font->hasGlyph(base.at(0).unicode())) {
            QVERIFY2(rowsOf(font->render(QString(c))) != rowsOf(font->render(base)), qPrintable(QStringLiteral("'%1' looks like '%2'").arg(c).arg(base)));
            QCOMPARE(font->advance(c.unicode()), font->advance(base.at(0).unicode()));
        }
        const QString key = rowsOf(font->render(QString(c))).join('/');
        QVERIFY2(!seen.contains(key), qPrintable(QStringLiteral("'%1' and '%2' look the same").arg(c, seen.value(key))));
        seen.insert(key, c);
    }
}

void TstDmdFont::accentFallback()
{
    const auto font = DmdFont::load(QStringLiteral("5x7"), QString(), nullptr);
    QVERIFY(font);
    QVERIFY(!font->hasGlyph(0x0175));
    QVERIFY(font->canRender(0x0175));
    QCOMPARE(rowsOf(font->render(QString(QChar(0x0175)))), rowsOf(font->render(QStringLiteral("w"))));
    const auto big = DmdFont::load(QStringLiteral("8x8"), QString(), nullptr);
    QVERIFY(big);
    QVERIFY(!big->hasGlyph(0x00e9));
    QCOMPARE(rowsOf(big->render(QString(QChar(0x00e9)))), rowsOf(big->render(QStringLiteral("e"))));
    QVERIFY(!font->canRender(0x2603));
}

void TstDmdFont::wrapAndPaginate()
{
    const auto font = DmdFont::load(QStringLiteral("5x7"), QString(), nullptr);
    QVERIFY(font);

    QCOMPARE(font->wrap(QString(), 64), QStringList{ QString() });
    QCOMPARE(font->wrap(QStringLiteral("Hej"), 64), QStringList{ QStringLiteral("Hej") });
    QCOMPARE(font->wrap(QStringLiteral("a\nb"), 64), (QStringList{ QStringLiteral("a"), QStringLiteral("b") }));

    const QString sentence = QStringLiteral("Sztormowa noc. Drzwi latarni ustępują z jękiem. W środku ciemno i zimno.");
    const QStringList lines = font->wrap(sentence, 96);
    QVERIFY(lines.size() >= 3);
    for (const QString &line : lines) {
        QVERIFY2(font->textWidth(line) <= 96, qPrintable(line));
        QVERIFY2(!line.startsWith(QLatin1Char(' ')) && !line.endsWith(QLatin1Char(' ')), qPrintable(line));
    }
    QCOMPARE(lines.join(QLatin1Char(' ')), sentence);

    const QStringList pages = font->paginate(sentence, 96, 2);
    QCOMPARE(pages.size(), (lines.size() + 1) / 2);
    QCOMPARE(pages.first(), lines.mid(0, 2).join(QLatin1Char('\n')));
    QCOMPARE(font->paginate(QString(), 96, 2), QStringList{ QString() });

    const QStringList longWord = font->wrap(QStringLiteral("abcdefghijklmnopqrstuvwxyz"), 40);
    QVERIFY(longWord.size() > 1);
    for (const QString &line : longWord)
        QVERIFY2(font->textWidth(line) <= 40, qPrintable(line));
    QCOMPARE(longWord.join(QString()), QStringLiteral("abcdefghijklmnopqrstuvwxyz"));

    QCOMPARE(font->paginate(QStringLiteral("one two three four five six"), 40, 0).size(), font->wrap(QStringLiteral("one two three four five six"), 40).size());
}

QTEST_APPLESS_MAIN(TstDmdFont)

#include "tst_dmdfont.moc"

#include <QtTest>

#include <QBuffer>
#include <QImage>
#include <QImageReader>

#include "glowimageprovider.h"
#include "qmlutils/coloredsvgprovider.h"

namespace {

QImage render(QByteArray svg)
{
    QBuffer buffer(&svg);
    buffer.open(QIODevice::ReadOnly);
    QImageReader reader(&buffer);
    reader.setScaledSize(QSize(128, 128));
    return reader.read().convertToFormat(QImage::Format_ARGB32);
}

double coverage(const QImage &image)
{
    int painted = 0;
    for (int y = 0; y < image.height(); ++y)
        for (int x = 0; x < image.width(); ++x)
            if (qAlpha(image.pixel(x, y)) > 0)
                ++painted;
    return double(painted) / (image.width() * image.height());
}

}

class TstSymbols : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase();
    void filesRender();
    void providerReplacesColor();
    void glowProvider();

private:
    QStringList files() const;
};

QStringList TstSymbols::files() const
{
    const QDir dir(QStringLiteral(SYMBOLS_DIR));
    QStringList out;
    for (const QString &name : dir.entryList({ QStringLiteral("*.svg") }, QDir::Files))
        out << dir.filePath(name);
    return out;
}

void TstSymbols::initTestCase()
{
    if (!QImageReader::supportedImageFormats().contains("svg"))
        QSKIP("the Qt svg image plugin (qsvg) is not installed");
    QVERIFY2(files().size() >= 3, "no symbols found");
}

void TstSymbols::filesRender()
{
    for (const QString &path : files()) {
        QImageReader reader(path);
        reader.setScaledSize(QSize(128, 128));
        const QImage image = reader.read();
        QVERIFY2(!image.isNull(), qPrintable(path + ": " + reader.errorString()));
        QVERIFY2(coverage(image.convertToFormat(QImage::Format_ARGB32)) >= 0.03, qPrintable(path + " is almost empty"));
    }
}

void TstSymbols::providerReplacesColor()
{
    for (const QString &path : files()) {
        ColoredSvgProvider provider;
        provider.setIcon(path);
        provider.setWidth(128);
        provider.setHeight(128);
        provider.setColor(QColor(QStringLiteral("#ff0000")));

        const QString source = provider.svgSource();
        const QString prefix = QStringLiteral("data:image/svg+xml;utf8,");
        QVERIFY2(source.startsWith(prefix), qPrintable(path));
        const QByteArray svg = QByteArray::fromPercentEncoding(source.mid(prefix.size()).toUtf8());
        QVERIFY2(!svg.contains("currentColor"), qPrintable(path));

        const QImage image = render(svg);
        QVERIFY2(!image.isNull(), qPrintable(path));
        QVERIFY2(coverage(image) >= 0.03, qPrintable(path + " is almost empty"));
        int off = 0;
        for (int y = 0; y < image.height(); ++y)
            for (int x = 0; x < image.width(); ++x) {
                const QRgb pixel = image.pixel(x, y);
                if (qAlpha(pixel) > 200 && (qRed(pixel) < 200 || qGreen(pixel) > 60 || qBlue(pixel) > 60))
                    ++off;
            }
        QVERIFY2(off == 0, qPrintable(QStringLiteral("%1 has %2 pixels outside the theme color").arg(path).arg(off)));
    }
}

void TstSymbols::glowProvider()
{
    GlowImageProvider provider;
    QSize size;
    const QImage image = provider.requestImage(QStringLiteral("ffb547/80"), &size, QSize(64, 64));
    QCOMPARE(size, QSize(64, 64));
    QCOMPARE(image.size(), QSize(64, 64));
    const QColor center = image.pixelColor(32, 32);
    QVERIFY(qAbs(center.alphaF() - 0.8) < 0.05);
    QVERIFY(center.red() > 230 && center.green() > 150 && center.green() < 200 && center.blue() < 110);
    QCOMPARE(image.pixelColor(0, 0).alpha(), 0);
    QVERIFY(image.pixelColor(32, 8).alpha() < center.alpha());

    QCOMPARE(provider.requestImage(QStringLiteral("ffb547/80"), &size, QSize()).size(), QSize(128, 128));
    QVERIFY(provider.requestImage(QStringLiteral("nonsense"), &size, QSize(64, 64)).isNull());
    QVERIFY(provider.requestImage(QStringLiteral("zzzzzz/80"), &size, QSize(64, 64)).isNull());

    const QImage hole = provider.requestImage(QStringLiteral("hole/0e1626/100"), &size, QSize(64, 64));
    QCOMPARE(hole.size(), QSize(64, 64));
    QCOMPARE(hole.pixelColor(32, 32).alpha(), 0);
    QVERIFY(hole.pixelColor(32, 20).alpha() < hole.pixelColor(32, 4).alpha());
    QVERIFY(hole.pixelColor(0, 0).alpha() > 250);
    QVERIFY(provider.requestImage(QStringLiteral("hole/0e1626"), &size, QSize(64, 64)).isNull());
}

QTEST_MAIN(TstSymbols)

#include "tst_symbols.moc"

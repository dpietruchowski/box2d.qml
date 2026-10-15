#include <QCoreApplication>
#include <QImage>
#include <QPainter>
#include <QTextStream>

#include <dmddocument.h>
#include <dmdfont.h>
#include <dmdlook.h>
#include <dmdrenderer.h>

namespace {

const QColor litColor(0xff, 0xa0, 0x00);
const QColor darkColor(0x15, 0x0a, 0x00);

void drawBitmap(QPainter &p, const DmdBitmap &bmp, int x, int y, int scale)
{
    p.setPen(Qt::NoPen);
    for (int row = 0; row < bmp.height; ++row) {
        for (int col = 0; col < bmp.width; ++col) {
            p.setBrush(bmp.bits.at(row * bmp.width + col) ? litColor : darkColor);
            p.drawEllipse(QRectF(x + col * scale + 0.5, y + row * scale + 0.5, scale - 1, scale - 1));
        }
    }
}

bool writeFontSheet(const QString &fontPath, const QString &pngPath, QTextStream &err)
{
    QString error;
    const auto font = DmdFont::load(fontPath, QString(), &error);
    if (!font) {
        err << "dmdcheck: " << error << "\n";
        return false;
    }

    const int scale = 6;
    const int perRow = 16;
    const int cellW = (font->cellWidth() + 2) * scale;
    const int cellH = (font->height() + 2) * scale;
    const QStringList samples{
        QStringLiteral("THE QUICK BROWN FOX JUMPS OVER THE LAZY DOG"),
        QStringLiteral("the quick brown fox 0123456789 !?.,:;+-=*/%"),
        QStringLiteral("JACKPOT  BALL LOST  EXTRA BALL  x5  1,234,560"),
    };
    int sampleWidth = 0;
    for (const QString &s : samples)
        sampleWidth = std::max(sampleWidth, font->textWidth(s) * scale);

    const int gridRows = (95 + perRow - 1) / perRow;
    const int width = std::max(perRow * cellW, sampleWidth + 2 * scale) + 2 * scale;
    const int height = gridRows * cellH + int(samples.size()) * cellH + 4 * scale;
    QImage image(width, height, QImage::Format_RGB32);
    image.fill(Qt::black);
    QPainter p(&image);
    p.setRenderHint(QPainter::Antialiasing);

    for (int i = 0; i < 95; ++i) {
        const QString ch(QChar(32 + i));
        drawBitmap(p, font->render(ch), scale + (i % perRow) * cellW, scale + (i / perRow) * cellH, scale);
    }
    int y = scale + gridRows * cellH + 2 * scale;
    for (const QString &s : samples) {
        drawBitmap(p, font->render(s), scale, y, scale);
        y += cellH;
    }
    p.end();

    if (!image.save(pngPath)) {
        err << "dmdcheck: cannot write " << pngPath << "\n";
        return false;
    }
    return true;
}

bool writeScenePng(const DmdDocument &doc, const QString &pngPath, qint64 timeMs, QSize panel, int scale,
                   int strip, const QHash<QString, QString> &variables, QTextStream &err)
{
    if (!panel.isValid())
        panel = doc.size.isValid() ? doc.size : QSize(128, 32);
    DmdRenderOptions options;
    options.panel = panel;
    options.variables = variables;
    auto paintAt = [&](qint64 t) {
        const QImage dots = DmdRenderer::render(doc, t, options);
        return DmdLook::paint(dots, panel * scale, DmdLook::defaultGap, DmdLook::defaultRound,
                              options.offColor, DmdLook::defaultGlow);
    };

    QImage image;
    if (strip > 1) {
        const qint64 length = std::max<qint64>(1, DmdRenderer::passLengthMs(doc, options));
        const int gap = scale;
        const QSize cell = panel * scale;
        image = QImage(cell.width(), strip * cell.height() + (strip - 1) * gap, QImage::Format_RGB32);
        image.fill(Qt::black);
        QPainter p(&image);
        for (int i = 0; i < strip; ++i)
            p.drawImage(0, i * (cell.height() + gap), paintAt(length * i / strip));
    } else {
        image = paintAt(timeMs);
    }
    if (!image.save(pngPath)) {
        err << "dmdcheck: cannot write " << pngPath << "\n";
        return false;
    }
    return true;
}

}

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    QTextStream out(stdout);
    QTextStream err(stderr);

    QStringList files;
    QString sheet;
    QString png;
    qint64 pngTime = 0;
    int pngScale = 8;
    int pngStrip = 1;
    QSize pngPanel;
    QHash<QString, QString> pngVariables;
    bool strict = false;
    const QStringList args = app.arguments().mid(1);
    for (int i = 0; i < args.size(); ++i) {
        if (args.at(i) == QLatin1String("--strict")) {
            strict = true;
        } else if (args.at(i) == QLatin1String("--sheet") && i + 1 < args.size()) {
            sheet = args.at(++i);
        } else if (args.at(i) == QLatin1String("--png") && i + 1 < args.size()) {
            png = args.at(++i);
        } else if (args.at(i) == QLatin1String("--time") && i + 1 < args.size()) {
            pngTime = args.at(++i).toLongLong();
        } else if (args.at(i) == QLatin1String("--scale") && i + 1 < args.size()) {
            pngScale = std::max(1, args.at(++i).toInt());
        } else if (args.at(i) == QLatin1String("--strip") && i + 1 < args.size()) {
            pngStrip = std::clamp(args.at(++i).toInt(), 1, 64);
        } else if (args.at(i) == QLatin1String("--var") && i + 1 < args.size()) {
            const QString assignment = args.at(++i);
            const int eq = assignment.indexOf(QLatin1Char('='));
            if (eq > 0)
                pngVariables.insert(assignment.left(eq), assignment.mid(eq + 1));
        } else if (args.at(i) == QLatin1String("--panel") && i + 1 < args.size()) {
            const QStringList wh = args.at(++i).split('x');
            if (wh.size() == 2)
                pngPanel = QSize(wh.at(0).toInt(), wh.at(1).toInt());
        } else {
            files.append(args.at(i));
        }
    }
    for (QString &file : files) {
        if (DmdFont::isBuiltIn(file))
            file = QStringLiteral(":/dmd/fonts/%1.dmd").arg(file);
    }
    if (files.isEmpty() || ((!sheet.isEmpty() || !png.isEmpty()) && files.size() != 1)) {
        err << "usage: dmdcheck [--strict] [--sheet out.png] [--png out.png [--time ms] [--panel WxH] "
               "[--scale n] [--strip n] [--var name=value ...]] file.dmd [file.dmd ...]\n";
        return 2;
    }

    int exitCode = 0;
    for (const QString &file : std::as_const(files)) {
        const DmdDocument doc = DmdDocument::load(file);
        for (const DmdMessage &m : doc.messages()) {
            out << file << ": " << (m.severity == DmdMessage::Error ? "error" : "warning")
                << ": " << m.toString() << "\n";
        }

        QString what;
        if (doc.isFont()) {
            what = QStringLiteral("font %1x%2, %3 glyphs")
                       .arg(doc.fontCell.width()).arg(doc.fontCell.height()).arg(doc.glyphs.size());
        } else {
            const QString size = doc.size.isEmpty()
                ? QStringLiteral("panel size")
                : QStringLiteral("%1x%2").arg(doc.size.width()).arg(doc.size.height());
            what = QStringLiteral("%1, %2 frames, %3 texts").arg(size).arg(doc.frames.size()).arg(doc.texts.size());
        }
        out << file << ": " << (doc.isValid() ? "ok" : "INVALID") << " (" << what << ", "
            << doc.errorCount() << " errors, " << doc.warningCount() << " warnings)\n";

        if (!doc.isValid() || (strict && doc.warningCount() > 0))
            exitCode = 1;

        if (!png.isEmpty() && doc.isValid() && !doc.isFont()) {
            if (!writeScenePng(doc, png, pngTime, pngPanel, pngScale, pngStrip, pngVariables, err))
                return 1;
            out << "wrote " << png << "\n";
        }
    }

    if (!sheet.isEmpty()) {
        if (!writeFontSheet(files.first(), sheet, err))
            return 1;
        out << "wrote " << sheet << "\n";
    }
    return exitCode;
}

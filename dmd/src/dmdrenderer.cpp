#include "dmdrenderer.h"

#include "dmdfont.h"

#include <QRegularExpression>
#include <QtMath>

#include <algorithm>
#include <vector>

namespace {

struct Ink
{
    Ink() = default;
    explicit Ink(const QColor &color)
        : valid(color.isValid()), opaque(color.alpha() == 255), rgba(color.rgba()), red(color.red()),
          green(color.green()), blue(color.blue()), alpha(color.alphaF())
    {
    }

    bool valid = false;
    bool opaque = false;
    QRgb rgba = 0;
    int red = 0;
    int green = 0;
    int blue = 0;
    qreal alpha = 0;
};

class Canvas
{
public:
    Canvas(const QSize &size, const DmdRenderOptions &options)
        : m_image(size, QImage::Format_ARGB32), m_width(size.width()), m_height(size.height()),
          m_bits(reinterpret_cast<QRgb *>(m_image.bits())), m_off(options.offColor.rgba())
    {
        m_image.fill(0);
    }

    int width() const { return m_width; }
    int height() const { return m_height; }
    const QImage &image() const { return m_image; }

    void set(int x, int y, const Ink &ink)
    {
        if (x < 0 || y < 0 || x >= m_width || y >= m_height)
            return;
        QRgb &dot = m_bits[size_t(y) * m_width + x];
        if (ink.opaque) {
            dot = ink.rgba;
            return;
        }
        const QRgb under = qAlpha(dot) ? dot : m_off;
        const qreal a = ink.alpha;
        dot = qRgb(qRound(ink.red * a + qRed(under) * (1 - a)),
                   qRound(ink.green * a + qGreen(under) * (1 - a)),
                   qRound(ink.blue * a + qBlue(under) * (1 - a)));
    }

private:
    QImage m_image;
    int m_width;
    int m_height;
    QRgb *m_bits;
    QRgb m_off;
};

bool tinted(const DmdRenderOptions &o)
{
    return o.tint.isValid() && o.tint.alpha() > 0;
}

int floorDiv2(int v)
{
    return v >= 0 ? v / 2 : -((-v + 1) / 2);
}

int align(const DmdCoord &c, int extent, int size)
{
    switch (c.kind) {
    case DmdCoord::Number: return c.value;
    case DmdCoord::Start: return 0;
    case DmdCoord::Center: return floorDiv2(extent - size);
    case DmdCoord::End: return extent - size;
    }
    return 0;
}

void blit(Canvas &canvas, const DmdBitmap &bmp, int x0, int y0, const Ink &ink)
{
    const char *bits = bmp.bits.constData();
    for (int y = 0; y < bmp.height; ++y) {
        const char *row = bits + y * bmp.width;
        for (int x = 0; x < bmp.width; ++x) {
            if (row[x])
                canvas.set(x0 + x, y0 + y, ink);
        }
    }
}

void drawFrame(Canvas &canvas, const DmdDocument &doc, const DmdFrame &frame, const DmdRenderOptions &options)
{
    std::vector<Ink> inks(doc.entries.size());
    for (size_t i = 0; i < inks.size(); ++i)
        inks[i] = Ink(DmdRenderer::resolve(doc.entries.at(int(i)), options));

    const char *cells = frame.cells.constData();
    for (int y = 0; y < frame.height; ++y) {
        const char *row = cells + y * frame.width;
        for (int x = 0; x < frame.width; ++x) {
            const Ink &ink = inks.at(uchar(row[x]));
            if (ink.valid)
                canvas.set(frame.x + x, frame.y + y, ink);
        }
    }
}

void drawText(Canvas &canvas, const DmdDocument &doc, const DmdTextLayer &layer, qint64 timeMs,
              const DmdRenderOptions &options)
{
    const qint64 t = timeMs - layer.fromMs;
    if (t < 0 || (layer.toMs >= 0 && timeMs >= layer.toMs))
        return;
    if (layer.blinkMs > 0 && (t / layer.blinkMs) % 2 == 1)
        return;

    if (!layer.resolvedFont)
        return;
    const DmdBitmap bmp = layer.resolvedFont->render(DmdRenderer::substitute(layer.text, options.variables));
    if (bmp.isEmpty())
        return;
    const Ink color(DmdRenderer::resolve(doc.entries.at(layer.color), options));
    if (!color.valid)
        return;

    const int W = canvas.width();
    const int H = canvas.height();
    if (layer.scroll == DmdTextLayer::NoScroll) {
        blit(canvas, bmp, align(layer.x, W, bmp.width), align(layer.y, H, bmp.height), color);
        return;
    }

    const bool horizontal = layer.scroll == DmdTextLayer::Left || layer.scroll == DmdTextLayer::Right;
    const int extent = horizontal ? W : H;
    const int size = horizontal ? bmp.width : bmp.height;
    const int gap = layer.gap >= 0 ? layer.gap : extent;
    const qint64 period = std::max(1, size + gap);
    const qint64 dist = t * layer.speed / 1000;

    const qint64 firstCopy = std::max<qint64>(0, (dist - (extent + size)) / period);
    const qint64 lastCopy = layer.loop > 0 ? std::min<qint64>(layer.loop - 1, dist / period) : dist / period;
    for (qint64 k = firstCopy; k <= lastCopy; ++k) {
        const int travelled = int(dist - k * period);
        int x, y;
        switch (layer.scroll) {
        case DmdTextLayer::Left:
            x = extent - travelled;
            y = align(layer.y, H, bmp.height);
            break;
        case DmdTextLayer::Right:
            x = -size + travelled;
            y = align(layer.y, H, bmp.height);
            break;
        case DmdTextLayer::Up:
            x = align(layer.x, W, bmp.width);
            y = extent - travelled;
            break;
        default:
            x = align(layer.x, W, bmp.width);
            y = -size + travelled;
            break;
        }
        blit(canvas, bmp, x, y, color);
    }
}

QImage place(const Canvas &canvas, const DmdRenderOptions &options, bool hasCanvasSize)
{
    const QSize panel = options.panel;
    QImage out(panel, QImage::Format_ARGB32);
    out.fill(options.offColor.rgba() | 0xff000000);
    const QImage &src = canvas.image();
    const int cw = src.width();
    const int ch = src.height();
    const int pw = panel.width();
    const int ph = panel.height();
    const QRgb *from = reinterpret_cast<const QRgb *>(src.constBits());
    QRgb *to = reinterpret_cast<QRgb *>(out.bits());

    auto copy = [&](int dx, int dy, int sx, int sy) {
        if (dx < 0 || dy < 0 || dx >= pw || dy >= ph)
            return;
        const QRgb p = from[size_t(sy) * cw + sx];
        if (qAlpha(p))
            to[size_t(dy) * pw + dx] = p | 0xff000000;
    };

    if (!hasCanvasSize || options.fillMode == DmdFillMode::Center) {
        const int ox = floorDiv2(panel.width() - cw);
        const int oy = floorDiv2(panel.height() - ch);
        for (int y = 0; y < ch; ++y)
            for (int x = 0; x < cw; ++x)
                copy(ox + x, oy + y, x, y);
    } else if (options.fillMode == DmdFillMode::Fit) {
        const int s = std::max(1, std::min(panel.width() / cw, panel.height() / ch));
        const int ox = floorDiv2(panel.width() - cw * s);
        const int oy = floorDiv2(panel.height() - ch * s);
        for (int y = 0; y < ch * s; ++y)
            for (int x = 0; x < cw * s; ++x)
                copy(ox + x, oy + y, x / s, y / s);
    } else if (options.fillMode == DmdFillMode::Stretch) {
        for (int y = 0; y < panel.height(); ++y)
            for (int x = 0; x < panel.width(); ++x)
                copy(x, y, x * cw / panel.width(), y * ch / panel.height());
    } else {
        for (int y = 0; y < panel.height(); ++y)
            for (int x = 0; x < panel.width(); ++x)
                copy(x, y, x % cw, y % ch);
    }
    return out;
}

void applyBrightness(QImage &image, const DmdRenderOptions &options)
{
    const qreal b = std::clamp(options.brightness, 0.0, 1.0);
    if (b >= 1.0)
        return;
    const QRgb off = options.offColor.rgba();
    for (int y = 0; y < image.height(); ++y) {
        QRgb *line = reinterpret_cast<QRgb *>(image.scanLine(y));
        for (int x = 0; x < image.width(); ++x) {
            line[x] = qRgb(qRound(qRed(off) + (qRed(line[x]) - qRed(off)) * b),
                           qRound(qGreen(off) + (qGreen(line[x]) - qGreen(off)) * b),
                           qRound(qBlue(off) + (qBlue(line[x]) - qBlue(off)) * b));
        }
    }
}

}

QColor DmdRenderer::resolve(const DmdPaletteEntry &entry, const DmdRenderOptions &options)
{
    const bool mono = tinted(options);
    switch (entry.kind) {
    case DmdPaletteEntry::None:
        return QColor();
    case DmdPaletteEntry::Off:
        return options.offColor;
    case DmdPaletteEntry::Base: {
        const QColor base = mono ? options.tint : QColor(Qt::white);
        const qreal f = entry.percent / 100.0;
        return QColor(qRound(base.red() * f), qRound(base.green() * f), qRound(base.blue() * f));
    }
    case DmdPaletteEntry::Color: {
        const QColor c = QColor::fromRgba(entry.color);
        if (!mono)
            return c;
        const qreal luma = (0.299 * c.red() + 0.587 * c.green() + 0.114 * c.blue()) / 255.0;
        QColor out(qRound(options.tint.red() * luma), qRound(options.tint.green() * luma),
                   qRound(options.tint.blue() * luma));
        out.setAlpha(c.alpha());
        return out;
    }
    }
    return QColor();
}

int DmdRenderer::frameIndexAt(const DmdDocument &doc, qint64 timeMs)
{
    const int length = doc.imageLengthMs();
    if (doc.frames.isEmpty() || length <= 0)
        return -1;
    qint64 t = timeMs % length;
    if (t < 0)
        t += length;
    for (int i = 0; i < doc.frames.size(); ++i) {
        t -= doc.frameDurationMs(doc.frames.at(i));
        if (t < 0)
            return i;
    }
    return doc.frames.size() - 1;
}

QString DmdRenderer::substitute(const QString &text, const QHash<QString, QString> &variables)
{
    if (variables.isEmpty() || !text.contains(QLatin1Char('{')))
        return text;
    static const QRegularExpression re(QStringLiteral("\\{(\\w+)\\}"));
    QString out;
    int last = 0;
    auto it = re.globalMatch(text);
    while (it.hasNext()) {
        const auto m = it.next();
        out += text.mid(last, m.capturedStart() - last);
        const auto v = variables.constFind(m.captured(1));
        out += v == variables.constEnd() ? m.captured(0) : v.value();
        last = m.capturedEnd();
    }
    return out + text.mid(last);
}

qint64 DmdRenderer::msUntilChange(const DmdDocument &doc, qint64 timeMs)
{
    qint64 next = -1;
    auto consider = [&next](qint64 delta) {
        if (delta > 0 && (next < 0 || delta < next))
            next = delta;
    };

    const int length = doc.imageLengthMs();
    if (doc.frames.size() > 1 && length > 0) {
        qint64 t = timeMs % length;
        for (const DmdFrame &frame : doc.frames) {
            t -= doc.frameDurationMs(frame);
            if (t < 0) {
                consider(-t);
                break;
            }
        }
    }

    for (const DmdTextLayer &layer : doc.texts) {
        const qint64 t = timeMs - layer.fromMs;
        if (t < 0) {
            consider(-t);
            continue;
        }
        if (layer.toMs >= 0) {
            if (timeMs >= layer.toMs)
                continue;
            consider(layer.toMs - timeMs);
        }
        if (layer.blinkMs > 0)
            consider(layer.blinkMs - t % layer.blinkMs);
        if (layer.scroll != DmdTextLayer::NoScroll) {
            const qint64 dist = t * layer.speed / 1000;
            consider(((dist + 1) * 1000 + layer.speed - 1) / layer.speed - t);
        }
    }
    return next;
}

qint64 DmdRenderer::passLengthMs(const DmdDocument &doc, const DmdRenderOptions &options)
{
    if (doc.durationMs > 0)
        return doc.durationMs;

    qint64 length = doc.frames.size() > 1 ? doc.imageLengthMs() : 0;
    const QSize canvas = doc.size.isEmpty() ? options.panel : doc.size;
    for (const DmdTextLayer &layer : doc.texts) {
        qint64 end = 0;
        if (layer.scroll == DmdTextLayer::NoScroll) {
            end = std::max(0, layer.toMs);
        } else if (layer.loop <= 0) {
            if (layer.toMs < 0)
                return -1;
            end = layer.toMs;
        } else {
            if (!layer.resolvedFont)
                continue;
            const DmdBitmap bmp = layer.resolvedFont->render(substitute(layer.text, options.variables));
            if (bmp.isEmpty())
                continue;
            const bool horizontal = layer.scroll == DmdTextLayer::Left || layer.scroll == DmdTextLayer::Right;
            const int extent = horizontal ? canvas.width() : canvas.height();
            const int size = horizontal ? bmp.width : bmp.height;
            const int gap = layer.gap >= 0 ? layer.gap : extent;
            const qint64 period = std::max(1, size + gap);
            const qint64 dist = (layer.loop - 1) * period + extent + size;
            end = layer.fromMs + (dist * 1000 + layer.speed - 1) / layer.speed;
            if (layer.toMs >= 0)
                end = std::min<qint64>(end, layer.toMs);
        }
        length = std::max(length, end);
    }
    return length > 0 ? length : -1;
}

QImage DmdRenderer::render(const DmdDocument &doc, qint64 timeMs, const DmdRenderOptions &options)
{
    const bool hasCanvasSize = !doc.size.isEmpty();
    Canvas canvas(hasCanvasSize ? doc.size : options.panel, options);

    for (const DmdLayer &layer : doc.layers) {
        if (layer.kind == DmdLayer::Image) {
            const int i = frameIndexAt(doc, timeMs);
            if (i >= 0)
                drawFrame(canvas, doc, doc.frames.at(i), options);
        } else {
            drawText(canvas, doc, doc.texts.at(layer.textIndex), timeMs, options);
        }
    }

    QImage out = place(canvas, options, hasCanvasSize);
    applyBrightness(out, options);
    return out;
}

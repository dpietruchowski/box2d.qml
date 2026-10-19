#include "dmdlook.h"

#include <QPainter>

#include <algorithm>
#include <vector>

QImage DmdLook::makeMask(const QSize &pixels, const QSize &dots, qreal gap, bool round, const QColor &gapColor)
{
    if (pixels.isEmpty() || dots.isEmpty())
        return QImage();
    const qreal cw = qreal(pixels.width()) / dots.width();
    const qreal ch = qreal(pixels.height()) / dots.height();
    gap = std::clamp(gap, 0.0, 0.95);
    if (!round && gap <= 0 && qFuzzyCompare(cw, ch))
        return QImage();

    QImage mask(pixels, QImage::Format_ARGB32_Premultiplied);
    mask.fill(gapColor);

    const qreal d = std::min(cw, ch) * (1.0 - gap);
    QPainter p(&mask);
    p.setRenderHint(QPainter::Antialiasing, round);
    p.setCompositionMode(QPainter::CompositionMode_Clear);
    p.setPen(Qt::NoPen);
    p.setBrush(Qt::black);
    for (int y = 0; y < dots.height(); ++y) {
        for (int x = 0; x < dots.width(); ++x) {
            const QRectF r(x * cw + (cw - d) / 2, y * ch + (ch - d) / 2, d, d);
            if (round)
                p.drawEllipse(r);
            else
                p.drawRect(r);
        }
    }
    return mask;
}

QImage DmdLook::makeGlow(const QImage &dots, const QColor &offColor, qreal strength)
{
    const int w = dots.width();
    const int h = dots.height();
    if (w == 0 || h == 0)
        return QImage();

    const bool direct = dots.format() == QImage::Format_ARGB32 || dots.format() == QImage::Format_RGB32;
    const QImage source = direct ? dots : dots.convertToFormat(QImage::Format_ARGB32);
    const int offRed = offColor.red();
    const int offGreen = offColor.green();
    const int offBlue = offColor.blue();
    const size_t row = size_t(w) * 4;

    std::vector<float> src(row * h);
    for (int y = 0; y < h; ++y) {
        const QRgb *line = reinterpret_cast<const QRgb *>(source.constScanLine(y));
        float *px = src.data() + row * y;
        for (int x = 0; x < w; ++x, px += 4) {
            const QRgb c = line[x];
            const float a = std::max({ 0, qRed(c) - offRed, qGreen(c) - offGreen, qBlue(c) - offBlue }) / 255.0f;
            px[0] = qRed(c) / 255.0f * a;
            px[1] = qGreen(c) / 255.0f * a;
            px[2] = qBlue(c) / 255.0f * a;
            px[3] = a;
        }
    }

    std::vector<float> across(src.size());
    for (int y = 0; y < h; ++y) {
        const float *in = src.data() + row * y;
        float *out = across.data() + row * y;
        for (size_t i = 0; i < row; ++i) {
            const float left = i >= 4 ? in[i - 4] : 0.0f;
            const float right = i + 4 < row ? in[i + 4] : 0.0f;
            out[i] = (left + 2 * in[i] + right) / 4;
        }
    }

    std::vector<float> blurred(src.size());
    for (int y = 0; y < h; ++y) {
        const float *in = across.data() + row * y;
        const float *up = y > 0 ? in - row : nullptr;
        const float *down = y + 1 < h ? in + row : nullptr;
        float *out = blurred.data() + row * y;
        for (size_t i = 0; i < row; ++i)
            out[i] = ((up ? up[i] : 0.0f) + 2 * in[i] + (down ? down[i] : 0.0f)) / 4;
    }

    const float k = float(std::clamp(strength, 0.0, 1.0));
    QImage glow(w, h, QImage::Format_ARGB32_Premultiplied);
    for (int y = 0; y < h; ++y) {
        QRgb *line = reinterpret_cast<QRgb *>(glow.scanLine(y));
        const float *px = blurred.data() + row * y;
        for (int x = 0; x < w; ++x, px += 4) {
            const int a = std::clamp(int(px[3] * k * 255.0f + 0.5f), 0, 255);
            const int r = std::clamp(int(px[0] * k * 255.0f + 0.5f), 0, 255);
            const int g = std::clamp(int(px[1] * k * 255.0f + 0.5f), 0, 255);
            const int b = std::clamp(int(px[2] * k * 255.0f + 0.5f), 0, 255);
            line[x] = qRgba(std::min(r, a), std::min(g, a), std::min(b, a), a);
        }
    }
    return glow;
}

QImage DmdLook::paint(const QImage &dots, const QSize &pixels, qreal gap, bool round,
                      const QColor &offColor, qreal glow)
{
    QImage out(pixels, QImage::Format_ARGB32_Premultiplied);
    out.fill(Qt::black);
    QPainter p(&out);
    const QRect all(QPoint(0, 0), pixels);
    p.drawImage(all, dots);
    const QImage mask = makeMask(pixels, dots.size(), gap, round, QColor(Qt::black));
    if (!mask.isNull())
        p.drawImage(all, mask);
    if (glow > 0) {
        p.setRenderHint(QPainter::SmoothPixmapTransform, true);
        p.drawImage(all, makeGlow(dots, offColor, glow));
    }
    return out;
}

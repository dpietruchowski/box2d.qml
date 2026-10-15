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

    std::vector<float> src(size_t(w) * h * 4);
    for (int y = 0; y < h; ++y) {
        for (int x = 0; x < w; ++x) {
            const QRgb c = dots.pixel(x, y);
            const float a = std::max({ 0, qRed(c) - offColor.red(), qGreen(c) - offColor.green(),
                                       qBlue(c) - offColor.blue() }) / 255.0f;
            float *px = &src[(size_t(y) * w + x) * 4];
            px[0] = qRed(c) / 255.0f * a;
            px[1] = qGreen(c) / 255.0f * a;
            px[2] = qBlue(c) / 255.0f * a;
            px[3] = a;
        }
    }

    auto blur = [&](const std::vector<float> &in, bool horizontal) {
        std::vector<float> out(in.size());
        for (int y = 0; y < h; ++y) {
            for (int x = 0; x < w; ++x) {
                for (int ch = 0; ch < 4; ++ch) {
                    auto at = [&](int dx, int dy) {
                        const int xx = x + dx, yy = y + dy;
                        return xx < 0 || yy < 0 || xx >= w || yy >= h ? 0.0f : in[(size_t(yy) * w + xx) * 4 + ch];
                    };
                    out[(size_t(y) * w + x) * 4 + ch] = horizontal
                        ? (at(-1, 0) + 2 * at(0, 0) + at(1, 0)) / 4
                        : (at(0, -1) + 2 * at(0, 0) + at(0, 1)) / 4;
                }
            }
        }
        return out;
    };
    const std::vector<float> blurred = blur(blur(src, true), false);

    const float k = float(std::clamp(strength, 0.0, 1.0));
    QImage glow(w, h, QImage::Format_ARGB32_Premultiplied);
    for (int y = 0; y < h; ++y) {
        QRgb *line = reinterpret_cast<QRgb *>(glow.scanLine(y));
        for (int x = 0; x < w; ++x) {
            const float *px = &blurred[(size_t(y) * w + x) * 4];
            auto byte = [k](float v) { return std::clamp(int(v * k * 255.0f + 0.5f), 0, 255); };
            const int a = byte(px[3]);
            line[x] = qRgba(std::min(byte(px[0]), a), std::min(byte(px[1]), a), std::min(byte(px[2]), a), a);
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

#include "glowimageprovider.h"

#include <QColor>
#include <QPainter>
#include <QRadialGradient>
#include <QtGlobal>

GlowImageProvider::GlowImageProvider()
    : QQuickImageProvider(QQuickImageProvider::Image)
{
}

QImage GlowImageProvider::requestImage(const QString &id, QSize *size, const QSize &requestedSize)
{
    QStringList parts = id.split(QLatin1Char('/'));
    const bool hole = !parts.isEmpty() && parts.first() == QLatin1String("hole");
    if (hole)
        parts.removeFirst();
    if (parts.size() != 2)
        return QImage();

    QColor color(QLatin1Char('#') + parts.at(0));
    bool ok = false;
    const int percent = parts.at(1).toInt(&ok);
    if (!color.isValid() || !ok)
        return QImage();

    const int side = requestedSize.width() > 0 ? qBound(8, requestedSize.width(), 512) : 128;
    const qreal strength = qBound(0, percent, 100) / 100.0;

    QImage image(side, side, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::transparent);

    const qreal radius = side / 2.0;
    QRadialGradient gradient(radius, radius, radius);
    if (hole) {
        color.setAlphaF(0.0);
        gradient.setColorAt(0.0, color);
        gradient.setColorAt(0.3, color);
        color.setAlphaF(strength * 0.45);
        gradient.setColorAt(0.65, color);
        color.setAlphaF(strength);
        gradient.setColorAt(1.0, color);
    } else {
        color.setAlphaF(strength);
        gradient.setColorAt(0.0, color);
        color.setAlphaF(strength * 0.4);
        gradient.setColorAt(0.45, color);
        color.setAlphaF(0.0);
        gradient.setColorAt(1.0, color);
    }

    QPainter painter(&image);
    painter.setPen(Qt::NoPen);
    painter.setBrush(gradient);
    painter.drawRect(image.rect());
    painter.end();

    if (size)
        *size = image.size();
    return image;
}

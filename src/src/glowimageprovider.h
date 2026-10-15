#pragma once

#include <QQuickImageProvider>

class GlowImageProvider : public QQuickImageProvider
{
public:
    GlowImageProvider();

    QImage requestImage(const QString &id, QSize *size, const QSize &requestedSize) override;
};

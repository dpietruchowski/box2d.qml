#pragma once

#include "dmddocument.h"

#include <QColor>
#include <QHash>
#include <QImage>
#include <QSize>
#include <QString>

enum class DmdFillMode
{
    Center,
    Fit,
    Stretch,
    Tile
};

struct DmdRenderOptions
{
    QSize panel;
    QColor offColor = QColor(0x1a, 0x0d, 0x00);
    QColor tint;
    qreal brightness = 1.0;
    DmdFillMode fillMode = DmdFillMode::Center;
    QHash<QString, QString> variables;
};

namespace DmdRenderer {

QColor resolve(const DmdPaletteEntry &entry, const DmdRenderOptions &options);

int frameIndexAt(const DmdDocument &doc, qint64 timeMs);

QImage render(const DmdDocument &doc, qint64 timeMs, const DmdRenderOptions &options);

QString substitute(const QString &text, const QHash<QString, QString> &variables);

qint64 passLengthMs(const DmdDocument &doc, const DmdRenderOptions &options);

qint64 msUntilChange(const DmdDocument &doc, qint64 timeMs);

}

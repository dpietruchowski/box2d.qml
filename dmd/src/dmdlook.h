#pragma once

#include <QColor>
#include <QImage>
#include <QSize>

namespace DmdLook {

constexpr qreal defaultGap = 0.2;
constexpr qreal defaultGlow = 0.3;
constexpr bool defaultRound = true;

QImage makeMask(const QSize &pixels, const QSize &dots, qreal gap, bool round, const QColor &gapColor);

QImage makeGlow(const QImage &dots, const QColor &offColor, qreal strength);

QImage paint(const QImage &dots, const QSize &pixels, qreal gap, bool round, const QColor &offColor,
             qreal glow);

}

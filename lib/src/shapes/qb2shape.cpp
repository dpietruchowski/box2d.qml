#include "qb2shape.h"

namespace {

constexpr float linearSlop = 0.005f;

}

QB2Shape::QB2Shape(QObject *parent)
    : QObject(parent)
{
}

QB2Shape::~QB2Shape()
{
}

bool QB2Shape::isVisible() const
{
    return m_renderingEnabled
        && (m_fillColor.alpha() > 0 || (m_strokeWidth > 0.0 && m_strokeColor.alpha() > 0));
}

b2Vec2 QB2Shape::toMeters(const QPointF &point, float metersPerPixel)
{
    return {static_cast<float>(point.x()) * metersPerPixel,
            static_cast<float>(point.y()) * metersPerPixel};
}

bool QB2Shape::canConnect(const b2Vec2 &a, const b2Vec2 &b)
{
    return b2IsValidVec2(a) && b2IsValidVec2(b)
        && b2Distance(a, b) > linearSlop * b2GetLengthUnitsPerMeter();
}

void QB2Shape::setFillColor(const QColor &color)
{
    if (m_fillColor == color)
        return;
    m_fillColor = color;
    emit fillColorChanged();
    emit appearanceChanged();
}

void QB2Shape::setStrokeColor(const QColor &color)
{
    if (m_strokeColor == color)
        return;
    m_strokeColor = color;
    emit strokeColorChanged();
    emit appearanceChanged();
}

void QB2Shape::setStrokeWidth(qreal width)
{
    if (qFuzzyCompare(m_strokeWidth, width))
        return;
    m_strokeWidth = width;
    emit strokeWidthChanged();
    emit appearanceChanged();
}

void QB2Shape::setRenderingEnabled(bool enabled)
{
    if (m_renderingEnabled == enabled)
        return;
    m_renderingEnabled = enabled;
    emit renderingEnabledChanged();
    emit appearanceChanged();
}

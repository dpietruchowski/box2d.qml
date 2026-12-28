#include "qb2circleshape.h"
#include <QPen>
#include <QBrush>

QB2CircleShape::QB2CircleShape(QObject *parent)
    : QB2Shape(parent)
{
}

QB2CircleShape::~QB2CircleShape()
{
}

qreal QB2CircleShape::radius() const
{
    return m_radius;
}

void QB2CircleShape::setRadius(qreal radius)
{
    if (qFuzzyCompare(m_radius, radius))
        return;
    m_radius = radius;
    emit radiusChanged();
    emit geometryChanged();
}

QString QB2CircleShape::geometryError(float) const
{
    if (qIsFinite(m_radius) && m_radius >= 0.0)
        return QString();
    return QStringLiteral("circle needs a non-negative radius, got %1").arg(m_radius);
}

b2ShapeId QB2CircleShape::createIn(b2BodyId bodyId, const b2ShapeDef &def, float metersPerPixel) const
{
    const b2Circle circle = {b2Vec2_zero, static_cast<float>(m_radius) * metersPerPixel};
    return b2CreateCircleShape(bodyId, &def, &circle);
}

void QB2CircleShape::paint(QPainter *painter, const QPointF &centroid, b2ShapeId shapeId, qreal ppm)
{
    if (!renderingEnabled())
        return;

    b2Circle circle = b2Shape_GetCircle(shapeId);
    QPointF center(centroid.x() + circle.center.x * ppm,
                   centroid.y() + circle.center.y * ppm);

    qreal adjustedRadius = qMax(0.0, circle.radius * ppm - strokeWidth() / 2.0);

    painter->setPen(Qt::NoPen);
    painter->setBrush(fillColor());
    painter->drawEllipse(center, adjustedRadius, adjustedRadius);

    if (strokeWidth() > 0)
    {
        QPen pen(strokeColor(), strokeWidth());
        painter->setPen(pen);
        painter->setBrush(Qt::NoBrush);
        painter->drawEllipse(center, adjustedRadius, adjustedRadius);
    }
}

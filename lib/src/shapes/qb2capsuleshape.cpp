#include "qb2capsuleshape.h"
#include <QPen>
#include <QBrush>
#include <QPainterPath>
#include <QtMath>
#include <cmath>

QB2CapsuleShape::QB2CapsuleShape(QObject *parent)
    : QB2Shape(parent)
{
}

QB2CapsuleShape::~QB2CapsuleShape()
{
}

qreal QB2CapsuleShape::length() const
{
    return m_length;
}

void QB2CapsuleShape::setLength(qreal length)
{
    if (qFuzzyCompare(m_length, length))
        return;
    m_length = length;
    emit lengthChanged();
    emit geometryChanged();
}

qreal QB2CapsuleShape::radius() const
{
    return m_radius;
}

void QB2CapsuleShape::setRadius(qreal radius)
{
    if (qFuzzyCompare(m_radius, radius))
        return;
    m_radius = radius;
    emit radiusChanged();
    emit geometryChanged();
}

b2Capsule QB2CapsuleShape::capsule(float metersPerPixel) const
{
    const float halfLength = static_cast<float>(m_length / 2.0) * metersPerPixel;
    return {{0.0f, -halfLength}, {0.0f, halfLength}, static_cast<float>(m_radius) * metersPerPixel};
}

QString QB2CapsuleShape::geometryError(float metersPerPixel) const
{
    const b2Capsule scaled = capsule(metersPerPixel);
    if (canConnect(scaled.center1, scaled.center2) && qIsFinite(m_radius) && m_radius >= 0.0)
        return QString();
    return QStringLiteral("capsule is too short or has a negative radius, got length %1, radius %2")
        .arg(m_length).arg(m_radius);
}

b2ShapeId QB2CapsuleShape::createIn(b2BodyId bodyId, const b2ShapeDef &def, float metersPerPixel) const
{
    const b2Capsule scaled = capsule(metersPerPixel);
    return b2CreateCapsuleShape(bodyId, &def, &scaled);
}

void QB2CapsuleShape::paint(QPainter *painter, const QPointF &centroid, b2ShapeId shapeId, qreal ppm)
{
    if (!renderingEnabled())
        return;

    b2Capsule capsule = b2Shape_GetCapsule(shapeId);

    qreal shrink = strokeWidth() / 2.0;
    qreal adjustedRadius = qMax(0.0, capsule.radius * ppm - shrink);

    QPointF c1(centroid.x() + capsule.center1.x * ppm, centroid.y() + capsule.center1.y * ppm);
    QPointF c2(centroid.x() + capsule.center2.x * ppm, centroid.y() + capsule.center2.y * ppm);

    qreal dx = c2.x() - c1.x();
    qreal dy = c2.y() - c1.y();
    qreal length = std::sqrt(dx * dx + dy * dy);

    if (length > 0)
    {
        qreal nx = -dy / length * adjustedRadius;
        qreal ny = dx / length * adjustedRadius;

        QPainterPath path;
        path.moveTo(c1.x() + nx, c1.y() + ny);
        path.lineTo(c2.x() + nx, c2.y() + ny);
        path.arcTo(QRectF(c2.x() - adjustedRadius, c2.y() - adjustedRadius,
                          adjustedRadius * 2, adjustedRadius * 2),
                   qRadiansToDegrees(std::atan2(ny, nx)), 180);
        path.lineTo(c1.x() - nx, c1.y() - ny);
        path.arcTo(QRectF(c1.x() - adjustedRadius, c1.y() - adjustedRadius,
                          adjustedRadius * 2, adjustedRadius * 2),
                   qRadiansToDegrees(std::atan2(-ny, -nx)), 180);
        path.closeSubpath();

        painter->setPen(Qt::NoPen);
        painter->setBrush(fillColor());
        painter->drawPath(path);

        if (strokeWidth() > 0)
        {
            QPen pen(strokeColor(), strokeWidth());
            painter->setPen(pen);
            painter->setBrush(Qt::NoBrush);
            painter->drawPath(path);
        }
    }
    else
    {
        painter->setPen(Qt::NoPen);
        painter->setBrush(fillColor());
        painter->drawEllipse(c1, adjustedRadius, adjustedRadius);

        if (strokeWidth() > 0)
        {
            QPen pen(strokeColor(), strokeWidth());
            painter->setPen(pen);
            painter->setBrush(Qt::NoBrush);
            painter->drawEllipse(c1, adjustedRadius, adjustedRadius);
        }
    }
}

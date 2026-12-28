#include "qb2boxshape.h"
#include <QPen>
#include <QBrush>
#include <cmath>

QB2BoxShape::QB2BoxShape(QObject *parent)
    : QB2Shape(parent)
{
}

QB2BoxShape::~QB2BoxShape()
{
}

qreal QB2BoxShape::width() const
{
    return m_width;
}

void QB2BoxShape::setWidth(qreal width)
{
    if (qFuzzyCompare(m_width, width))
        return;
    m_width = width;
    emit widthChanged();
    emit geometryChanged();
}

qreal QB2BoxShape::height() const
{
    return m_height;
}

void QB2BoxShape::setHeight(qreal height)
{
    if (qFuzzyCompare(m_height, height))
        return;
    m_height = height;
    emit heightChanged();
    emit geometryChanged();
}

QString QB2BoxShape::geometryError(float) const
{
    if (qIsFinite(m_width) && qIsFinite(m_height) && m_width > 0.0 && m_height > 0.0)
        return QString();
    return QStringLiteral("box needs a positive width and height, got %1 x %2").arg(m_width).arg(m_height);
}

b2ShapeId QB2BoxShape::createIn(b2BodyId bodyId, const b2ShapeDef &def, float metersPerPixel) const
{
    const b2Polygon box = b2MakeBox(static_cast<float>(m_width / 2.0) * metersPerPixel,
                                    static_cast<float>(m_height / 2.0) * metersPerPixel);
    return b2CreatePolygonShape(bodyId, &def, &box);
}

void QB2BoxShape::paint(QPainter *painter, const QPointF &centroid, b2ShapeId shapeId, qreal ppm)
{
    if (!renderingEnabled())
        return;

    b2Polygon polygon = b2Shape_GetPolygon(shapeId);
    qreal shrink = strokeWidth() / 2.0;

    QPolygonF qpolygon;
    for (int v = 0; v < polygon.count; ++v)
    {
        qreal vx = polygon.vertices[v].x * ppm;
        qreal vy = polygon.vertices[v].y * ppm;
        qreal len = std::sqrt(vx * vx + vy * vy);
        if (len > 0 && shrink > 0)
        {
            qreal scale = qMax(0.0, (len - shrink)) / len;
            vx *= scale;
            vy *= scale;
        }
        qpolygon << QPointF(centroid.x() + vx, centroid.y() + vy);
    }

    painter->setPen(Qt::NoPen);
    painter->setBrush(fillColor());
    painter->drawPolygon(qpolygon);

    if (strokeWidth() > 0)
    {
        QPen pen(strokeColor(), strokeWidth());
        painter->setPen(pen);
        painter->setBrush(Qt::NoBrush);
        painter->drawPolygon(qpolygon);
    }
}

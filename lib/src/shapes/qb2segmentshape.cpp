#include "qb2segmentshape.h"
#include <QPen>

QB2SegmentShape::QB2SegmentShape(QObject *parent)
    : QB2Shape(parent)
{
}

QB2SegmentShape::~QB2SegmentShape()
{
}

QPointF QB2SegmentShape::point1() const
{
    return m_point1;
}

void QB2SegmentShape::setPoint1(const QPointF &point)
{
    if (m_point1 == point)
        return;
    m_point1 = point;
    emit point1Changed();
    emit geometryChanged();
}

QPointF QB2SegmentShape::point2() const
{
    return m_point2;
}

void QB2SegmentShape::setPoint2(const QPointF &point)
{
    if (m_point2 == point)
        return;
    m_point2 = point;
    emit point2Changed();
    emit geometryChanged();
}

bool QB2SegmentShape::isVisible() const
{
    return renderingEnabled() && strokeColor().alpha() > 0;
}

b2Segment QB2SegmentShape::segment(float metersPerPixel) const
{
    return {toMeters(m_point1, metersPerPixel), toMeters(m_point2, metersPerPixel)};
}

QString QB2SegmentShape::geometryError(float metersPerPixel) const
{
    const b2Segment scaled = segment(metersPerPixel);
    if (canConnect(scaled.point1, scaled.point2))
        return QString();
    return QStringLiteral("segment is too short, got (%1, %2) to (%3, %4)")
        .arg(m_point1.x()).arg(m_point1.y()).arg(m_point2.x()).arg(m_point2.y());
}

b2ShapeId QB2SegmentShape::createIn(b2BodyId bodyId, const b2ShapeDef &def, float metersPerPixel) const
{
    const b2Segment scaled = segment(metersPerPixel);
    return b2CreateSegmentShape(bodyId, &def, &scaled);
}

void QB2SegmentShape::paint(QPainter *painter, const QPointF &centroid, b2ShapeId shapeId, qreal ppm)
{
    if (!renderingEnabled())
        return;

    b2Segment segment = b2Shape_GetSegment(shapeId);
    QPointF p1(centroid.x() + segment.point1.x * ppm,
               centroid.y() + segment.point1.y * ppm);
    QPointF p2(centroid.x() + segment.point2.x * ppm,
               centroid.y() + segment.point2.y * ppm);

    QPen pen(strokeColor(), strokeWidth());
    painter->setPen(pen);
    painter->setBrush(Qt::NoBrush);
    painter->drawLine(p1, p2);
}

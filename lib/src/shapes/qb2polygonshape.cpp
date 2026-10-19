#include "qb2polygonshape.h"
#include <QPen>
#include <QBrush>
#include <cmath>

QB2PolygonShape::QB2PolygonShape(QObject *parent)
    : QB2Shape(parent)
{
}

QB2PolygonShape::~QB2PolygonShape()
{
}

QVector<QPointF> QB2PolygonShape::vertices() const
{
    return m_vertices;
}

void QB2PolygonShape::setVertices(const QVector<QPointF> &vertices)
{
    if (m_vertices == vertices)
        return;
    m_vertices = vertices;
    updateShape();
    emit verticesChanged();
}

void QB2PolygonShape::setRadius(qreal radius)
{
    radius = qMax(0.0, radius);
    if (qFuzzyCompare(m_radius, radius))
        return;
    m_radius = radius;
    updateShape();
    emit radiusChanged();
}

b2Polygon *QB2PolygonShape::polygon()
{
    return &m_polygon;
}

void QB2PolygonShape::updateShape()
{
    if (m_vertices.isEmpty())
        return;

    QVector<b2Vec2> points;
    for (const QPointF &p : m_vertices)
    {
        points.append({static_cast<float>(p.x()), static_cast<float>(p.y())});
    }

    b2Hull hull = b2ComputeHull(points.data(), points.size());
    m_polygon = b2MakePolygon(&hull, static_cast<float>(m_radius));
}

static QPolygonF roundedOutline(const b2Polygon &polygon, const QPointF &centroid, qreal ppm, qreal radius)
{
    const int arcSegments = 8;
    QPolygonF outline;
    for (int v = 0; v < polygon.count; ++v)
    {
        const b2Vec2 before = polygon.normals[(v + polygon.count - 1) % polygon.count];
        const b2Vec2 after = polygon.normals[v];
        const qreal from = std::atan2(before.y, before.x);
        const qreal sweep = std::atan2(before.x * after.y - before.y * after.x,
                                       before.x * after.x + before.y * after.y);
        const QPointF corner(centroid.x() + polygon.vertices[v].x * ppm,
                             centroid.y() + polygon.vertices[v].y * ppm);
        for (int k = 0; k <= arcSegments; ++k)
        {
            const qreal a = from + sweep * k / arcSegments;
            outline << corner + QPointF(std::cos(a), std::sin(a)) * radius;
        }
    }
    return outline;
}

static QPolygonF sharpOutline(const b2Polygon &polygon, const QPointF &centroid, qreal ppm, qreal shrink)
{
    QPolygonF outline;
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
        outline << QPointF(centroid.x() + vx, centroid.y() + vy);
    }
    return outline;
}

void QB2PolygonShape::paint(QPainter *painter, const QPointF &centroid, b2ShapeId shapeId, qreal ppm)
{
    if (!renderingEnabled())
        return;

    b2Polygon polygon = b2Shape_GetPolygon(shapeId);
    qreal shrink = strokeWidth() / 2.0;

    const QPolygonF qpolygon = polygon.radius > 0.0f
        ? roundedOutline(polygon, centroid, ppm, qMax(0.0, polygon.radius * ppm - shrink))
        : sharpOutline(polygon, centroid, ppm, shrink);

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

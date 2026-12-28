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
    emit verticesChanged();
    emit geometryChanged();
}

void QB2PolygonShape::setRadius(qreal radius)
{
    radius = qMax(0.0, radius);
    if (qFuzzyCompare(m_radius, radius))
        return;
    m_radius = radius;
    emit radiusChanged();
    emit geometryChanged();
}

b2Hull QB2PolygonShape::hull() const
{
    QVector<b2Vec2> points;
    points.reserve(m_vertices.size());
    for (const QPointF &p : m_vertices)
        points.append(toMeters(p, 1.0f));
    return b2ComputeHull(points.constData(), points.size());
}

QString QB2PolygonShape::geometryError(float) const
{
    for (const QPointF &p : m_vertices)
    {
        if (!qIsFinite(p.x()) || !qIsFinite(p.y()))
            return QStringLiteral("polygon has a non-finite vertex");
    }
    const b2Hull outline = hull();
    if (qIsFinite(m_radius) && b2ValidateHull(&outline))
        return QString();
    return QStringLiteral("polygon needs 3 to %1 vertices that are not collinear, got %2")
        .arg(B2_MAX_POLYGON_VERTICES).arg(m_vertices.size());
}

b2ShapeId QB2PolygonShape::createIn(b2BodyId bodyId, const b2ShapeDef &def, float metersPerPixel) const
{
    const b2Hull outline = hull();
    b2Polygon polygon = b2MakePolygon(&outline, static_cast<float>(m_radius));
    for (int i = 0; i < polygon.count; ++i)
        polygon.vertices[i] = b2MulSV(metersPerPixel, polygon.vertices[i]);
    polygon.centroid = b2MulSV(metersPerPixel, polygon.centroid);
    polygon.radius *= metersPerPixel;
    return b2CreatePolygonShape(bodyId, &def, &polygon);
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

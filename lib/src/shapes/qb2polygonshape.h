#pragma once

#include "qb2shape.h"
#include <QVector>
#include <QPointF>

class QB2PolygonShape : public QB2Shape
{
    Q_OBJECT
    Q_PROPERTY(QVector<QPointF> vertices READ vertices WRITE setVertices NOTIFY verticesChanged)
    Q_PROPERTY(qreal radius READ radius WRITE setRadius NOTIFY radiusChanged)

public:
    explicit QB2PolygonShape(QObject *parent = nullptr);
    ~QB2PolygonShape();

    QVector<QPointF> vertices() const;
    void setVertices(const QVector<QPointF> &vertices);

    qreal radius() const { return m_radius; }
    void setRadius(qreal radius);

    QString geometryError(float metersPerPixel) const override;
    b2ShapeId createIn(b2BodyId bodyId, const b2ShapeDef &def, float metersPerPixel) const override;
    void paint(QPainter *painter, const QPointF &centroid, b2ShapeId shapeId, qreal ppm) override;

signals:
    void verticesChanged();
    void radiusChanged();

private:
    b2Hull hull() const;

    QVector<QPointF> m_vertices;
    qreal m_radius = 0.0;
};

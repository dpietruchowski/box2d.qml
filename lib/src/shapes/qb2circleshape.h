#pragma once

#include "qb2shape.h"

class QB2CircleShape : public QB2Shape
{
    Q_OBJECT
    Q_PROPERTY(qreal radius READ radius WRITE setRadius NOTIFY radiusChanged)

public:
    explicit QB2CircleShape(QObject *parent = nullptr);
    ~QB2CircleShape();

    qreal radius() const;
    void setRadius(qreal radius);

    QString geometryError(float metersPerPixel) const override;
    b2ShapeId createIn(b2BodyId bodyId, const b2ShapeDef &def, float metersPerPixel) const override;
    void paint(QPainter *painter, const QPointF &centroid, b2ShapeId shapeId, qreal ppm) override;

signals:
    void radiusChanged();

private:
    qreal m_radius = 1.0;
};

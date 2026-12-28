#pragma once

#include "qb2collider.h"
#include "shapes/qb2shape.h"

class QB2Fixture : public QB2Collider
{
    Q_OBJECT
    Q_PROPERTY(QB2Shape *shape READ shape WRITE setShape NOTIFY shapeChanged)
    Q_PROPERTY(qreal density READ density WRITE setDensity NOTIFY densityChanged)
    Q_PROPERTY(bool sensor READ sensor WRITE setSensor NOTIFY sensorChanged)

public:
    explicit QB2Fixture(QObject *parent = nullptr);
    ~QB2Fixture();

    QB2Shape *shape() const { return m_shape; }
    void setShape(QB2Shape *shape);

    qreal density() const { return m_density; }
    void setDensity(qreal density);

    bool sensor() const { return m_sensor; }
    void setSensor(bool sensor);

    b2ShapeId shapeId() const { return m_shapeId; }

signals:
    void shapeChanged();
    void densityChanged();
    void sensorChanged();

protected:
    QList<b2ShapeId> shapeIds() const override;
    void createShapes(b2BodyId bodyId, float metersPerPixel) override;
    void destroyShapes() override;

private:
    void repaintBody();

    b2ShapeId m_shapeId;
    QPointer<QB2Shape> m_shape;
    qreal m_density = 1.0;
    bool m_sensor = false;
};

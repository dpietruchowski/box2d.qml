#include "qb2fixture.h"
#include "qb2body.h"
#include <QQmlInfo>

QB2Fixture::QB2Fixture(QObject *parent)
    : QB2Collider(parent), m_shapeId(b2_nullShapeId)
{
}

QB2Fixture::~QB2Fixture()
{
    destroyShapes();
}

void QB2Fixture::setShape(QB2Shape *shape)
{
    if (m_shape == shape)
        return;
    if (m_shape)
        disconnect(m_shape, nullptr, this, nullptr);
    m_shape = shape;
    if (m_shape)
    {
        m_shape->setParent(this);
        connect(m_shape, &QB2Shape::geometryChanged, this, &QB2Fixture::rebuild);
        connect(m_shape, &QB2Shape::appearanceChanged, this, &QB2Fixture::repaintBody);
        connect(m_shape, &QObject::destroyed, this, &QB2Fixture::rebuild);
    }
    rebuild();
    emit shapeChanged();
}

void QB2Fixture::setDensity(qreal density)
{
    if (qFuzzyCompare(m_density, density))
        return;
    m_density = density;
    for (const b2ShapeId &id : shapeIds())
        b2Shape_SetDensity(id, static_cast<float>(density), true);
    emit densityChanged();
}

void QB2Fixture::setSensor(bool sensor)
{
    if (m_sensor == sensor)
        return;
    m_sensor = sensor;
    rebuild();
    emit sensorChanged();
}

void QB2Fixture::repaintBody()
{
    if (body())
        body()->update();
}

QList<b2ShapeId> QB2Fixture::shapeIds() const
{
    if (!b2Shape_IsValid(m_shapeId))
        return {};
    return {m_shapeId};
}

void QB2Fixture::createShapes(b2BodyId bodyId, float metersPerPixel)
{
    if (!m_shape)
        return;

    const QString error = m_shape->geometryError(metersPerPixel);
    if (!error.isEmpty())
    {
        qmlWarning(m_shape) << "Shape not created: " << error;
        return;
    }

    b2ShapeDef shapeDef = b2DefaultShapeDef();
    shapeDef.density = static_cast<float>(m_density);
    shapeDef.isSensor = m_sensor;
    // Sensor events must be enabled on visitor shapes too, otherwise
    // sensors never see them overlap.
    shapeDef.enableSensorEvents = true;
    shapeDef.userData = shapeUserData();
    shapeDef.filter = filter();
    shapeDef.material = surfaceMaterial();
    m_shapeId = m_shape->createIn(bodyId, shapeDef, metersPerPixel);
}

void QB2Fixture::destroyShapes()
{
    if (b2Shape_IsValid(m_shapeId))
        b2DestroyShape(m_shapeId, true);
    m_shapeId = b2_nullShapeId;
}

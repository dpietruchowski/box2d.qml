#include "qb2collider.h"
#include "qb2body.h"
#include "qb2world.h"

QB2Collider::QB2Collider(QObject *parent)
    : QObject(parent)
{
}

QB2Collider::~QB2Collider()
{
    if (m_body)
        m_body->shapesChanged();
}

QB2Collider *QB2Collider::fromShape(b2ShapeId shapeId)
{
    if (!b2Shape_IsValid(shapeId))
        return nullptr;
    return static_cast<QB2Collider *>(b2Shape_GetUserData(shapeId));
}

QB2Body *QB2Collider::body() const
{
    return m_body;
}

void QB2Collider::setFriction(qreal friction)
{
    if (qFuzzyCompare(m_friction, friction))
        return;
    m_friction = friction;
    for (const b2ShapeId &id : shapeIds())
        b2Shape_SetFriction(id, static_cast<float>(friction));
    emit frictionChanged();
}

void QB2Collider::setRestitution(qreal restitution)
{
    if (qFuzzyCompare(m_restitution, restitution))
        return;
    m_restitution = restitution;
    for (const b2ShapeId &id : shapeIds())
        b2Shape_SetRestitution(id, static_cast<float>(restitution));
    emit restitutionChanged();
}

void QB2Collider::setEnableContactEvents(bool enable)
{
    if (m_enableContactEvents == enable)
        return;
    m_enableContactEvents = enable;
    for (const b2ShapeId &id : shapeIds())
        b2Shape_EnableContactEvents(id, enable);
    emit enableContactEventsChanged();
}

void QB2Collider::setEnableHitEvents(bool enable)
{
    if (m_enableHitEvents == enable)
        return;
    m_enableHitEvents = enable;
    for (const b2ShapeId &id : shapeIds())
        b2Shape_EnableHitEvents(id, enable);
    emit enableHitEventsChanged();
}

void QB2Collider::setCategories(int categories)
{
    if (m_categories == categories)
        return;
    m_categories = categories;
    applyFilter();
    emit categoriesChanged();
}

void QB2Collider::setCollidesWith(int collidesWith)
{
    if (m_collidesWith == collidesWith)
        return;
    m_collidesWith = collidesWith;
    applyFilter();
    emit collidesWithChanged();
}

void QB2Collider::applyFilter()
{
    for (const b2ShapeId &id : shapeIds())
        b2Shape_SetFilter(id, filter());
}

b2Filter QB2Collider::filter() const
{
    b2Filter filter = b2DefaultFilter();
    filter.categoryBits = static_cast<quint32>(m_categories);
    filter.maskBits = static_cast<quint32>(m_collidesWith);
    return filter;
}

b2SurfaceMaterial QB2Collider::surfaceMaterial() const
{
    b2SurfaceMaterial material = b2DefaultSurfaceMaterial();
    material.friction = static_cast<float>(m_friction);
    material.restitution = static_cast<float>(m_restitution);
    return material;
}

void QB2Collider::notifyBeginContact(QB2Collider *other)
{
    emit beginContact(other);
    if (m_body)
        emit m_body->beginContact(this, other);
}

void QB2Collider::notifyEndContact(QB2Collider *other)
{
    emit endContact(other);
    if (m_body)
        emit m_body->endContact(this, other);
}

void QB2Collider::notifyHit(QB2Collider *other, const QVector2D &point,
                            const QVector2D &normal, qreal approachSpeed)
{
    emit hit(other, point, normal, approachSpeed);
    if (m_body)
        emit m_body->hit(this, other, point, normal, approachSpeed);
}

void QB2Collider::classBegin()
{
}

void QB2Collider::componentComplete()
{
    m_componentComplete = true;

    for (QObject *p = parent(); p && !m_body; p = p->parent())
        m_body = qobject_cast<QB2Body *>(p);

    if (!m_body)
    {
        qFatal("%s must be a child of Body", metaObject()->className());
        return;
    }

    if (b2Body_IsValid(m_body->bodyId()))
        rebuild();
    else
        connect(m_body, &QB2Body::bodyReady, this, &QB2Collider::rebuild);
}

void QB2Collider::rebuild()
{
    if (!m_componentComplete || !m_body || !b2Body_IsValid(m_body->bodyId()))
        return;

    destroyShapes();
    createShapes(m_body->bodyId(), static_cast<float>(1.0 / m_body->world()->pixelsPerMeter()));
    for (const b2ShapeId &id : shapeIds())
    {
        b2Shape_EnableContactEvents(id, m_enableContactEvents);
        b2Shape_EnableHitEvents(id, m_enableHitEvents);
    }
    m_body->shapesChanged();
}

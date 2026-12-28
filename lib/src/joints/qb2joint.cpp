#include "qb2joint.h"
#include "../qb2body.h"
#include "../qb2world.h"

QB2Joint::QB2Joint(QObject *parent)
    : QObject(parent), m_jointId(b2_nullJointId)
{
}

QB2Joint::~QB2Joint()
{
    if (b2Joint_IsValid(m_jointId))
    {
        b2DestroyJoint(m_jointId, true);
    }
}

void QB2Joint::setBodyA(QB2Body *body)
{
    if (m_bodyA == body)
        return;
    m_bodyA = body;
    emit bodyAChanged();
}

void QB2Joint::setBodyB(QB2Body *body)
{
    if (m_bodyB == body)
        return;
    m_bodyB = body;
    emit bodyBChanged();
}

void QB2Joint::setCollideConnected(bool collide)
{
    if (m_collideConnected == collide)
        return;
    m_collideConnected = collide;
    emit collideConnectedChanged();
}

void QB2Joint::setConstraintHertz(qreal hertz)
{
    if (qFuzzyCompare(m_constraintHertz, hertz))
        return;
    m_constraintHertz = hertz;
    applyConstraintTuning();
    emit constraintTuningChanged();
}

void QB2Joint::setConstraintDampingRatio(qreal ratio)
{
    if (qFuzzyCompare(m_constraintDampingRatio, ratio))
        return;
    m_constraintDampingRatio = ratio;
    applyConstraintTuning();
    emit constraintTuningChanged();
}

void QB2Joint::applyConstraintTuning()
{
    if (b2Joint_IsValid(m_jointId))
        b2Joint_SetConstraintTuning(m_jointId, static_cast<float>(m_constraintHertz),
                                    static_cast<float>(m_constraintDampingRatio));
}

void QB2Joint::classBegin()
{
}

void QB2Joint::componentComplete()
{
    m_componentComplete = true;

    if (!m_world)
    {
        // Auto-find World in parent hierarchy
        QObject *obj = parent();
        while (obj)
        {
            if (auto *world = qobject_cast<QB2World *>(obj))
            {
                m_world = world;
                break;
            }
            obj = obj->parent();
        }
    }

    if (!m_world)
    {
        for (QB2Body *body : {m_bodyA, m_bodyB})
        {
            for (QQuickItem *item = body ? body->parentItem() : nullptr; item && !m_world; item = item->parentItem())
                m_world = qobject_cast<QB2World *>(item);
            if (m_world)
                break;
        }
    }

    if (!m_world)
    {
        qFatal("Joint must be a child of World");
        return;
    }

    if (!m_bodyA || !m_bodyB)
    {
        qWarning("Joint requires both bodyA and bodyB");
        return;
    }

    for (QB2Body *body : {m_bodyA, m_bodyB})
        connect(body, &QB2Body::bodyReady, this, &QB2Joint::tryCreateJoint);
    tryCreateJoint();
}

void QB2Joint::tryCreateJoint()
{
    if (b2Joint_IsValid(m_jointId) || !m_bodyA || !m_bodyB)
        return;
    if (!b2Body_IsValid(m_bodyA->bodyId()) || !b2Body_IsValid(m_bodyB->bodyId()))
        return;
    m_jointId = createJoint(m_world->worldId());
    applyConstraintTuning();
    b2Joint_WakeBodies(m_jointId);
    emit jointReady();
}

void QB2Joint::setBodies(b2JointDef &def) const
{
    def.bodyIdA = m_bodyA->bodyId();
    def.bodyIdB = m_bodyB->bodyId();
    def.collideConnected = m_collideConnected;
}

void QB2Joint::setFrames(b2JointDef &def, const QPointF &anchorA, float angleA,
                         const QPointF &anchorB, float angleB) const
{
    const float metersPerPixel = static_cast<float>(1.0 / m_world->pixelsPerMeter());
    def.localFrameA.p = {static_cast<float>(anchorA.x()) * metersPerPixel,
                         static_cast<float>(anchorA.y()) * metersPerPixel};
    def.localFrameA.q = b2MakeRot(angleA);
    def.localFrameB.p = {static_cast<float>(anchorB.x()) * metersPerPixel,
                         static_cast<float>(anchorB.y()) * metersPerPixel};
    def.localFrameB.q = b2MakeRot(angleB);
}

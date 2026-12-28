#include "qb2weldjoint.h"

QB2WeldJoint::QB2WeldJoint(QObject *parent)
    : QB2Joint(parent)
{
}

QB2WeldJoint::~QB2WeldJoint()
{
}

void QB2WeldJoint::setLocalAnchorA(const QPointF &anchor)
{
    if (m_localAnchorA == anchor)
        return;
    m_localAnchorA = anchor;
    emit localAnchorAChanged();
}

void QB2WeldJoint::setLocalAnchorB(const QPointF &anchor)
{
    if (m_localAnchorB == anchor)
        return;
    m_localAnchorB = anchor;
    emit localAnchorBChanged();
}

void QB2WeldJoint::setReferenceAngle(qreal angle)
{
    if (qFuzzyCompare(m_referenceAngle, angle))
        return;
    m_referenceAngle = angle;
    emit referenceAngleChanged();
}

void QB2WeldJoint::setLinearHertz(qreal hertz)
{
    if (qFuzzyCompare(m_linearHertz, hertz))
        return;
    m_linearHertz = hertz;
    if (b2Joint_IsValid(m_jointId))
        b2WeldJoint_SetLinearHertz(m_jointId, hertz);
    emit linearHertzChanged();
}

void QB2WeldJoint::setLinearDampingRatio(qreal ratio)
{
    if (qFuzzyCompare(m_linearDampingRatio, ratio))
        return;
    m_linearDampingRatio = ratio;
    if (b2Joint_IsValid(m_jointId))
        b2WeldJoint_SetLinearDampingRatio(m_jointId, ratio);
    emit linearDampingRatioChanged();
}

void QB2WeldJoint::setAngularHertz(qreal hertz)
{
    if (qFuzzyCompare(m_angularHertz, hertz))
        return;
    m_angularHertz = hertz;
    if (b2Joint_IsValid(m_jointId))
        b2WeldJoint_SetAngularHertz(m_jointId, hertz);
    emit angularHertzChanged();
}

void QB2WeldJoint::setAngularDampingRatio(qreal ratio)
{
    if (qFuzzyCompare(m_angularDampingRatio, ratio))
        return;
    m_angularDampingRatio = ratio;
    if (b2Joint_IsValid(m_jointId))
        b2WeldJoint_SetAngularDampingRatio(m_jointId, ratio);
    emit angularDampingRatioChanged();
}

b2JointId QB2WeldJoint::createJoint(b2WorldId worldId)
{
    b2WeldJointDef jointDef = b2DefaultWeldJointDef();
    setBodies(jointDef.base);
    setFrames(jointDef.base, m_localAnchorA, static_cast<float>(m_referenceAngle), m_localAnchorB, 0.0f);

    jointDef.linearHertz = m_linearHertz;
    jointDef.linearDampingRatio = m_linearDampingRatio;
    jointDef.angularHertz = m_angularHertz;
    jointDef.angularDampingRatio = m_angularDampingRatio;

    return b2CreateWeldJoint(worldId, &jointDef);
}

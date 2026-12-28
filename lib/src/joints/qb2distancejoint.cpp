#include "qb2distancejoint.h"

QB2DistanceJoint::QB2DistanceJoint(QObject *parent)
    : QB2Joint(parent)
{
}

QB2DistanceJoint::~QB2DistanceJoint()
{
}

void QB2DistanceJoint::setLocalAnchorA(const QPointF &anchor)
{
    if (m_localAnchorA == anchor)
        return;
    m_localAnchorA = anchor;
    emit localAnchorAChanged();
}

void QB2DistanceJoint::setLocalAnchorB(const QPointF &anchor)
{
    if (m_localAnchorB == anchor)
        return;
    m_localAnchorB = anchor;
    emit localAnchorBChanged();
}

void QB2DistanceJoint::setLength(qreal length)
{
    if (qFuzzyCompare(m_length, length))
        return;
    m_length = length;
    if (b2Joint_IsValid(m_jointId))
        b2DistanceJoint_SetLength(m_jointId, length);
    emit lengthChanged();
}

void QB2DistanceJoint::setMinLength(qreal length)
{
    if (qFuzzyCompare(m_minLength, length))
        return;
    m_minLength = length;
    if (b2Joint_IsValid(m_jointId))
        b2DistanceJoint_SetLengthRange(m_jointId, m_minLength, m_maxLength);
    emit minLengthChanged();
}

void QB2DistanceJoint::setMaxLength(qreal length)
{
    if (qFuzzyCompare(m_maxLength, length))
        return;
    m_maxLength = length;
    if (b2Joint_IsValid(m_jointId))
        b2DistanceJoint_SetLengthRange(m_jointId, m_minLength, m_maxLength);
    emit maxLengthChanged();
}

void QB2DistanceJoint::setHertz(qreal hertz)
{
    if (qFuzzyCompare(m_hertz, hertz))
        return;
    m_hertz = hertz;
    if (b2Joint_IsValid(m_jointId))
        b2DistanceJoint_SetSpringHertz(m_jointId, m_hertz);
    emit hertzChanged();
}

void QB2DistanceJoint::setDampingRatio(qreal ratio)
{
    if (qFuzzyCompare(m_dampingRatio, ratio))
        return;
    m_dampingRatio = ratio;
    if (b2Joint_IsValid(m_jointId))
        b2DistanceJoint_SetSpringDampingRatio(m_jointId, m_dampingRatio);
    emit dampingRatioChanged();
}

b2JointId QB2DistanceJoint::createJoint(b2WorldId worldId)
{
    b2DistanceJointDef jointDef = b2DefaultDistanceJointDef();
    setBodies(jointDef.base);
    setFrames(jointDef.base, m_localAnchorA, 0.0f, m_localAnchorB, 0.0f);

    jointDef.length = m_length;
    jointDef.enableSpring = (m_hertz > 0.0);
    jointDef.hertz = m_hertz;
    jointDef.dampingRatio = m_dampingRatio;
    jointDef.enableLimit = (m_minLength > 0.0 || m_maxLength < std::numeric_limits<float>::max());
    jointDef.minLength = m_minLength;
    jointDef.maxLength = m_maxLength;

    return b2CreateDistanceJoint(worldId, &jointDef);
}

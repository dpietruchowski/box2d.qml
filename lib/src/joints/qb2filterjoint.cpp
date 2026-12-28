#include "qb2filterjoint.h"

QB2FilterJoint::QB2FilterJoint(QObject *parent)
    : QB2Joint(parent)
{
}

QB2FilterJoint::~QB2FilterJoint()
{
}

b2JointId QB2FilterJoint::createJoint(b2WorldId worldId)
{
    b2FilterJointDef jointDef = b2DefaultFilterJointDef();
    setBodies(jointDef.base);

    return b2CreateFilterJoint(worldId, &jointDef);
}

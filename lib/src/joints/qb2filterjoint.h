#pragma once

#include "qb2joint.h"

class QB2FilterJoint : public QB2Joint
{
    Q_OBJECT

public:
    explicit QB2FilterJoint(QObject *parent = nullptr);
    ~QB2FilterJoint();

protected:
    b2JointId createJoint(b2WorldId worldId) override;
};

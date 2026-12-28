#pragma once

#include <QObject>
#include <QPointF>
#include <QQmlParserStatus>
#include <box2d/box2d.h>

// Forward declaration
class QB2World;

// Need complete type for Q_PROPERTY pointers
#include "../qb2body.h"

class QB2Joint : public QObject, public QQmlParserStatus
{
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(QB2Body *bodyA READ bodyA WRITE setBodyA NOTIFY bodyAChanged)
    Q_PROPERTY(QB2Body *bodyB READ bodyB WRITE setBodyB NOTIFY bodyBChanged)
    Q_PROPERTY(bool collideConnected READ collideConnected WRITE setCollideConnected NOTIFY collideConnectedChanged)
    Q_PROPERTY(qreal constraintHertz READ constraintHertz WRITE setConstraintHertz NOTIFY constraintTuningChanged)
    Q_PROPERTY(qreal constraintDampingRatio READ constraintDampingRatio WRITE setConstraintDampingRatio NOTIFY constraintTuningChanged)

public:
    explicit QB2Joint(QObject *parent = nullptr);
    virtual ~QB2Joint();

    QB2Body *bodyA() const { return m_bodyA; }
    void setBodyA(QB2Body *body);

    QB2Body *bodyB() const { return m_bodyB; }
    void setBodyB(QB2Body *body);

    bool collideConnected() const { return m_collideConnected; }
    void setCollideConnected(bool collide);

    qreal constraintHertz() const { return m_constraintHertz; }
    void setConstraintHertz(qreal hertz);

    qreal constraintDampingRatio() const { return m_constraintDampingRatio; }
    void setConstraintDampingRatio(qreal ratio);

    b2JointId jointId() const { return m_jointId; }

    void classBegin() override;
    void componentComplete() override;

signals:
    void bodyAChanged();
    void bodyBChanged();
    void collideConnectedChanged();
    void constraintTuningChanged();
    void jointReady();

protected:
    virtual b2JointId createJoint(b2WorldId worldId) = 0;
    void setBodies(b2JointDef &def) const;
    void setFrames(b2JointDef &def, const QPointF &anchorA, float angleA,
                   const QPointF &anchorB, float angleB) const;

    b2JointId m_jointId;

private:
    void tryCreateJoint();
    void applyConstraintTuning();

    QB2World *m_world = nullptr;
    QB2Body *m_bodyA = nullptr;
    QB2Body *m_bodyB = nullptr;
    bool m_collideConnected = false;
    qreal m_constraintHertz = 60.0;
    qreal m_constraintDampingRatio = 2.0;
    bool m_componentComplete = false;
};

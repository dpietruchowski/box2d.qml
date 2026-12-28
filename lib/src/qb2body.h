#pragma once

#include <QHash>
#include <QPointer>
#include <QQuickPaintedItem>
#include <QTransform>
#include <QVector2D>
#include <QQmlListProperty>
#include <box2d/box2d.h>

class QB2Collider;
class QB2Fixture;
class QB2World;

class QB2Body : public QQuickPaintedItem
{
    Q_OBJECT
    Q_PROPERTY(QVector2D position READ position WRITE setPosition NOTIFY positionChanged)
    Q_PROPERTY(QVector2D worldPosition READ worldPosition NOTIFY positionChanged)
    Q_PROPERTY(qreal angle READ angle WRITE setAngle NOTIFY angleChanged)
    Q_PROPERTY(QVector2D velocity READ velocity WRITE setVelocity NOTIFY velocityChanged)
    Q_PROPERTY(qreal angularVelocity READ angularVelocity WRITE setAngularVelocity NOTIFY angularVelocityChanged)
    Q_PROPERTY(qreal linearDamping READ linearDamping WRITE setLinearDamping NOTIFY linearDampingChanged)
    Q_PROPERTY(qreal angularDamping READ angularDamping WRITE setAngularDamping NOTIFY angularDampingChanged)
    Q_PROPERTY(BodyType type READ type WRITE setType NOTIFY typeChanged)
    Q_PROPERTY(bool showBoundingBox READ showBoundingBox WRITE setShowBoundingBox NOTIFY showBoundingBoxChanged)
    Q_PROPERTY(bool showShape READ showShape WRITE setShowShape NOTIFY showShapeChanged)
    Q_PROPERTY(bool bullet READ bullet WRITE setBullet NOTIFY bulletChanged)
    Q_PROPERTY(bool simulated READ simulated WRITE setSimulated NOTIFY simulatedChanged)
    Q_PROPERTY(QQmlListProperty<QB2Fixture> fixtures READ fixtures)

public:
    enum BodyType
    {
        Static = b2_staticBody,
        Kinematic = b2_kinematicBody,
        Dynamic = b2_dynamicBody
    };
    Q_ENUM(BodyType)

    struct ParentFrame
    {
        QTransform fromWorld;
        qreal angle = 0.0;
        QVector2D offset{0.0f, 0.0f};
    };
    using ParentFrames = QHash<QQuickItem *, ParentFrame>;

    explicit QB2Body(QQuickItem *parent = nullptr);
    ~QB2Body();

    QVector2D position() const;
    void setPosition(const QVector2D &position);
    QVector2D worldPosition() const { return position() + physicsOffset(); }

    qreal angle() const;
    void setAngle(qreal angle);

    QVector2D velocity() const;
    void setVelocity(const QVector2D &velocity);

    qreal angularVelocity() const;
    void setAngularVelocity(qreal omega);

    qreal linearDamping() const;
    void setLinearDamping(qreal damping);

    qreal angularDamping() const;
    void setAngularDamping(qreal damping);

    BodyType type() const;
    void setType(BodyType type);

    bool showBoundingBox() const;
    void setShowBoundingBox(bool show);

    bool showShape() const;
    void setShowShape(bool show);

    bool bullet() const;
    void setBullet(bool bullet);

    bool simulated() const;
    void setSimulated(bool simulated);

    void paint(QPainter *painter) override;

    QQmlListProperty<QB2Fixture> fixtures();

    b2BodyId bodyId() const { return m_bodyId; }
    QB2World *world() const { return m_world; }
    void shapesChanged();
    void onMoved(ParentFrames &frames);

    void classBegin() override;
    void componentComplete() override;

protected:
    QSGNode *updatePaintNode(QSGNode *oldNode, UpdatePaintNodeData *data) override;

signals:
    void positionChanged();
    void angleChanged();
    void velocityChanged();
    void angularVelocityChanged();
    void linearDampingChanged();
    void angularDampingChanged();
    void typeChanged();
    void bodyReady();
    void showBoundingBoxChanged();
    void showShapeChanged();
    void bulletChanged();
    void simulatedChanged();
    void beginContact(QB2Collider *own, QB2Collider *other);
    void endContact(QB2Collider *own, QB2Collider *other);
    void hit(QB2Collider *own, QB2Collider *other, QVector2D point, QVector2D normal, qreal approachSpeed);

private:
    QVector2D physicsOffset() const;
    ParentFrame parentFrame() const;
    bool drawsAnything() const;
    bool ancestorsSimulated() const;
    void createBody();
    void updateTransform();
    void updateTransform(ParentFrames &frames);
    void onXYChanged();
    void watchAncestors();
    void onAncestorChanged();
    void updateBoundingBox();

    static void appendFixture(QQmlListProperty<QB2Fixture> *list, QB2Fixture *fixture);
    static qsizetype fixtureCount(QQmlListProperty<QB2Fixture> *list);
    static QB2Fixture *fixture(QQmlListProperty<QB2Fixture> *list, qsizetype index);
    static void clearFixtures(QQmlListProperty<QB2Fixture> *list);

    b2BodyId m_bodyId;
    QB2World *m_world = nullptr;
    QVector2D m_position{0.0f, 0.0f};
    qreal m_angle = 0.0;
    QVector2D m_velocity{0.0f, 0.0f};
    qreal m_angularVelocity = 0.0;
    BodyType m_type = Dynamic;
    QList<QB2Fixture *> m_fixtures;
    bool m_componentComplete = false;
    bool m_updatingTransform = false;
    bool m_showBoundingBox = false;
    bool m_showShape = true;
    bool m_bullet = false;
    bool m_simulated = true;
    bool m_transformValid = false;
    bool m_refreshQueued = false;
    bool m_shapesQueued = false;
    QList<QPointer<QQuickItem>> m_watched;
    qreal m_bbOffsetX = 0.0;
    qreal m_bbOffsetY = 0.0;
    b2Vec2 m_lastPosition = {0.0f, 0.0f};
    b2Rot m_lastRotation = {1.0f, 0.0f};
    qreal m_linearDamping = 0.0;
    qreal m_angularDamping = 0.0;
};

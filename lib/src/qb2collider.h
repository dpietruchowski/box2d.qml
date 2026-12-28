#pragma once

#include <QList>
#include <QObject>
#include <QPointer>
#include <QQmlParserStatus>
#include <QVector2D>
#include <box2d/box2d.h>

class QB2Body;

class QB2Collider : public QObject, public QQmlParserStatus
{
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(qreal friction READ friction WRITE setFriction NOTIFY frictionChanged)
    Q_PROPERTY(qreal restitution READ restitution WRITE setRestitution NOTIFY restitutionChanged)
    Q_PROPERTY(bool enableContactEvents READ enableContactEvents WRITE setEnableContactEvents NOTIFY enableContactEventsChanged)
    Q_PROPERTY(bool enableHitEvents READ enableHitEvents WRITE setEnableHitEvents NOTIFY enableHitEventsChanged)
    Q_PROPERTY(int categories READ categories WRITE setCategories NOTIFY categoriesChanged)
    Q_PROPERTY(int collidesWith READ collidesWith WRITE setCollidesWith NOTIFY collidesWithChanged)
    Q_PROPERTY(QB2Body *body READ body CONSTANT)

public:
    explicit QB2Collider(QObject *parent = nullptr);
    ~QB2Collider();

    static QB2Collider *fromShape(b2ShapeId shapeId);

    qreal friction() const { return m_friction; }
    void setFriction(qreal friction);

    qreal restitution() const { return m_restitution; }
    void setRestitution(qreal restitution);

    bool enableContactEvents() const { return m_enableContactEvents; }
    void setEnableContactEvents(bool enable);

    bool enableHitEvents() const { return m_enableHitEvents; }
    void setEnableHitEvents(bool enable);

    int categories() const { return m_categories; }
    void setCategories(int categories);

    int collidesWith() const { return m_collidesWith; }
    void setCollidesWith(int collidesWith);

    QB2Body *body() const;

    void notifyBeginContact(QB2Collider *other);
    void notifyEndContact(QB2Collider *other);
    void notifyHit(QB2Collider *other, const QVector2D &point,
                   const QVector2D &normal, qreal approachSpeed);

    void classBegin() override;
    void componentComplete() override;

signals:
    void frictionChanged();
    void restitutionChanged();
    void enableContactEventsChanged();
    void enableHitEventsChanged();
    void categoriesChanged();
    void collidesWithChanged();
    void beginContact(QB2Collider *other);
    void endContact(QB2Collider *other);
    void hit(QB2Collider *other, QVector2D point, QVector2D normal, qreal approachSpeed);

protected:
    virtual QList<b2ShapeId> shapeIds() const = 0;
    virtual void createShapes(b2BodyId bodyId, float metersPerPixel) = 0;
    virtual void destroyShapes() = 0;

    void rebuild();
    void *shapeUserData() { return this; }
    b2SurfaceMaterial surfaceMaterial() const;
    b2Filter filter() const;

private:
    void applyFilter();

    QPointer<QB2Body> m_body;
    qreal m_friction = 0.3;
    qreal m_restitution = 0.0;
    int m_categories = 1;
    int m_collidesWith = -1;
    bool m_enableContactEvents = true;
    bool m_enableHitEvents = false;
    bool m_componentComplete = false;
};

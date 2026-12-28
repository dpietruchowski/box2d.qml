#include "qb2body.h"
#include "qb2world.h"
#include "qb2fixture.h"
#include "shapes/qb2shape.h"
#include <QImage>
#include <QPainter>
#include <QPen>
#include <QQmlInfo>
#include <QQuickWindow>
#include <QSGImageNode>
#include <QSGRendererInterface>
#include <QtMath>
#include <QTimer>
#include <QVarLengthArray>
#include <algorithm>
#include <limits>

namespace {

bool isFinite(const QVector2D &v)
{
    return qIsFinite(v.x()) && qIsFinite(v.y());
}

QVarLengthArray<b2BodyId, 4> jointedKinematics(b2BodyId bodyId)
{
    QVarLengthArray<b2BodyId, 4> kinematics;
    const int count = b2Body_GetJointCount(bodyId);
    if (count == 0)
        return kinematics;
    QVarLengthArray<b2JointId, 4> joints(count);
    b2Body_GetJoints(bodyId, joints.data(), count);
    const auto add = [&kinematics](b2BodyId id)
    {
        if (b2Body_GetType(id) != b2_kinematicBody)
            return;
        for (const b2BodyId &known : kinematics)
            if (B2_ID_EQUALS(known, id))
                return;
        kinematics.append(id);
    };
    for (const b2JointId &joint : joints)
    {
        add(b2Joint_GetBodyA(joint));
        add(b2Joint_GetBodyB(joint));
    }
    return kinematics;
}

template <typename Change>
void changeJointed(b2BodyId bodyId, Change change)
{
    const auto kinematics = jointedKinematics(bodyId);
    for (const b2BodyId &id : kinematics)
        b2Body_SetType(id, b2_dynamicBody);
    change(bodyId);
    for (const b2BodyId &id : kinematics)
        b2Body_SetType(id, b2_kinematicBody);
}

void disableBody(b2BodyId bodyId)
{
    changeJointed(bodyId, b2Body_Disable);
}

void enableBody(b2BodyId bodyId)
{
    changeJointed(bodyId, b2Body_Enable);
}

}

QB2Body::QB2Body(QQuickItem *parent)
    : QQuickPaintedItem(parent), m_bodyId(b2_nullBodyId)
{
    setAntialiasing(true);
    connect(this, &QQuickItem::xChanged, this, &QB2Body::onXYChanged);
    connect(this, &QQuickItem::yChanged, this, &QB2Body::onXYChanged);
    connect(this, &QQuickItem::parentChanged, this, [this]()
            {
                if (!m_world || !b2Body_IsValid(m_bodyId))
                    return;
                watchAncestors();
                onAncestorChanged();
            });
}

QB2Body::~QB2Body()
{
    if (b2Body_IsValid(m_bodyId))
    {
        b2DestroyBody(m_bodyId);
    }
}

void QB2Body::classBegin()
{
}

void QB2Body::componentComplete()
{
    QQuickItem::componentComplete();
    m_componentComplete = true;

    if (!m_world)
    {
        // Auto-find World in parent hierarchy
        QQuickItem *item = parentItem();
        while (item)
        {
            if (auto *world = qobject_cast<QB2World *>(item))
            {
                m_world = world;
                break;
            }
            item = item->parentItem();
        }
    }

    if (!m_world)
    {
        qFatal("Body must be a child of World");
        return;
    }

    if (b2World_IsValid(m_world->worldId()))
    {
        createBody();
    }
    else
    {
        connect(m_world, &QB2World::worldReady, this, &QB2Body::createBody);
    }
}

QVector2D QB2Body::physicsOffset() const
{
    QVector2D total(0.0f, 0.0f);
    for (QQuickItem *p = parentItem(); p && p != static_cast<QQuickItem *>(m_world); p = p->parentItem())
    {
        const QVariant value = p->property("physicsOffset");
        if (value.canConvert<QVector2D>())
            total += value.value<QVector2D>();
    }
    return total;
}

QB2Body::ParentFrame QB2Body::parentFrame() const
{
    ParentFrame frame;
    QQuickItem *par = parentItem();
    if (!par || par == static_cast<QQuickItem *>(m_world))
        return frame;
    frame.fromWorld = m_world->itemTransform(par, nullptr);
    for (QQuickItem *p = par; p && p != static_cast<QQuickItem *>(m_world); p = p->parentItem())
        frame.angle += p->rotation();
    frame.offset = physicsOffset();
    return frame;
}

bool QB2Body::ancestorsSimulated() const
{
    for (QQuickItem *p = parentItem(); p && p != static_cast<QQuickItem *>(m_world); p = p->parentItem())
    {
        const QVariant value = p->property("simulated");
        if (value.metaType().id() == QMetaType::Bool && !value.toBool())
            return false;
    }
    return true;
}

void QB2Body::createBody()
{
    if (!m_world || !m_componentComplete)
        return;

    if (b2Body_IsValid(m_bodyId))
        return;

    if (!b2World_IsValid(m_world->worldId()))
        return;

    const qreal ppm = m_world->pixelsPerMeter();
    const QVector2D origin = m_position + physicsOffset();
    if (!isFinite(origin) || !qIsFinite(m_angle))
    {
        qmlWarning(this) << "Body not created, non-finite position" << m_position
                         << "offset" << physicsOffset() << "angle" << m_angle;
        return;
    }
    b2BodyDef bodyDef = b2DefaultBodyDef();
    bodyDef.type = static_cast<b2BodyType>(m_type);
    bodyDef.position = {static_cast<float>(origin.x() / ppm),
                        static_cast<float>(origin.y() / ppm)};
    bodyDef.rotation = b2MakeRot(static_cast<float>(m_angle));
    bodyDef.linearVelocity = {static_cast<float>(m_velocity.x() / ppm),
                              static_cast<float>(m_velocity.y() / ppm)};
    bodyDef.angularVelocity = static_cast<float>(m_angularVelocity);
    bodyDef.isBullet = m_bullet;
    bodyDef.userData = this;
    bodyDef.linearDamping = static_cast<float>(m_linearDamping);
    bodyDef.angularDamping = static_cast<float>(m_angularDamping);
    m_bodyId = b2CreateBody(m_world->worldId(), &bodyDef);

    const bool requested = m_simulated;
    m_simulated = true;
    updateTransform();

    m_simulated = requested && ancestorsSimulated();
    if (!m_simulated)
    {
        disableBody(m_bodyId);
        if (requested)
            emit simulatedChanged();
    }

    watchAncestors();
    emit bodyReady();
}

void QB2Body::shapesChanged()
{
    if (m_shapesQueued)
        return;
    m_shapesQueued = true;
    QTimer::singleShot(0, this, [this]()
                       {
                           m_shapesQueued = false;
                           updateBoundingBox();
                           update();
                       });
}

QVector2D QB2Body::position() const
{
    if (b2Body_IsValid(m_bodyId) && m_world)
    {
        const qreal ppm = m_world->pixelsPerMeter();
        b2Vec2 pos = b2Body_GetPosition(m_bodyId);
        return QVector2D(pos.x * ppm, pos.y * ppm) - physicsOffset();
    }
    return m_position;
}

void QB2Body::setPosition(const QVector2D &position)
{
    if (m_position == position)
        return;
    if (!isFinite(position))
    {
        qmlWarning(this) << "Body position ignored, not finite:" << position;
        return;
    }
    m_position = position;
    if (!b2Body_IsValid(m_bodyId))
        createBody();
    else if (m_world)
    {
        const qreal ppm = m_world->pixelsPerMeter();
        b2Rot rotation = b2Body_GetRotation(m_bodyId);
        const QVector2D origin = position + physicsOffset();
        b2Body_SetTransform(m_bodyId,
                            {static_cast<float>(origin.x() / ppm),
                             static_cast<float>(origin.y() / ppm)},
                            rotation);
        // A teleported body must simulate again even if it had fallen asleep.
        b2Body_SetAwake(m_bodyId, true);
        updateTransform();
    }
    emit positionChanged();
}

qreal QB2Body::angle() const
{
    if (!b2Body_IsValid(m_bodyId))
        return m_angle;
    b2Rot rot = b2Body_GetRotation(m_bodyId);
    return b2Rot_GetAngle(rot);
}

void QB2Body::setAngle(qreal angle)
{
    if (!qIsFinite(angle))
    {
        qmlWarning(this) << "Body angle ignored, not finite:" << angle;
        return;
    }
    m_angle = angle;
    if (!b2Body_IsValid(m_bodyId))
    {
        emit angleChanged();
        return;
    }
    b2Rot rot = b2Body_GetRotation(m_bodyId);
    if (qFuzzyCompare(b2Rot_GetAngle(rot), static_cast<float>(angle)))
        return;
    b2Vec2 pos = b2Body_GetPosition(m_bodyId);
    b2Body_SetTransform(m_bodyId, pos, b2MakeRot(angle));
    updateTransform();
}

QVector2D QB2Body::velocity() const
{
    if (!b2Body_IsValid(m_bodyId))
        return m_velocity;
    const qreal ppm = m_world->pixelsPerMeter();
    b2Vec2 vel = b2Body_GetLinearVelocity(m_bodyId);
    return QVector2D(vel.x * ppm, vel.y * ppm);
}

void QB2Body::setVelocity(const QVector2D &velocity)
{
    if (!isFinite(velocity))
    {
        qmlWarning(this) << "Body velocity ignored, not finite:" << velocity;
        return;
    }
    if (!b2Body_IsValid(m_bodyId))
    {
        if (m_velocity == velocity)
            return;
        m_velocity = velocity;
        emit velocityChanged();
        return;
    }
    const qreal ppm = m_world->pixelsPerMeter();
    const float vx = static_cast<float>(velocity.x() / ppm);
    const float vy = static_cast<float>(velocity.y() / ppm);
    b2Vec2 vel = b2Body_GetLinearVelocity(m_bodyId);
    if (qFuzzyCompare(vel.x, vx) && qFuzzyCompare(vel.y, vy))
        return;
    b2Body_SetLinearVelocity(m_bodyId, {vx, vy});
    emit velocityChanged();
}

qreal QB2Body::angularVelocity() const
{
    if (!b2Body_IsValid(m_bodyId))
        return m_angularVelocity;
    return b2Body_GetAngularVelocity(m_bodyId);
}

void QB2Body::setAngularVelocity(qreal omega)
{
    if (!qIsFinite(omega))
    {
        qmlWarning(this) << "Body angular velocity ignored, not finite:" << omega;
        return;
    }
    if (!b2Body_IsValid(m_bodyId))
    {
        if (qFuzzyCompare(m_angularVelocity, omega))
            return;
        m_angularVelocity = omega;
        emit angularVelocityChanged();
        return;
    }
    if (qFuzzyCompare(b2Body_GetAngularVelocity(m_bodyId), static_cast<float>(omega)))
        return;
    b2Body_SetAngularVelocity(m_bodyId, static_cast<float>(omega));
    emit angularVelocityChanged();
}

qreal QB2Body::linearDamping() const
{
    if (!b2Body_IsValid(m_bodyId))
        return m_linearDamping;
    return b2Body_GetLinearDamping(m_bodyId);
}

void QB2Body::setLinearDamping(qreal damping)
{
    if (!b2Body_IsValid(m_bodyId))
    {
        if (qFuzzyCompare(m_linearDamping, damping))
            return;
        m_linearDamping = damping;
        emit linearDampingChanged();
        return;
    }
    if (qFuzzyCompare(b2Body_GetLinearDamping(m_bodyId), static_cast<float>(damping)))
        return;
    m_linearDamping = damping;
    b2Body_SetLinearDamping(m_bodyId, static_cast<float>(damping));
    emit linearDampingChanged();
}

qreal QB2Body::angularDamping() const
{
    if (!b2Body_IsValid(m_bodyId))
        return m_angularDamping;
    return b2Body_GetAngularDamping(m_bodyId);
}

void QB2Body::setAngularDamping(qreal damping)
{
    if (!b2Body_IsValid(m_bodyId))
    {
        if (qFuzzyCompare(m_angularDamping, damping))
            return;
        m_angularDamping = damping;
        emit angularDampingChanged();
        return;
    }
    if (qFuzzyCompare(b2Body_GetAngularDamping(m_bodyId), static_cast<float>(damping)))
        return;
    m_angularDamping = damping;
    b2Body_SetAngularDamping(m_bodyId, static_cast<float>(damping));
    emit angularDampingChanged();
}

QB2Body::BodyType QB2Body::type() const
{
    if (b2Body_IsValid(m_bodyId))
        return static_cast<BodyType>(b2Body_GetType(m_bodyId));
    return m_type;
}

void QB2Body::setType(BodyType type)
{
    if (m_type == type)
        return;
    m_type = type;
    if (b2Body_IsValid(m_bodyId))
        b2Body_SetType(m_bodyId, static_cast<b2BodyType>(type));
    emit typeChanged();
}

QQmlListProperty<QB2Fixture> QB2Body::fixtures()
{
    return QQmlListProperty<QB2Fixture>(this, this,
                                        &QB2Body::appendFixture,
                                        &QB2Body::fixtureCount,
                                        &QB2Body::fixture,
                                        &QB2Body::clearFixtures);
}

void QB2Body::appendFixture(QQmlListProperty<QB2Fixture> *list, QB2Fixture *fixture)
{
    QB2Body *body = qobject_cast<QB2Body *>(list->object);
    if (body && fixture)
    {
        body->m_fixtures.append(fixture);
        fixture->setParent(body);
        connect(fixture, &QObject::destroyed, body, [body, fixture]()
                { body->m_fixtures.removeAll(fixture); });
    }
}

qsizetype QB2Body::fixtureCount(QQmlListProperty<QB2Fixture> *list)
{
    QB2Body *body = qobject_cast<QB2Body *>(list->object);
    return body ? body->m_fixtures.count() : 0;
}

QB2Fixture *QB2Body::fixture(QQmlListProperty<QB2Fixture> *list, qsizetype index)
{
    QB2Body *body = qobject_cast<QB2Body *>(list->object);
    return body ? body->m_fixtures.at(index) : nullptr;
}

void QB2Body::clearFixtures(QQmlListProperty<QB2Fixture> *list)
{
    QB2Body *body = qobject_cast<QB2Body *>(list->object);
    if (body)
        body->m_fixtures.clear();
}

bool QB2Body::simulated() const
{
    return m_simulated;
}

void QB2Body::setSimulated(bool simulated)
{
    if (m_simulated == simulated)
        return;
    m_simulated = simulated;
    if (b2Body_IsValid(m_bodyId))
    {
        if (simulated)
        {
            enableBody(m_bodyId);
            m_transformValid = false;
            updateTransform();
        }
        else
            disableBody(m_bodyId);
    }
    emit simulatedChanged();
}

void QB2Body::updateTransform()
{
    ParentFrames frames;
    updateTransform(frames);
}

void QB2Body::updateTransform(ParentFrames &frames)
{
    if (!b2Body_IsValid(m_bodyId) || !m_world)
        return;

    const b2Vec2 pos = b2Body_GetPosition(m_bodyId);
    const b2Rot rotation = b2Body_GetRotation(m_bodyId);
    const bool moved = !m_transformValid || pos.x != m_lastPosition.x || pos.y != m_lastPosition.y;
    const bool turned = !m_transformValid || rotation.c != m_lastRotation.c || rotation.s != m_lastRotation.s;
    if (!moved && !turned)
        return;
    m_transformValid = true;
    m_lastPosition = pos;
    m_lastRotation = rotation;

    m_updatingTransform = true;

    const qreal ppm = m_world->pixelsPerMeter();
    const qreal angle = b2Rot_GetAngle(rotation);
    auto known = frames.constFind(parentItem());
    if (known == frames.constEnd())
        known = frames.insert(parentItem(), parentFrame());
    const ParentFrame frame = *known;

    const QPointF local = frame.fromWorld.map(QPointF(pos.x * ppm, pos.y * ppm))
                          + QPointF(m_bbOffsetX, m_bbOffsetY);
    setX(local.x());
    setY(local.y());
    setRotation(qRadiansToDegrees(angle) - frame.angle);

    // Position property stays in pixels
    QVector2D newPos = QVector2D(pos.x * ppm, pos.y * ppm) - frame.offset;
    if (m_position != newPos)
    {
        m_position = newPos;
        emit positionChanged();
    }

    if (turned)
        emit angleChanged();

    m_updatingTransform = false;
}

void QB2Body::onMoved(ParentFrames &frames)
{
    if (m_type == Static || !m_simulated)
        return;
    updateTransform(frames);
}

void QB2Body::watchAncestors()
{
    for (const QPointer<QQuickItem> &item : std::as_const(m_watched))
    {
        if (item)
            disconnect(item, nullptr, this, nullptr);
    }
    m_watched.clear();

    for (QQuickItem *p = parentItem(); p && p != static_cast<QQuickItem *>(m_world); p = p->parentItem())
    {
        m_watched.append(p);
        connect(p, &QQuickItem::xChanged, this, &QB2Body::onAncestorChanged);
        connect(p, &QQuickItem::yChanged, this, &QB2Body::onAncestorChanged);
        connect(p, &QQuickItem::widthChanged, this, &QB2Body::onAncestorChanged);
        connect(p, &QQuickItem::heightChanged, this, &QB2Body::onAncestorChanged);
        connect(p, &QQuickItem::rotationChanged, this, &QB2Body::onAncestorChanged);
        connect(p, &QQuickItem::scaleChanged, this, &QB2Body::onAncestorChanged);
        connect(p, &QQuickItem::parentChanged, this, [this](QQuickItem *newParent)
                {
                    if (!newParent)
                        return;
                    watchAncestors();
                    onAncestorChanged();
                });
    }
}

void QB2Body::onAncestorChanged()
{
    m_transformValid = false;
    if (m_refreshQueued)
        return;
    m_refreshQueued = true;
    QTimer::singleShot(0, this, [this]()
                       {
                           m_refreshQueued = false;
                           updateTransform();
                       });
}

void QB2Body::onXYChanged()
{
    if (!b2Body_IsValid(m_bodyId) || m_updatingTransform || !m_world)
        return;

    const qreal ppm = m_world->pixelsPerMeter();
    QPointF localPosPx(x() - m_bbOffsetX, y() - m_bbOffsetY);
    QQuickItem *par = parentItem();
    QPointF worldPosPx = (par && par != static_cast<QQuickItem *>(m_world))
                         ? par->mapToItem(m_world, localPosPx)
                         : localPosPx;
    QVector2D centroidPosPx(worldPosPx.x(), worldPosPx.y());
    const QVector2D localPos = centroidPosPx - physicsOffset();
    if (!isFinite(centroidPosPx) || !isFinite(localPos))
        return;
    if (localPos != m_position)
    {
        m_position = localPos;
        b2Rot rotation = b2Body_GetRotation(m_bodyId);
        b2Body_SetTransform(m_bodyId,
                            {static_cast<float>(centroidPosPx.x() / ppm),
                             static_cast<float>(centroidPosPx.y() / ppm)},
                            rotation);
        emit positionChanged();
    }
}

void QB2Body::updateBoundingBox()
{
    if (!b2Body_IsValid(m_bodyId))
        return;

    int shapeCount = b2Body_GetShapeCount(m_bodyId);
    if (shapeCount == 0)
        return;

    QVector<b2ShapeId> shapes(shapeCount);
    b2Body_GetShapes(m_bodyId, shapes.data(), shapeCount);

    qreal minX = std::numeric_limits<qreal>::max();
    qreal minY = std::numeric_limits<qreal>::max();
    qreal maxX = std::numeric_limits<qreal>::lowest();
    qreal maxY = std::numeric_limits<qreal>::lowest();

    b2Transform identity = {b2Vec2_zero, b2Rot_identity};

    for (int i = 0; i < shapeCount; ++i)
    {
        b2AABB aabb;
        b2ShapeType shapeType = b2Shape_GetType(shapes[i]);

        switch (shapeType)
        {
        case b2_circleShape:
        {
            b2Circle circle = b2Shape_GetCircle(shapes[i]);
            aabb = b2ComputeCircleAABB(&circle, identity);
            break;
        }
        case b2_capsuleShape:
        {
            b2Capsule capsule = b2Shape_GetCapsule(shapes[i]);
            aabb = b2ComputeCapsuleAABB(&capsule, identity);
            break;
        }
        case b2_segmentShape:
        {
            b2Segment segment = b2Shape_GetSegment(shapes[i]);
            aabb = b2ComputeSegmentAABB(&segment, identity);
            break;
        }
        case b2_polygonShape:
        {
            b2Polygon polygon = b2Shape_GetPolygon(shapes[i]);
            aabb = b2ComputePolygonAABB(&polygon, identity);
            break;
        }
        default:
            continue;
        }

        minX = qMin(minX, static_cast<qreal>(aabb.lowerBound.x));
        minY = qMin(minY, static_cast<qreal>(aabb.lowerBound.y));
        maxX = qMax(maxX, static_cast<qreal>(aabb.upperBound.x));
        maxY = qMax(maxY, static_cast<qreal>(aabb.upperBound.y));
    }

    const qreal ppm = m_world ? m_world->pixelsPerMeter() : 1.0;

    qreal newWidth = (maxX - minX) * ppm;
    qreal newHeight = (maxY - minY) * ppm;

    if (newWidth > 0 && newHeight > 0)
    {
        // Store bounding box offsets in pixels
        m_bbOffsetX = minX * ppm;
        m_bbOffsetY = minY * ppm;
        setWidth(newWidth);
        setHeight(newHeight);

        // Transform origin = centroid in item-local pixel coords
        setTransformOriginPoint(QPointF(-minX * ppm, -minY * ppm));
        m_transformValid = false;
        updateTransform();
    }
}

bool QB2Body::showBoundingBox() const
{
    return m_showBoundingBox;
}

void QB2Body::setShowBoundingBox(bool show)
{
    if (m_showBoundingBox == show)
        return;
    m_showBoundingBox = show;
    update();
    emit showBoundingBoxChanged();
}

bool QB2Body::showShape() const
{
    return m_showShape;
}

void QB2Body::setShowShape(bool show)
{
    if (m_showShape == show)
        return;
    m_showShape = show;
    update();
    emit showShapeChanged();
}

bool QB2Body::bullet() const
{
    return m_bullet;
}

void QB2Body::setBullet(bool bullet)
{
    if (m_bullet == bullet)
        return;
    m_bullet = bullet;
    if (b2Body_IsValid(m_bodyId))
        b2Body_SetBullet(m_bodyId, bullet);
    emit bulletChanged();
}

QSGNode *QB2Body::updatePaintNode(QSGNode *oldNode, UpdatePaintNodeData *data)
{
    if (!drawsAnything())
    {
        delete oldNode;
        return nullptr;
    }

    QQuickWindow *win = window();
    if (!win || win->rendererInterface()->graphicsApi() != QSGRendererInterface::Software)
        return QQuickPaintedItem::updatePaintNode(oldNode, data);

    delete oldNode;
    const qreal dpr = win->effectiveDevicePixelRatio();
    const QSize pixels(qCeil(width() * dpr), qCeil(height() * dpr));
    if (pixels.isEmpty())
        return nullptr;

    QImage image(pixels, QImage::Format_ARGB32_Premultiplied);
    image.setDevicePixelRatio(dpr);
    image.fill(Qt::transparent);
    {
        QPainter painter(&image);
        paint(&painter);
    }

    QSGImageNode *node = win->createImageNode();
    node->setTexture(win->createTextureFromImage(image));
    node->setOwnsTexture(true);
    node->setRect(QRectF(0, 0, width(), height()));
    node->setFiltering(QSGTexture::Linear);
    return node;
}

bool QB2Body::drawsAnything() const
{
    if (m_showBoundingBox)
        return true;
    return m_showShape && std::any_of(m_fixtures.cbegin(), m_fixtures.cend(), [](const QB2Fixture *fixture)
                                      { return fixture->shape() && fixture->shape()->isVisible(); });
}

void QB2Body::paint(QPainter *painter)
{
    if (!b2Body_IsValid(m_bodyId))
        return;

    painter->setRenderHint(QPainter::Antialiasing);

    if (m_showBoundingBox)
    {
        QPen bboxPen(Qt::red, 1);
        painter->setPen(bboxPen);
        painter->setBrush(Qt::NoBrush);
        painter->drawRect(boundingRect());
    }

    if (m_showShape)
    {
        QPointF centroid = transformOriginPoint();

        for (QB2Fixture *fixture : m_fixtures)
        {
            if (!b2Shape_IsValid(fixture->shapeId()))
                continue;
            QB2Shape *shape = fixture->shape();
            if (shape && shape->isVisible())
            {
                qreal ppm = m_world ? m_world->pixelsPerMeter() : 1.0;
                shape->paint(painter, centroid, fixture->shapeId(), ppm);
            }
        }
    }
}

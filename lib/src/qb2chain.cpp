#include "qb2chain.h"
#include <QQmlInfo>

namespace {

constexpr int minimumPoints = 4;

}

QB2Chain::QB2Chain(QObject *parent)
    : QB2Collider(parent), m_chainId(b2_nullChainId)
{
}

QB2Chain::~QB2Chain()
{
    destroyShapes();
}

void QB2Chain::setPoints(const QVector<QPointF> &points)
{
    if (m_points == points)
        return;
    m_points = points;
    rebuild();
    emit pointsChanged();
}

void QB2Chain::setIsLoop(bool loop)
{
    if (m_isLoop == loop)
        return;
    m_isLoop = loop;
    rebuild();
    emit isLoopChanged();
}

QList<b2ShapeId> QB2Chain::shapeIds() const
{
    if (!b2Chain_IsValid(m_chainId))
        return {};
    QList<b2ShapeId> segments(b2Chain_GetSegmentCount(m_chainId));
    b2Chain_GetSegments(m_chainId, segments.data(), segments.size());
    return segments;
}

void QB2Chain::createShapes(b2BodyId bodyId, float metersPerPixel)
{
    if (m_points.isEmpty())
        return;

    if (m_points.size() < minimumPoints)
    {
        qmlWarning(this) << "Chain not created: needs at least " << minimumPoints
                         << " points, got " << m_points.size();
        return;
    }

    QVector<b2Vec2> points;
    points.reserve(m_points.size());
    for (const QPointF &p : std::as_const(m_points))
    {
        points.append({static_cast<float>(p.x()) * metersPerPixel,
                       static_cast<float>(p.y()) * metersPerPixel});
        if (!b2IsValidVec2(points.constLast()))
        {
            qmlWarning(this) << "Chain not created: non-finite point " << p;
            return;
        }
    }

    const b2SurfaceMaterial material = surfaceMaterial();
    b2ChainDef chainDef = b2DefaultChainDef();
    chainDef.userData = shapeUserData();
    chainDef.points = points.constData();
    chainDef.count = points.size();
    chainDef.isLoop = m_isLoop;
    chainDef.filter = filter();
    chainDef.materials = &material;
    chainDef.materialCount = 1;
    chainDef.enableSensorEvents = true;
    m_chainId = b2CreateChain(bodyId, &chainDef);
}

void QB2Chain::destroyShapes()
{
    if (b2Chain_IsValid(m_chainId))
        b2DestroyChain(m_chainId);
    m_chainId = b2_nullChainId;
}

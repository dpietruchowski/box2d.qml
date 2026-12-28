#pragma once

#include "qb2collider.h"
#include <QPointF>
#include <QVector>

class QB2Chain : public QB2Collider
{
    Q_OBJECT
    Q_PROPERTY(QVector<QPointF> points READ points WRITE setPoints NOTIFY pointsChanged)
    Q_PROPERTY(bool isLoop READ isLoop WRITE setIsLoop NOTIFY isLoopChanged)

public:
    explicit QB2Chain(QObject *parent = nullptr);
    ~QB2Chain();

    QVector<QPointF> points() const { return m_points; }
    void setPoints(const QVector<QPointF> &points);

    bool isLoop() const { return m_isLoop; }
    void setIsLoop(bool loop);

    b2ChainId chainId() const { return m_chainId; }

signals:
    void pointsChanged();
    void isLoopChanged();

protected:
    QList<b2ShapeId> shapeIds() const override;
    void createShapes(b2BodyId bodyId, float metersPerPixel) override;
    void destroyShapes() override;

private:
    b2ChainId m_chainId;
    QVector<QPointF> m_points;
    bool m_isLoop = false;
};

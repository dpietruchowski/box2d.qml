#pragma once

#include <QObject>
#include <QColor>
#include <QPainter>
#include <QPointF>
#include <QString>
#include <box2d/box2d.h>

class QB2Shape : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QColor fillColor READ fillColor WRITE setFillColor NOTIFY fillColorChanged)
    Q_PROPERTY(QColor strokeColor READ strokeColor WRITE setStrokeColor NOTIFY strokeColorChanged)
    Q_PROPERTY(qreal strokeWidth READ strokeWidth WRITE setStrokeWidth NOTIFY strokeWidthChanged)
    Q_PROPERTY(bool renderingEnabled READ renderingEnabled WRITE setRenderingEnabled NOTIFY renderingEnabledChanged)

public:
    explicit QB2Shape(QObject *parent = nullptr);
    virtual ~QB2Shape();

    QColor fillColor() const { return m_fillColor; }
    void setFillColor(const QColor &color);

    QColor strokeColor() const { return m_strokeColor; }
    void setStrokeColor(const QColor &color);

    qreal strokeWidth() const { return m_strokeWidth; }
    void setStrokeWidth(qreal width);

    bool renderingEnabled() const { return m_renderingEnabled; }
    void setRenderingEnabled(bool enabled);

    virtual bool isVisible() const;

    virtual QString geometryError(float metersPerPixel) const = 0;
    virtual b2ShapeId createIn(b2BodyId bodyId, const b2ShapeDef &def, float metersPerPixel) const = 0;

    virtual void paint(QPainter *painter, const QPointF &centroid, b2ShapeId shapeId, qreal ppm) = 0;

signals:
    void fillColorChanged();
    void strokeColorChanged();
    void strokeWidthChanged();
    void renderingEnabledChanged();
    void appearanceChanged();
    void geometryChanged();

protected:
    static b2Vec2 toMeters(const QPointF &point, float metersPerPixel);
    static bool canConnect(const b2Vec2 &a, const b2Vec2 &b);

private:
    QColor m_fillColor{0x9C, 0x27, 0xB0};
    QColor m_strokeColor{Qt::white};
    qreal m_strokeWidth{2.0};
    bool m_renderingEnabled{true};
};

#pragma once

#include "dmddocument.h"
#include "dmdlook.h"
#include "dmdplayer.h"

#include <QColor>
#include <QElapsedTimer>
#include <QImage>
#include <QQuickItem>
#include <QTimer>
#include <QUrl>
#include <QVariantMap>

#include <atomic>
#include <memory>

class DotMatrixDisplay : public QQuickItem
{
    Q_OBJECT
    Q_PROPERTY(qreal dotDensity READ dotDensity WRITE setDotDensity NOTIFY dotDensityChanged)
    Q_PROPERTY(int columns READ columns WRITE setColumns RESET resetColumns NOTIFY columnsChanged)
    Q_PROPERTY(int rows READ rows WRITE setRows RESET resetRows NOTIFY rowsChanged)
    Q_PROPERTY(qreal dotGap READ dotGap WRITE setDotGap NOTIFY dotGapChanged)
    Q_PROPERTY(DotShape dotShape READ dotShape WRITE setDotShape NOTIFY dotShapeChanged)
    Q_PROPERTY(QColor offColor READ offColor WRITE setOffColor NOTIFY offColorChanged)
    Q_PROPERTY(QColor tint READ tint WRITE setTint NOTIFY tintChanged)
    Q_PROPERTY(qreal brightness READ brightness WRITE setBrightness NOTIFY brightnessChanged)
    Q_PROPERTY(qreal glow READ glow WRITE setGlow NOTIFY glowChanged)
    Q_PROPERTY(bool smoothScale READ smoothScale WRITE setSmoothScale NOTIFY smoothScaleChanged)
    Q_PROPERTY(FillMode fillMode READ fillMode WRITE setFillMode NOTIFY fillModeChanged)
    Q_PROPERTY(QUrl source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(QString background READ background WRITE setBackground NOTIFY backgroundChanged)
    Q_PROPERTY(bool playing READ playing WRITE setPlaying NOTIFY playingChanged)
    Q_PROPERTY(QVariantMap variables READ variables WRITE setVariables NOTIFY variablesChanged)
    Q_PROPERTY(QString sceneName READ sceneName NOTIFY sceneNameChanged)
    Q_PROPERTY(int textureUploads READ textureUploads)

public:
    enum DotShape { Round, Square };
    Q_ENUM(DotShape)
    enum FillMode { Center, Fit, Stretch, Tile };
    Q_ENUM(FillMode)

    explicit DotMatrixDisplay(QQuickItem *parent = nullptr);

    qreal dotDensity() const { return m_dotDensity; }
    void setDotDensity(qreal value);
    int columns() const;
    void setColumns(int value);
    void resetColumns();
    int rows() const;
    void setRows(int value);
    void resetRows();
    qreal dotGap() const { return m_dotGap; }
    void setDotGap(qreal value);
    DotShape dotShape() const { return m_dotShape; }
    void setDotShape(DotShape value);
    QColor offColor() const { return m_offColor; }
    void setOffColor(const QColor &value);
    QColor tint() const { return m_tint; }
    void setTint(const QColor &value);
    qreal brightness() const { return m_brightness; }
    void setBrightness(qreal value);
    qreal glow() const { return m_glow; }
    void setGlow(qreal value);
    bool smoothScale() const { return m_smoothScale; }
    void setSmoothScale(bool value);
    FillMode fillMode() const { return m_fillMode; }
    void setFillMode(FillMode value);
    QUrl source() const { return m_source; }
    void setSource(const QUrl &value);
    QString background() const { return m_background; }
    void setBackground(const QString &value);
    bool playing() const { return m_playing; }
    void setPlaying(bool value);
    QVariantMap variables() const { return m_variables; }
    void setVariables(const QVariantMap &value);
    QString sceneName() const { return m_player.sceneName(); }
    int textureUploads() const { return m_textureUploads.load(); }

    Q_INVOKABLE void show(const QString &source, const QVariantMap &options = QVariantMap());
    Q_INVOKABLE void showText(const QString &text, const QVariantMap &options = QVariantMap());
    Q_INVOKABLE void enqueue(const QString &source, const QVariantMap &options = QVariantMap());
    Q_INVOKABLE void clear();
    Q_INVOKABLE void advance(int ms);
    Q_INVOKABLE QStringList paginate(const QString &text, const QString &font, int widthDots, int lines) const;

signals:
    void dotDensityChanged();
    void columnsChanged();
    void rowsChanged();
    void dotGapChanged();
    void dotShapeChanged();
    void offColorChanged();
    void tintChanged();
    void brightnessChanged();
    void glowChanged();
    void smoothScaleChanged();
    void fillModeChanged();
    void sourceChanged();
    void backgroundChanged();
    void playingChanged();
    void variablesChanged();
    void sceneNameChanged();
    void sceneStarted(const QString &name);
    void sceneFinished(const QString &name);
    void parseError(int line, const QString &message);

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *data) override;
    void geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry) override;
    void itemChange(ItemChange change, const ItemChangeData &value) override;

private:
    void panelChanged();
    void remeasure();
    void refreshBuffer();
    void markMaskDirty();
    DmdRenderOptions renderOptions() const;
    std::shared_ptr<const DmdDocument> loadDocument(const QString &source);
    bool makeRequest(const QString &source, const QVariantMap &options, DmdPlayer::Request *out);
    void submit(const QString &source, const QVariantMap &options, bool interruptByDefault);
    void syncClock();
    void step();
    void afterChange();
    void reschedule();
    void tick();

    qreal m_dotDensity = 8;
    int m_columns = 0;
    int m_rows = 0;
    int m_lastColumns = 0;
    int m_lastRows = 0;
    qreal m_dotGap = DmdLook::defaultGap;
    DotShape m_dotShape = DmdLook::defaultRound ? Round : Square;
    QColor m_offColor = DmdRenderOptions().offColor;
    QColor m_tint = Qt::transparent;
    qreal m_brightness = 1.0;
    qreal m_glow = DmdLook::defaultGlow;
    bool m_smoothScale = false;
    FillMode m_fillMode = Center;
    QUrl m_source;
    QString m_background;
    bool m_playing = true;
    QVariantMap m_variables;

    DmdPlayer m_player;
    qint64 m_clock = 0;
    QElapsedTimer m_elapsed;
    QTimer m_timer;
    QString m_lastSceneName;
    QHash<QString, std::shared_ptr<const DmdDocument>> m_resourceDocuments;

    QImage m_dots;
    bool m_dotsDirty = true;
    bool m_maskDirty = true;
    bool m_glowDirty = true;
    std::atomic<int> m_textureUploads { 0 };
};

#include "dotmatrixdisplay.h"

#include "dmdfont.h"
#include "dmdlook.h"
#include "dmdrenderer.h"
#include "dmdsource.h"

#include <QFileInfo>
#include <QQuickWindow>
#include <QRegularExpression>
#include <QSGSimpleTextureNode>

#include <algorithm>

namespace {

class SceneNodes : public QSGNode
{
public:
    SceneNodes()
        : dots(new QSGSimpleTextureNode), mask(new QSGSimpleTextureNode), glow(new QSGSimpleTextureNode)
    {
        for (QSGSimpleTextureNode *node : { dots, mask, glow }) {
            node->setOwnsTexture(true);
            node->setFlag(QSGNode::OwnedByParent, false);
        }
        appendChildNode(dots);
    }

    ~SceneNodes() override
    {
        delete dots;
        delete mask;
        delete glow;
    }

    void show(QSGSimpleTextureNode *node, QSGNode *after, bool visible)
    {
        if (visible && !node->parent())
            insertChildNodeAfter(node, after);
        else if (!visible && node->parent())
            removeChildNode(node);
    }

    QSGSimpleTextureNode *dots;
    QSGSimpleTextureNode *mask;
    QSGSimpleTextureNode *glow;
};

}

DotMatrixDisplay::DotMatrixDisplay(QQuickItem *parent)
    : QQuickItem(parent)
{
    setFlag(ItemHasContents);
    connect(&m_timer, &QTimer::timeout, this, &DotMatrixDisplay::tick);
    m_timer.setTimerType(Qt::PreciseTimer);
    m_timer.setSingleShot(true);
    m_elapsed.start();
}

int DotMatrixDisplay::columns() const
{
    return m_columns > 0 ? m_columns : std::max(1, int(width() / m_dotDensity));
}

int DotMatrixDisplay::rows() const
{
    return m_rows > 0 ? m_rows : std::max(1, int(height() / m_dotDensity));
}

void DotMatrixDisplay::setDotDensity(qreal value)
{
    value = std::max(1.0, value);
    if (qFuzzyCompare(m_dotDensity, value))
        return;
    m_dotDensity = value;
    emit dotDensityChanged();
    panelChanged();
}

void DotMatrixDisplay::setColumns(int value)
{
    value = std::max(0, value);
    if (m_columns == value)
        return;
    m_columns = value;
    panelChanged();
}

void DotMatrixDisplay::resetColumns()
{
    setColumns(0);
}

void DotMatrixDisplay::setRows(int value)
{
    value = std::max(0, value);
    if (m_rows == value)
        return;
    m_rows = value;
    panelChanged();
}

void DotMatrixDisplay::resetRows()
{
    setRows(0);
}

void DotMatrixDisplay::setDotGap(qreal value)
{
    value = std::clamp(value, 0.0, 0.95);
    if (qFuzzyCompare(m_dotGap, value))
        return;
    m_dotGap = value;
    emit dotGapChanged();
    markMaskDirty();
}

void DotMatrixDisplay::setDotShape(DotShape value)
{
    if (m_dotShape == value)
        return;
    m_dotShape = value;
    emit dotShapeChanged();
    markMaskDirty();
}

void DotMatrixDisplay::setOffColor(const QColor &value)
{
    if (m_offColor == value)
        return;
    m_offColor = value;
    emit offColorChanged();
    m_glowDirty = true;
    refreshBuffer();
}

void DotMatrixDisplay::setTint(const QColor &value)
{
    if (m_tint == value)
        return;
    m_tint = value;
    emit tintChanged();
    refreshBuffer();
}

void DotMatrixDisplay::setBrightness(qreal value)
{
    value = std::clamp(value, 0.0, 1.0);
    if (qFuzzyCompare(m_brightness, value))
        return;
    m_brightness = value;
    emit brightnessChanged();
    refreshBuffer();
}

void DotMatrixDisplay::setGlow(qreal value)
{
    value = std::clamp(value, 0.0, 1.0);
    if (qFuzzyCompare(m_glow, value))
        return;
    m_glow = value;
    emit glowChanged();
    m_glowDirty = true;
    update();
}

void DotMatrixDisplay::setSmoothScale(bool value)
{
    if (m_smoothScale == value)
        return;
    m_smoothScale = value;
    emit smoothScaleChanged();
    update();
}

void DotMatrixDisplay::setFillMode(FillMode value)
{
    if (m_fillMode == value)
        return;
    m_fillMode = value;
    emit fillModeChanged();
    refreshBuffer();
}

void DotMatrixDisplay::setSource(const QUrl &value)
{
    if (m_source == value)
        return;
    syncClock();
    m_source = value;
    m_player.clear(m_clock, renderOptions());
    if (!value.isEmpty()) {
        DmdPlayer::Request request;
        if (makeRequest(value.toString(), { { QStringLiteral("loops"), -1 } }, &request))
            m_player.play(request, true, m_clock, renderOptions());
    }
    emit sourceChanged();
    afterChange();
}

void DotMatrixDisplay::setBackground(const QUrl &value)
{
    if (m_background == value)
        return;
    syncClock();
    m_background = value;
    if (value.isEmpty()) {
        m_player.clearBackground(m_clock, renderOptions());
    } else {
        DmdPlayer::Request request;
        if (makeRequest(value.toString(), QVariantMap(), &request))
            m_player.setBackground(request, m_clock, renderOptions());
    }
    emit backgroundChanged();
    afterChange();
}

void DotMatrixDisplay::setPlaying(bool value)
{
    if (m_playing == value)
        return;
    syncClock();
    m_playing = value;
    if (value)
        m_elapsed.start();
    else
        m_elapsed.invalidate();
    emit playingChanged();
    reschedule();
}

void DotMatrixDisplay::setVariables(const QVariantMap &value)
{
    if (m_variables == value)
        return;
    m_variables = value;
    emit variablesChanged();
    remeasure();
}

void DotMatrixDisplay::remeasure()
{
    syncClock();
    m_player.remeasure(renderOptions());
    step();
}

DmdRenderOptions DotMatrixDisplay::renderOptions() const
{
    DmdRenderOptions options;
    options.panel = QSize(columns(), rows());
    options.offColor = m_offColor;
    options.tint = m_tint;
    options.brightness = m_brightness;
    options.fillMode = static_cast<DmdFillMode>(m_fillMode);
    for (auto it = m_variables.constBegin(); it != m_variables.constEnd(); ++it)
        options.variables.insert(it.key(), it.value().toString());
    return options;
}

std::shared_ptr<const DmdDocument> DotMatrixDisplay::loadDocument(const QString &source)
{
    const bool isInline = source.contains(QLatin1Char('\n'));
    const bool isResource = !isInline && DmdSource::toLocalPath(source).startsWith(QLatin1Char(':'));
    if (isResource) {
        const auto hit = m_resourceDocuments.constFind(source);
        if (hit != m_resourceDocuments.constEnd())
            return hit.value();
    }

    DmdDocument doc = isInline ? DmdDocument::parse(source) : DmdDocument::load(source);
    const QString where = isInline ? QStringLiteral("inline") : source;
    for (const DmdMessage &m : doc.messages()) {
        qWarning().noquote() << QStringLiteral("%1: %2").arg(where, m.toString());
        if (m.severity == DmdMessage::Error)
            emit parseError(m.line, m.text);
    }
    if (!doc.isValid())
        return nullptr;
    auto shared = std::make_shared<const DmdDocument>(std::move(doc));
    if (isResource)
        m_resourceDocuments.insert(source, shared);
    return shared;
}

bool DotMatrixDisplay::makeRequest(const QString &source, const QVariantMap &options, DmdPlayer::Request *out)
{
    const auto doc = loadDocument(source);
    if (!doc)
        return false;
    out->doc = doc;
    out->priority = options.value(QStringLiteral("priority")).toInt();
    out->loops = options.contains(QStringLiteral("loops")) ? options.value(QStringLiteral("loops")).toInt()
                                                            : DmdPlayer::DocumentLoops;
    out->name = options.value(QStringLiteral("name")).toString();
    if (out->name.isEmpty())
        out->name = doc->name;
    if (out->name.isEmpty()) {
        out->name = source.contains(QLatin1Char('\n'))
            ? QStringLiteral("inline")
            : QFileInfo(DmdSource::toLocalPath(source)).completeBaseName();
    }
    return true;
}

void DotMatrixDisplay::submit(const QString &source, const QVariantMap &options, bool interruptByDefault)
{
    syncClock();
    m_player.advance(m_clock, renderOptions());
    DmdPlayer::Request request;
    if (makeRequest(source, options, &request)) {
        const bool interrupt = options.value(QStringLiteral("interrupt"), interruptByDefault).toBool();
        m_player.play(request, interrupt, m_clock, renderOptions());
    }
    afterChange();
}

void DotMatrixDisplay::show(const QString &source, const QVariantMap &options)
{
    submit(source, options, true);
}

void DotMatrixDisplay::enqueue(const QString &source, const QVariantMap &options)
{
    submit(source, options, false);
}

void DotMatrixDisplay::showText(const QString &text, const QVariantMap &options)
{
    QString escaped = text;
    escaped.replace(QLatin1Char('\n'), QLatin1Char(' '));
    escaped.replace(QLatin1Char('\\'), QStringLiteral("\\\\"));
    escaped.replace(QLatin1Char('"'), QStringLiteral("\\\""));

    QString script = QStringLiteral("dmd 1\n");
    const int duration = options.value(QStringLiteral("duration")).toInt();
    if (duration > 0)
        script += QStringLiteral("duration %1\n").arg(duration);
    script += QStringLiteral("text \"%1\"").arg(escaped);
    static const QStringList keys = { QStringLiteral("font"), QStringLiteral("color"), QStringLiteral("x"),
                                      QStringLiteral("y"), QStringLiteral("scroll"), QStringLiteral("speed"),
                                      QStringLiteral("loop"), QStringLiteral("blink"), QStringLiteral("gap"),
                                      QStringLiteral("from"), QStringLiteral("to") };
    static const QRegularExpression whitespace(QStringLiteral("\\s"));
    for (const QString &key : keys) {
        if (!options.contains(key))
            continue;
        const QString value = options.value(key).toString();
        if (value.isEmpty() || value.contains(whitespace)) {
            const QString message = QStringLiteral("showText option '%1' must be a single word, got '%2'").arg(key, value);
            qWarning().noquote() << message;
            emit parseError(0, message);
            return;
        }
        script += QStringLiteral(" %1=%2").arg(key, value);
    }
    script += QLatin1Char('\n');
    submit(script, options, true);
}

void DotMatrixDisplay::clear()
{
    syncClock();
    m_player.clear(m_clock, renderOptions());
    afterChange();
}

void DotMatrixDisplay::advance(int ms)
{
    m_clock += std::max(0, ms);
    step();
}

QStringList DotMatrixDisplay::paginate(const QString &text, const QString &font, int widthDots, int lines) const
{
    QString error;
    const auto loaded = DmdFont::load(font, QString(), &error);
    if (!loaded) {
        qWarning().noquote() << error;
        return { text };
    }
    return loaded->paginate(text, widthDots, lines);
}

void DotMatrixDisplay::syncClock()
{
    if (m_playing && m_elapsed.isValid())
        m_clock += m_elapsed.restart();
}

void DotMatrixDisplay::step()
{
    m_player.advance(m_clock, renderOptions());
    afterChange();
}

void DotMatrixDisplay::tick()
{
    syncClock();
    step();
}

void DotMatrixDisplay::afterChange()
{
    const QVector<DmdPlayer::Event> events = m_player.takeEvents();
    for (const DmdPlayer::Event &e : events) {
        if (e.type == DmdPlayer::Event::Started)
            emit sceneStarted(e.name);
        else
            emit sceneFinished(e.name);
    }
    if (m_lastSceneName != m_player.sceneName()) {
        m_lastSceneName = m_player.sceneName();
        emit sceneNameChanged();
    }
    refreshBuffer();
    reschedule();
}

void DotMatrixDisplay::reschedule()
{
    if (!m_playing || !window() || !isVisible()) {
        m_timer.stop();
        return;
    }
    const qint64 delay = m_player.msUntilUpdate(m_clock);
    if (delay < 0)
        m_timer.stop();
    else
        m_timer.start(int(std::clamp<qint64>(delay, 1, 1000000000)));
}

void DotMatrixDisplay::panelChanged()
{
    const int c = columns();
    const int r = rows();
    if (c != m_lastColumns) {
        m_lastColumns = c;
        emit columnsChanged();
    }
    if (r != m_lastRows) {
        m_lastRows = r;
        emit rowsChanged();
    }
    markMaskDirty();
    remeasure();
}

void DotMatrixDisplay::markMaskDirty()
{
    m_maskDirty = true;
    update();
}

void DotMatrixDisplay::refreshBuffer()
{
    QImage image;
    if (width() > 0 && height() > 0) {
        const DmdRenderOptions options = renderOptions();
        const QSize panel = options.panel;
        if (const DmdDocument *doc = m_player.document()) {
            image = DmdRenderer::render(*doc, m_player.sceneTime(m_clock), options);
        } else {
            image = QImage(panel, QImage::Format_ARGB32);
            image.fill(m_offColor);
        }
    }
    if (image == m_dots)
        return;
    m_dots = image;
    m_dotsDirty = true;
    m_glowDirty = true;
    update();
}

void DotMatrixDisplay::geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry)
{
    QQuickItem::geometryChange(newGeometry, oldGeometry);
    if (newGeometry.size() != oldGeometry.size())
        panelChanged();
}

void DotMatrixDisplay::itemChange(ItemChange change, const ItemChangeData &value)
{
    QQuickItem::itemChange(change, value);
    if (change == ItemDevicePixelRatioHasChanged)
        markMaskDirty();
    else if (change == ItemSceneChange)
        QMetaObject::invokeMethod(this, &DotMatrixDisplay::tick, Qt::QueuedConnection);
    else if (change == ItemVisibleHasChanged)
        tick();
}

QSGNode *DotMatrixDisplay::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    auto *root = static_cast<SceneNodes *>(old);
    if (width() <= 0 || height() <= 0 || m_dots.isNull() || !window()) {
        delete root;
        return nullptr;
    }
    if (!root) {
        root = new SceneNodes;
        m_dotsDirty = m_maskDirty = m_glowDirty = true;
    }

    const QRectF bounds(0, 0, width(), height());
    if (m_dotsDirty) {
        root->dots->setTexture(window()->createTextureFromImage(m_dots));
        ++m_textureUploads;
        m_dotsDirty = false;
    }
    root->dots->setRect(bounds);
    root->dots->setFiltering(m_smoothScale ? QSGTexture::Linear : QSGTexture::Nearest);

    if (m_maskDirty) {
        const qreal dpr = window()->effectiveDevicePixelRatio();
        const QImage mask = DmdLook::makeMask(QSize(qRound(width() * dpr), qRound(height() * dpr)),
                                              m_dots.size(), m_dotGap, m_dotShape == Round, QColor(Qt::black));
        if (mask.isNull()) {
            root->show(root->mask, root->dots, false);
        } else {
            root->mask->setTexture(window()->createTextureFromImage(mask, QQuickWindow::TextureHasAlphaChannel));
            root->show(root->mask, root->dots, true);
        }
        m_maskDirty = false;
    }
    root->mask->setRect(bounds);
    root->mask->setFiltering(QSGTexture::Linear);

    if (m_glowDirty) {
        if (m_glow > 0) {
            const QImage glow = DmdLook::makeGlow(m_dots, m_offColor, m_glow);
            root->glow->setTexture(window()->createTextureFromImage(glow, QQuickWindow::TextureHasAlphaChannel));
            root->show(root->glow, root->mask->parent() ? root->mask : root->dots, true);
        } else {
            root->show(root->glow, root->dots, false);
        }
        m_glowDirty = false;
    }
    root->glow->setRect(bounds);
    root->glow->setFiltering(QSGTexture::Linear);
    return root;
}

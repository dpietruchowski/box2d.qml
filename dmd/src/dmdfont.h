#pragma once

#include "dmddocument.h"

#include <QStringList>

#include <memory>

struct DmdBitmap
{
    int width = 0;
    int height = 0;
    QByteArray bits;

    bool isEmpty() const { return width <= 0 || height <= 0; }
};

class DmdFont
{
public:
    static constexpr int letterSpacing = 1;

    static bool isBuiltIn(const QString &name);
    static QStringList builtInNames();

    static std::shared_ptr<const DmdFont> load(const QString &name, const QString &basePath,
                                               QString *error);

    int height() const { return m_cell.height(); }
    int cellWidth() const { return m_cell.width(); }
    bool hasGlyph(uint code) const { return m_glyphs.contains(code); }
    bool canRender(uint code) const { return m_glyphs.contains(glyphKey(code)); }

    int advance(uint code) const;
    int textWidth(const QString &text) const;
    DmdBitmap render(const QString &text) const;
    QStringList wrap(const QString &text, int widthDots) const;
    QStringList paginate(const QString &text, int widthDots, int lines) const;

private:
    struct Metrics
    {
        int first = 0;
        int advance = 0;
        bool lit = false;
    };

    explicit DmdFont(const DmdDocument &doc);
    uint glyphKey(uint code) const;
    const DmdGlyph *glyphFor(uint code) const;
    Metrics metricsFor(uint code) const;

    QHash<uint, DmdGlyph> m_glyphs;
    QSize m_cell;
    QHash<uint, Metrics> m_metrics;
};

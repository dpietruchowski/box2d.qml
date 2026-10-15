#pragma once

#include <QByteArray>
#include <QColor>
#include <QHash>
#include <QSize>
#include <QString>
#include <QVector>

#include <functional>
#include <memory>

class DmdFont;

struct DmdMessage
{
    enum Severity { Warning, Error };
    Severity severity = Error;
    int line = 0;
    QString text;

    QString toString() const;
};

struct DmdPaletteEntry
{
    enum Kind {
        Off,
        None,
        Color,
        Base
    };
    Kind kind = None;
    QRgb color = 0;
    int percent = 100;

    bool operator==(const DmdPaletteEntry &o) const
    {
        return kind == o.kind && color == o.color && percent == o.percent;
    }
};

struct DmdFrame
{
    int x = 0;
    int y = 0;
    int width = 0;
    int height = 0;
    int durationMs = 0;
    QByteArray cells;
};

struct DmdCoord
{
    enum Kind { Number, Start, Center, End };
    Kind kind = Center;
    int value = 0;
};

struct DmdTextLayer
{
    enum Scroll { NoScroll, Left, Right, Up, Down };

    QString text;
    QString font = QStringLiteral("5x7");
    std::shared_ptr<const DmdFont> resolvedFont;
    int color = 0;
    DmdCoord x;
    DmdCoord y;
    Scroll scroll = NoScroll;
    int speed = 30;
    int loop = 1;
    int blinkMs = 0;
    int gap = -1;
    int fromMs = 0;
    int toMs = -1;
    int line = 0;
};

struct DmdGlyph
{
    int width = 0;
    int height = 0;
    QByteArray bits;
};

struct DmdLayer
{
    enum Kind { Image, Text };
    Kind kind = Image;
    int textIndex = -1;
};

using DmdSourceLoader = std::function<bool(const QString &path, QString *text, QString *error)>;

class DmdDocument
{
public:
    static constexpr int maxWidth = 256;
    static constexpr int maxHeight = 128;
    static constexpr int maxFrames = 512;
    static constexpr int defaultFps = 10;
    static constexpr int maxIncludeDepth = 4;
    static constexpr int offIndex = 0;
    static constexpr int noneIndex = 1;

    static DmdDocument parse(const QString &text, const QString &path = QString(),
                             const DmdSourceLoader &loader = DmdSourceLoader(),
                             int includeDepth = 0);
    static DmdDocument load(const QString &pathOrUrl);

    bool isValid() const { return errorCount() == 0; }
    const QVector<DmdMessage> &messages() const { return m_messages; }
    int errorCount() const;
    int warningCount() const;

    bool isFont() const { return !fontCell.isEmpty(); }
    int frameDurationMs(const DmdFrame &frame) const;
    int imageLengthMs() const;

    QString sourcePath;
    QString name;
    int version = 0;
    QSize size;
    int fps = defaultFps;
    int loop = 1;
    int durationMs = 0;
    QVector<DmdPaletteEntry> entries;
    QVector<DmdFrame> frames;
    QVector<DmdTextLayer> texts;
    QVector<DmdLayer> layers;

    QSize fontCell;
    QHash<uint, DmdGlyph> glyphs;

private:
    friend class DmdParser;
    int entryFor(const DmdPaletteEntry &entry);
    QVector<DmdMessage> m_messages;
};

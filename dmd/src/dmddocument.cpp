#include "dmddocument.h"

#include "dmdfont.h"
#include "dmdsource.h"

#include <QRegularExpression>

#include <algorithm>

QString DmdMessage::toString() const
{
    return line > 0 ? QStringLiteral("line %1: %2").arg(line).arg(text) : text;
}

int DmdDocument::errorCount() const
{
    return int(std::count_if(m_messages.begin(), m_messages.end(),
                             [](const DmdMessage &m) { return m.severity == DmdMessage::Error; }));
}

int DmdDocument::warningCount() const
{
    return m_messages.size() - errorCount();
}

int DmdDocument::frameDurationMs(const DmdFrame &frame) const
{
    return frame.durationMs > 0 ? frame.durationMs : std::max(1, 1000 / std::max(1, fps));
}

int DmdDocument::imageLengthMs() const
{
    int total = 0;
    for (const DmdFrame &f : frames)
        total += frameDurationMs(f);
    return total;
}

int DmdDocument::entryFor(const DmdPaletteEntry &entry)
{
    for (int i = 0; i < entries.size(); ++i) {
        if (entries.at(i) == entry)
            return i;
    }
    if (entries.size() >= 256)
        return -1;
    entries.append(entry);
    return entries.size() - 1;
}

DmdDocument DmdDocument::load(const QString &pathOrUrl)
{
    QString text, error;
    if (!DmdSource::read(pathOrUrl, &text, &error)) {
        DmdDocument doc;
        doc.sourcePath = pathOrUrl;
        doc.m_messages.append({ DmdMessage::Error, 0, error });
        return doc;
    }
    return parse(text, pathOrUrl);
}

namespace {

bool toInt(const QString &s, int *out)
{
    bool ok = false;
    const int v = s.toInt(&ok);
    if (ok)
        *out = v;
    return ok;
}

QString stripLineComment(const QString &s)
{
    bool quoted = false;
    for (int i = 0; i < s.size(); ++i) {
        const QChar c = s.at(i);
        if (quoted && c == QLatin1Char('\\')) {
            ++i;
        } else if (c == QLatin1Char('"')) {
            quoted = !quoted;
        } else if (!quoted && c == QLatin1Char('/') && i + 1 < s.size()
                   && s.at(i + 1) == QLatin1Char('/')
                   && (i == 0 || s.at(i - 1).isSpace())) {
            return s.left(i);
        }
    }
    return s;
}

QStringList splitWords(const QString &s)
{
    return s.split(QRegularExpression(QStringLiteral("\\s+")), Qt::SkipEmptyParts);
}

bool isPaletteChar(QChar c)
{
    return c.unicode() > 0x20 && c.unicode() < 0x7f;
}

}

class DmdParser
{
public:
    DmdParser(DmdDocument &doc, const DmdSourceLoader &loader, int depth)
        : m_doc(doc), m_loader(loader), m_depth(depth)
    {
        m_doc.entries = { { DmdPaletteEntry::Off, 0, 100 }, { DmdPaletteEntry::None, 0, 100 } };
        std::fill(std::begin(m_charMap), std::end(m_charMap), -1);
        m_charMap[int('.')] = DmdDocument::offIndex;
        m_charMap[int('_')] = DmdDocument::noneIndex;
        setBase('#', 100);
        setBase('+', 50);
        setBase('-', 25);
        setColor('R', 0xffff0000);
        setColor('G', 0xff00ff00);
        setColor('B', 0xff0000ff);
        setColor('Y', 0xffffd800);
        setColor('O', 0xffff8800);
        setColor('W', 0xffffffff);
        setColor('C', 0xff00ffff);
        setColor('M', 0xffff00ff);
        setColor('K', 0xff000000);
    }

    void run(const QString &text)
    {
        const QStringList lines = text.split(QLatin1Char('\n'));
        for (int i = 0; i < lines.size(); ++i) {
            QString raw = lines.at(i);
            if (raw.endsWith(QLatin1Char('\r')))
                raw.chop(1);
            handleLine(i + 1, raw);
        }
        if (m_mode != Normal) {
            error(m_block.startLine, QStringLiteral("'%1' block is missing its 'end'").arg(m_block.keyword));
        }
        if (m_doc.version == 0 && !m_sawContent)
            error(1, QStringLiteral("empty file: the first line must be 'dmd 1'"));
    }

private:
    enum Mode { Normal, Palette, Grid, SkipBlock };

    struct Block
    {
        QString keyword;
        int startLine = 0;
        int x = 0;
        int y = 0;
        int ms = 0;
        bool sprite = false;
        uint glyphCode = 0;
        bool isGlyph = false;
        QStringList rows;
        QVector<int> rowLines;
    };

    void error(int line, const QString &text)
    {
        m_doc.m_messages.append({ DmdMessage::Error, line, text });
    }

    void warn(int line, const QString &text)
    {
        m_doc.m_messages.append({ DmdMessage::Warning, line, text });
    }

    void setBase(char ch, int percent)
    {
        m_charMap[int(ch)] = m_doc.entryFor({ DmdPaletteEntry::Base, 0, percent });
    }

    void setColor(char ch, QRgb argb)
    {
        m_charMap[int(ch)] = m_doc.entryFor({ DmdPaletteEntry::Color, argb, 100 });
    }

    bool parseColor(const QString &token, DmdPaletteEntry *out) const
    {
        const QString lower = token.toLower();
        if (lower == QLatin1String("off")) {
            *out = { DmdPaletteEntry::Off, 0, 100 };
            return true;
        }
        if (lower == QLatin1String("none")) {
            *out = { DmdPaletteEntry::None, 0, 100 };
            return true;
        }
        const QColor c(token);
        if (!c.isValid())
            return false;
        *out = { DmdPaletteEntry::Color, c.rgba(), 100 };
        return true;
    }

    int entryOrError(int line, const DmdPaletteEntry &e)
    {
        const int idx = m_doc.entryFor(e);
        if (idx < 0) {
            error(line, QStringLiteral("too many distinct colours (max 256)"));
            return DmdDocument::noneIndex;
        }
        return idx;
    }

    bool colorRef(int line, const QString &token, int *index)
    {
        if (token.size() == 1 && isPaletteChar(token.at(0))) {
            const int idx = m_charMap[token.at(0).unicode()];
            if (idx < 0) {
                error(line, QStringLiteral("unknown palette character '%1'").arg(token));
                return false;
            }
            *index = idx;
            return true;
        }
        DmdPaletteEntry e;
        if (!parseColor(token, &e)) {
            error(line, QStringLiteral("unknown colour '%1'").arg(token));
            return false;
        }
        *index = entryOrError(line, e);
        return true;
    }

    void handleLine(int line, const QString &raw)
    {
        switch (m_mode) {
        case Grid:
            handleGridLine(line, raw);
            return;
        case Palette:
            handlePaletteLine(line, raw);
            return;
        case SkipBlock:
            if (raw.trimmed() == QLatin1String("end"))
                m_mode = Normal;
            return;
        case Normal:
            break;
        }

        if (raw.startsWith(QLatin1Char('#')))
            return;
        const QString s = stripLineComment(raw).trimmed();
        if (s.isEmpty())
            return;

        const int space = s.indexOf(QRegularExpression(QStringLiteral("\\s")));
        const QString cmd = (space < 0 ? s : s.left(space)).toLower();
        const QString rest = space < 0 ? QString() : s.mid(space).trimmed();

        if (!m_sawContent) {
            m_sawContent = true;
            if (cmd != QLatin1String("dmd"))
                error(line, QStringLiteral("the first line must be 'dmd 1'"));
        }

        if (cmd == QLatin1String("dmd"))
            cmdHeader(line, rest);
        else if (cmd == QLatin1String("name"))
            m_doc.name = rest;
        else if (cmd == QLatin1String("size"))
            cmdSize(line, rest);
        else if (cmd == QLatin1String("fps"))
            cmdNumber(line, cmd, rest, 1, 120, &m_doc.fps);
        else if (cmd == QLatin1String("loop"))
            cmdNumber(line, cmd, rest, 0, 1000000, &m_doc.loop);
        else if (cmd == QLatin1String("duration"))
            cmdNumber(line, cmd, rest, 0, 86400000, &m_doc.durationMs);
        else if (cmd == QLatin1String("palette"))
            cmdPalette(line, rest);
        else if (cmd == QLatin1String("frame"))
            cmdFrame(line, rest);
        else if (cmd == QLatin1String("repeat"))
            cmdRepeat(line, rest);
        else if (cmd == QLatin1String("shift"))
            cmdShift(line, rest);
        else if (cmd == QLatin1String("include"))
            cmdInclude(line, rest);
        else if (cmd == QLatin1String("text"))
            cmdText(line, rest);
        else if (cmd == QLatin1String("font"))
            cmdFont(line, rest);
        else if (cmd == QLatin1String("glyph"))
            cmdGlyph(line, rest);
        else if (cmd == QLatin1String("end"))
            error(line, QStringLiteral("'end' without a matching 'frame', 'palette' or 'glyph'"));
        else
            error(line, QStringLiteral("unknown command '%1'").arg(cmd));
    }

    struct Args
    {
        QHash<QString, QString> values;
        bool ok = true;
    };

    Args parseArgs(int line, const QStringList &words, const QStringList &known)
    {
        Args args;
        for (const QString &w : words) {
            const int eq = w.indexOf(QLatin1Char('='));
            if (eq <= 0) {
                error(line, QStringLiteral("expected key=value, got '%1'").arg(w));
                args.ok = false;
                continue;
            }
            const QString key = w.left(eq).toLower();
            if (!known.contains(key)) {
                warn(line, QStringLiteral("unknown argument '%1' ignored").arg(key));
                continue;
            }
            args.values.insert(key, w.mid(eq + 1));
        }
        return args;
    }

    bool intArg(int line, const Args &args, const QString &key, int min, int max, int *out)
    {
        const auto it = args.values.constFind(key);
        if (it == args.values.constEnd())
            return true;
        int v = 0;
        if (!toInt(it.value(), &v) || v < min || v > max) {
            error(line, QStringLiteral("'%1' must be a number from %2 to %3, got '%4'")
                            .arg(key).arg(min).arg(max).arg(it.value()));
            return false;
        }
        *out = v;
        return true;
    }

    void cmdHeader(int line, const QString &rest)
    {
        if (m_doc.version != 0) {
            error(line, QStringLiteral("duplicate 'dmd' header"));
            return;
        }
        int v = 0;
        if (!toInt(rest, &v) || v != 1) {
            error(line, QStringLiteral("unsupported format version '%1', expected 'dmd 1'").arg(rest));
            m_doc.version = 1;
            return;
        }
        m_doc.version = v;
    }

    void cmdSize(int line, const QString &rest)
    {
        static const QRegularExpression re(QStringLiteral("^(\\d+)\\s*[xX]\\s*(\\d+)$"));
        const auto m = re.match(rest);
        if (!m.hasMatch()) {
            error(line, QStringLiteral("size must look like 'size 32x16', got '%1'").arg(rest));
            return;
        }
        const int w = m.captured(1).toInt();
        const int h = m.captured(2).toInt();
        if (w < 1 || h < 1 || w > DmdDocument::maxWidth || h > DmdDocument::maxHeight) {
            error(line, QStringLiteral("size %1x%2 is out of range (1x1 to %3x%4)")
                            .arg(w).arg(h).arg(DmdDocument::maxWidth).arg(DmdDocument::maxHeight));
            return;
        }
        if (!m_doc.size.isEmpty()) {
            error(line, QStringLiteral("size is already declared as %1x%2")
                            .arg(m_doc.size.width()).arg(m_doc.size.height()));
            return;
        }
        m_doc.size = QSize(w, h);
    }

    void cmdNumber(int line, const QString &cmd, const QString &rest, int min, int max, int *out)
    {
        int v = 0;
        if (!toInt(rest, &v) || v < min || v > max) {
            error(line, QStringLiteral("'%1' must be a number from %2 to %3, got '%4'")
                            .arg(cmd).arg(min).arg(max).arg(rest));
            return;
        }
        *out = v;
    }

    void startBlock(Mode mode, const QString &keyword, int line)
    {
        m_mode = mode;
        m_block = Block();
        m_block.keyword = keyword;
        m_block.startLine = line;
    }

    void cmdPalette(int line, const QString &rest)
    {
        if (!rest.isEmpty())
            warn(line, QStringLiteral("text after 'palette' ignored"));
        if (!m_doc.frames.isEmpty())
            warn(line, QStringLiteral("palette after frames only applies to what follows it"));
        startBlock(Palette, QStringLiteral("palette"), line);
    }

    void handlePaletteLine(int line, const QString &raw)
    {
        const QString s = stripLineComment(raw).trimmed();
        if (s.isEmpty())
            return;
        if (s == QLatin1String("end")) {
            m_mode = Normal;
            return;
        }
        const QStringList words = splitWords(s);
        if (words.size() != 2) {
            error(line, QStringLiteral("palette entry must be '<char> <colour>', got '%1'").arg(s));
            return;
        }
        const QString ch = words.at(0);
        if (ch.size() != 1 || !isPaletteChar(ch.at(0))) {
            error(line, QStringLiteral("palette character must be one printable character other than a space, got '%1'").arg(ch));
            return;
        }
        DmdPaletteEntry e;
        if (!parseColor(words.at(1), &e)) {
            error(line, QStringLiteral("unknown colour '%1'").arg(words.at(1)));
            return;
        }
        const int idx = entryOrError(line, e);
        m_charMap[ch.at(0).unicode()] = idx;
    }

    void cmdFrame(int line, const QString &rest)
    {
        const Args args = parseArgs(line, splitWords(rest), { QStringLiteral("ms"), QStringLiteral("x"), QStringLiteral("y") });
        Block block;
        bool ok = args.ok;
        ok &= intArg(line, args, QStringLiteral("ms"), 1, 3600000, &block.ms);
        ok &= intArg(line, args, QStringLiteral("x"), -100000, 100000, &block.x);
        ok &= intArg(line, args, QStringLiteral("y"), -100000, 100000, &block.y);
        if (m_doc.size.isEmpty()) {
            error(line, QStringLiteral("'frame' needs 'size' declared before it"));
            startBlock(SkipBlock, QStringLiteral("frame"), line);
            return;
        }
        block.sprite = args.values.contains(QStringLiteral("x")) || args.values.contains(QStringLiteral("y"));
        startBlock(ok ? Grid : SkipBlock, QStringLiteral("frame"), line);
        block.keyword = m_block.keyword;
        block.startLine = line;
        m_block = block;
    }

    void handleGridLine(int line, const QString &raw)
    {
        const QString s = raw.trimmed();
        if (s == QLatin1String("end")) {
            if (m_block.isGlyph)
                finishGlyph(line);
            else
                finishFrame(line);
            m_mode = Normal;
            return;
        }
        if (s.isEmpty())
            return;
        m_block.rows.append(s);
        m_block.rowLines.append(line);
    }

    bool frameRoom(int line)
    {
        if (m_doc.frames.size() < DmdDocument::maxFrames)
            return true;
        if (!m_frameLimitReported) {
            error(line, QStringLiteral("too many frames (max %1)").arg(DmdDocument::maxFrames));
            m_frameLimitReported = true;
        }
        return false;
    }

    void addImageLayer()
    {
        const bool has = std::any_of(m_doc.layers.begin(), m_doc.layers.end(),
                                     [](const DmdLayer &l) { return l.kind == DmdLayer::Image; });
        if (!has)
            m_doc.layers.append({ DmdLayer::Image, -1 });
    }

    void finishFrame(int endLine)
    {
        int w = m_doc.size.width();
        int h = m_doc.size.height();
        if (m_block.sprite) {
            w = 0;
            for (const QString &row : std::as_const(m_block.rows))
                w = std::max(w, int(row.size()));
            h = m_block.rows.size();
            if (w == 0) {
                error(m_block.startLine, QStringLiteral("frame has no rows"));
                return;
            }
        }
        DmdFrame frame;
        frame.x = m_block.x;
        frame.y = m_block.y;
        frame.width = w;
        frame.height = h;
        frame.durationMs = m_block.ms;
        frame.cells = QByteArray(w * h, char(DmdDocument::noneIndex));

        const int rows = m_block.rows.size();
        for (int r = 0; r < std::min(rows, h); ++r) {
            const QString &row = m_block.rows.at(r);
            const int rowLine = m_block.rowLines.at(r);
            if (row.size() < w) {
                warn(rowLine, QStringLiteral("row has %1 dots, expected %2 (padded with '_')").arg(row.size()).arg(w));
            } else if (row.size() > w) {
                warn(rowLine, QStringLiteral("row has %1 dots, expected %2 (extra dots ignored)").arg(row.size()).arg(w));
            }
            bool reported = false;
            for (int c = 0; c < std::min(int(row.size()), w); ++c) {
                const QChar ch = row.at(c);
                const int idx = isPaletteChar(ch) ? m_charMap[ch.unicode()] : -1;
                if (idx < 0) {
                    if (!reported) {
                        error(rowLine, QStringLiteral("unknown palette character '%1' at column %2").arg(ch).arg(c + 1));
                        reported = true;
                    }
                    continue;
                }
                frame.cells[r * w + c] = char(idx);
            }
        }
        if (rows < h)
            warn(endLine, QStringLiteral("frame has %1 rows, expected %2 (padded with '_')").arg(rows).arg(h));
        else if (rows > h)
            warn(m_block.rowLines.at(h), QStringLiteral("frame has %1 rows, expected %2 (extra rows ignored)").arg(rows).arg(h));

        if (!frameRoom(m_block.startLine))
            return;
        addImageLayer();
        m_doc.frames.append(frame);
    }

    void cmdRepeat(int line, const QString &rest)
    {
        const QStringList words = splitWords(rest);
        int count = 0;
        if (words.isEmpty() || !toInt(words.first(), &count) || count < 1 || count > DmdDocument::maxFrames) {
            error(line, QStringLiteral("repeat needs a count from 1 to %1, e.g. 'repeat 3'").arg(DmdDocument::maxFrames));
            return;
        }
        if (m_doc.frames.isEmpty()) {
            error(line, QStringLiteral("'repeat' needs a frame before it"));
            return;
        }
        const Args args = parseArgs(line, words.mid(1), { QStringLiteral("ms") });
        int ms = 0;
        if (!args.ok || !intArg(line, args, QStringLiteral("ms"), 1, 3600000, &ms))
            return;
        const DmdFrame last = m_doc.frames.last();
        for (int i = 0; i < count; ++i) {
            if (!frameRoom(line))
                return;
            DmdFrame copy = last;
            if (ms > 0)
                copy.durationMs = ms;
            m_doc.frames.append(copy);
        }
    }

    void cmdShift(int line, const QString &rest)
    {
        const Args args = parseArgs(line, splitWords(rest),
                                    { QStringLiteral("dx"), QStringLiteral("dy"), QStringLiteral("count"), QStringLiteral("ms") });
        int dx = 0, dy = 0, count = 1, ms = 0;
        bool ok = args.ok;
        ok &= intArg(line, args, QStringLiteral("dx"), -100000, 100000, &dx);
        ok &= intArg(line, args, QStringLiteral("dy"), -100000, 100000, &dy);
        ok &= intArg(line, args, QStringLiteral("count"), 1, DmdDocument::maxFrames, &count);
        ok &= intArg(line, args, QStringLiteral("ms"), 1, 3600000, &ms);
        if (!ok)
            return;
        if (m_doc.frames.isEmpty()) {
            error(line, QStringLiteral("'shift' needs a frame before it"));
            return;
        }
        if (dx == 0 && dy == 0)
            warn(line, QStringLiteral("shift without dx or dy just repeats the frame"));
        const DmdFrame last = m_doc.frames.last();
        for (int i = 1; i <= count; ++i) {
            if (!frameRoom(line))
                return;
            DmdFrame next = last;
            next.x = last.x + i * dx;
            next.y = last.y + i * dy;
            if (ms > 0)
                next.durationMs = ms;
            m_doc.frames.append(next);
        }
    }

    void cmdInclude(int line, const QString &rest)
    {
        QString name = rest;
        if (name.size() >= 2 && name.startsWith(QLatin1Char('"')) && name.endsWith(QLatin1Char('"')))
            name = name.mid(1, name.size() - 2);
        if (name.isEmpty()) {
            error(line, QStringLiteral("'include' needs a file name"));
            return;
        }
        if (m_depth >= DmdDocument::maxIncludeDepth) {
            error(line, QStringLiteral("includes nested deeper than %1 levels (a file including itself?)")
                            .arg(DmdDocument::maxIncludeDepth));
            return;
        }
        const QString path = DmdSource::resolve(m_doc.sourcePath, name);
        QString text, err;
        const bool read = m_loader ? m_loader(path, &text, &err) : DmdSource::read(path, &text, &err);
        if (!read) {
            error(line, QStringLiteral("include failed: %1").arg(err));
            return;
        }
        DmdDocument inc = DmdDocument::parse(text, path, m_loader, m_depth + 1);
        for (const DmdMessage &m : inc.messages()) {
            m_doc.m_messages.append({ m.severity, line,
                                      QStringLiteral("in '%1': %2").arg(name, m.toString()) });
        }
        if (inc.frames.isEmpty()) {
            warn(line, QStringLiteral("'%1' has no frames to include").arg(name));
            return;
        }
        if (!inc.texts.isEmpty())
            warn(line, QStringLiteral("text layers of '%1' are not included").arg(name));
        if (m_doc.size.isEmpty())
            m_doc.size = inc.size;

        QVector<int> map(inc.entries.size());
        for (int i = 0; i < inc.entries.size(); ++i)
            map[i] = entryOrError(line, inc.entries.at(i));
        for (DmdFrame frame : inc.frames) {
            if (!frameRoom(line))
                return;
            for (char &c : frame.cells)
                c = char(map.at(uchar(c)));
            addImageLayer();
            m_doc.frames.append(frame);
        }
    }

    void cmdText(int line, const QString &rest)
    {
        if (!rest.startsWith(QLatin1Char('"'))) {
            error(line, QStringLiteral("'text' needs a quoted string, e.g. text \"HELLO\""));
            return;
        }
        DmdTextLayer layer;
        layer.line = line;
        int i = 1;
        bool closed = false;
        for (; i < rest.size(); ++i) {
            const QChar c = rest.at(i);
            if (c == QLatin1Char('\\') && i + 1 < rest.size()
                && (rest.at(i + 1) == QLatin1Char('"') || rest.at(i + 1) == QLatin1Char('\\'))) {
                layer.text += rest.at(++i);
            } else if (c == QLatin1Char('"')) {
                closed = true;
                break;
            } else {
                layer.text += c;
            }
        }
        if (!closed) {
            error(line, QStringLiteral("text is missing its closing quote"));
            return;
        }
        layer.color = m_charMap[int('#')];

        const Args args = parseArgs(line, splitWords(rest.mid(i + 1)),
            { QStringLiteral("font"), QStringLiteral("color"), QStringLiteral("x"), QStringLiteral("y"),
              QStringLiteral("scroll"), QStringLiteral("speed"), QStringLiteral("loop"),
              QStringLiteral("blink"), QStringLiteral("gap"), QStringLiteral("from"), QStringLiteral("to") });
        bool ok = args.ok;
        layer.font = args.values.value(QStringLiteral("font"), layer.font);
        QString fontError;
        layer.resolvedFont = DmdFont::load(layer.font, m_doc.sourcePath, &fontError);
        if (!layer.resolvedFont) {
            error(line, fontError);
            ok = false;
        }
        if (args.values.contains(QStringLiteral("color")))
            ok &= colorRef(line, args.values.value(QStringLiteral("color")), &layer.color);
        ok &= coordArg(line, args, QStringLiteral("x"), QStringLiteral("left"), QStringLiteral("right"), &layer.x);
        ok &= coordArg(line, args, QStringLiteral("y"), QStringLiteral("top"), QStringLiteral("bottom"), &layer.y);
        if (args.values.contains(QStringLiteral("scroll"))) {
            const QString v = args.values.value(QStringLiteral("scroll")).toLower();
            if (v == QLatin1String("none"))
                layer.scroll = DmdTextLayer::NoScroll;
            else if (v == QLatin1String("left"))
                layer.scroll = DmdTextLayer::Left;
            else if (v == QLatin1String("right"))
                layer.scroll = DmdTextLayer::Right;
            else if (v == QLatin1String("up"))
                layer.scroll = DmdTextLayer::Up;
            else if (v == QLatin1String("down"))
                layer.scroll = DmdTextLayer::Down;
            else {
                error(line, QStringLiteral("scroll must be none, left, right, up or down, got '%1'").arg(v));
                ok = false;
            }
        }
        ok &= intArg(line, args, QStringLiteral("speed"), 1, 100000, &layer.speed);
        ok &= intArg(line, args, QStringLiteral("loop"), 0, 1000000, &layer.loop);
        ok &= intArg(line, args, QStringLiteral("blink"), 1, 3600000, &layer.blinkMs);
        ok &= intArg(line, args, QStringLiteral("gap"), 0, 100000, &layer.gap);
        ok &= intArg(line, args, QStringLiteral("from"), 0, 86400000, &layer.fromMs);
        ok &= intArg(line, args, QStringLiteral("to"), 0, 86400000, &layer.toMs);
        if (layer.toMs >= 0 && layer.toMs <= layer.fromMs) {
            error(line, QStringLiteral("'to' (%1) must be greater than 'from' (%2)").arg(layer.toMs).arg(layer.fromMs));
            ok = false;
        }
        if (!ok)
            return;
        m_doc.layers.append({ DmdLayer::Text, int(m_doc.texts.size()) });
        m_doc.texts.append(layer);
    }

    bool coordArg(int line, const Args &args, const QString &key, const QString &startWord,
                  const QString &endWord, DmdCoord *out)
    {
        const auto it = args.values.constFind(key);
        if (it == args.values.constEnd())
            return true;
        const QString v = it.value().toLower();
        int n = 0;
        if (v == startWord)
            *out = { DmdCoord::Start, 0 };
        else if (v == QLatin1String("center"))
            *out = { DmdCoord::Center, 0 };
        else if (v == endWord)
            *out = { DmdCoord::End, 0 };
        else if (toInt(v, &n))
            *out = { DmdCoord::Number, n };
        else {
            error(line, QStringLiteral("'%1' must be a number, %2, center or %3, got '%4'")
                            .arg(key, startWord, endWord, v));
            return false;
        }
        return true;
    }

    void cmdFont(int line, const QString &rest)
    {
        static const QRegularExpression re(QStringLiteral("^(\\d+)\\s*[xX]\\s*(\\d+)$"));
        const auto m = re.match(rest);
        if (!m.hasMatch() || m.captured(1).toInt() < 1 || m.captured(2).toInt() < 1) {
            error(line, QStringLiteral("font must look like 'font 5x7', got '%1'").arg(rest));
            return;
        }
        if (!m_doc.fontCell.isEmpty()) {
            error(line, QStringLiteral("font is already declared"));
            return;
        }
        m_doc.fontCell = QSize(m.captured(1).toInt(), m.captured(2).toInt());
    }

    void cmdGlyph(int line, const QString &rest)
    {
        uint code = 0;
        bool ok = true;
        if (rest.size() == 1) {
            code = rest.at(0).unicode();
        } else if (rest.compare(QLatin1String("space"), Qt::CaseInsensitive) == 0) {
            code = 32;
        } else if (rest.startsWith(QLatin1String("0x"), Qt::CaseInsensitive)) {
            code = rest.mid(2).toUInt(&ok, 16);
        } else {
            ok = false;
        }
        if (!ok || code == 0) {
            error(line, QStringLiteral("glyph name must be one character, 'space' or 0xNN, got '%1'").arg(rest));
            startBlock(SkipBlock, QStringLiteral("glyph"), line);
            return;
        }
        if (m_doc.fontCell.isEmpty()) {
            error(line, QStringLiteral("'glyph' needs 'font' declared before it"));
            startBlock(SkipBlock, QStringLiteral("glyph"), line);
            return;
        }
        startBlock(Grid, QStringLiteral("glyph"), line);
        m_block.isGlyph = true;
        m_block.glyphCode = code;
    }

    void finishGlyph(int endLine)
    {
        Q_UNUSED(endLine)
        DmdGlyph glyph;
        glyph.height = m_block.rows.size();
        for (const QString &row : std::as_const(m_block.rows))
            glyph.width = std::max(glyph.width, int(row.size()));
        glyph.bits = QByteArray(glyph.width * glyph.height, '\0');
        for (int r = 0; r < glyph.height; ++r) {
            const QString &row = m_block.rows.at(r);
            const int rowLine = m_block.rowLines.at(r);
            if (row.size() < glyph.width)
                warn(rowLine, QStringLiteral("glyph row has %1 dots, expected %2 (padded with '.')").arg(row.size()).arg(glyph.width));
            for (int c = 0; c < row.size(); ++c) {
                const QChar ch = row.at(c);
                if (ch == QLatin1Char('#')) {
                    glyph.bits[r * glyph.width + c] = 1;
                } else if (ch != QLatin1Char('.') && ch != QLatin1Char('_')) {
                    error(rowLine, QStringLiteral("glyph rows may only use '#' and '.', got '%1' at column %2").arg(ch).arg(c + 1));
                    break;
                }
            }
        }
        if (glyph.height != m_doc.fontCell.height()) {
            warn(m_block.startLine, QStringLiteral("glyph has %1 rows, the font is %2 high")
                                        .arg(glyph.height).arg(m_doc.fontCell.height()));
        }
        if (glyph.width > m_doc.fontCell.width()) {
            warn(m_block.startLine, QStringLiteral("glyph is %1 wide, the font is %2 wide")
                                        .arg(glyph.width).arg(m_doc.fontCell.width()));
        }
        if (m_doc.glyphs.contains(m_block.glyphCode))
            warn(m_block.startLine, QStringLiteral("glyph defined twice, the later one wins"));
        m_doc.glyphs.insert(m_block.glyphCode, glyph);
    }

    DmdDocument &m_doc;
    const DmdSourceLoader &m_loader;
    int m_depth;
    int m_charMap[128];
    Mode m_mode = Normal;
    Block m_block;
    bool m_sawContent = false;
    bool m_frameLimitReported = false;
};

DmdDocument DmdDocument::parse(const QString &text, const QString &path,
                               const DmdSourceLoader &loader, int includeDepth)
{
    DmdDocument doc;
    doc.sourcePath = path;
    DmdParser parser(doc, loader, includeDepth);
    parser.run(text);
    return doc;
}

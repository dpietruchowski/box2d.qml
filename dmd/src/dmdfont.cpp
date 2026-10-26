#include "dmdfont.h"

#include "dmdsource.h"

#include <QMutex>
#include <QMutexLocker>

#include <algorithm>

namespace {

const QStringList &builtIns()
{
    static const QStringList names{ QStringLiteral("3x5"), QStringLiteral("5x7"), QStringLiteral("8x8"),
                                    QStringLiteral("10x14") };
    return names;
}

QMutex cacheMutex;

QHash<QString, std::shared_ptr<const DmdFont>> &cache()
{
    static QHash<QString, std::shared_ptr<const DmdFont>> c;
    return c;
}

void inkColumns(const DmdGlyph &g, int *first, int *last)
{
    *first = g.width;
    *last = -1;
    for (int y = 0; y < g.height; ++y) {
        for (int x = 0; x < g.width; ++x) {
            if (g.bits.at(y * g.width + x)) {
                *first = std::min(*first, x);
                *last = std::max(*last, x);
            }
        }
    }
}

}

bool DmdFont::isBuiltIn(const QString &name)
{
    return builtIns().contains(name);
}

QStringList DmdFont::builtInNames()
{
    return builtIns();
}

DmdFont::DmdFont(const DmdDocument &doc)
    : m_glyphs(doc.glyphs), m_cell(doc.fontCell)
{
    for (auto it = m_glyphs.constBegin(); it != m_glyphs.constEnd(); ++it) {
        int first, last;
        inkColumns(it.value(), &first, &last);
        if (last < first)
            m_metrics.insert(it.key(), { 0, it.value().width, false });
        else
            m_metrics.insert(it.key(), { first, last - first + 1 + letterSpacing, true });
    }
}

std::shared_ptr<const DmdFont> DmdFont::load(const QString &name, const QString &basePath,
                                             QString *error)
{
    QString path;
    if (isBuiltIn(name)) {
        path = QStringLiteral(":/dmd/fonts/%1.dmd").arg(name);
    } else if (name.endsWith(QLatin1String(".dmd"), Qt::CaseInsensitive)) {
        path = DmdSource::resolve(basePath, name);
    } else {
        if (error) {
            *error = QStringLiteral("unknown font '%1' (built-in: %2, or the path of a .dmd font file)")
                         .arg(name, builtIns().join(QLatin1String(", ")));
        }
        return nullptr;
    }

    {
        QMutexLocker locker(&cacheMutex);
        const auto hit = cache().constFind(path);
        if (hit != cache().constEnd())
            return hit.value();
    }

    const DmdDocument doc = DmdDocument::load(path);
    if (!doc.isValid()) {
        if (error) {
            *error = QStringLiteral("font '%1' has errors: %2")
                         .arg(name, doc.messages().first().toString());
        }
        return nullptr;
    }
    if (!doc.isFont()) {
        if (error)
            *error = QStringLiteral("'%1' is not a font file (it has no 'font' line)").arg(name);
        return nullptr;
    }
    std::shared_ptr<const DmdFont> font(new DmdFont(doc));
    QMutexLocker locker(&cacheMutex);
    return cache().insert(path, font).value();
}

uint DmdFont::glyphKey(uint code) const
{
    if (m_glyphs.contains(code))
        return code;
    const char32_t ucs4 = static_cast<char32_t>(code);
    const QString character = QString::fromUcs4(&ucs4, 1);
    const auto upper = character.toUpper().toUcs4();
    if (upper.size() == 1 && m_glyphs.contains(upper.first()))
        return upper.first();
    const auto base = character.normalized(QString::NormalizationForm_D).toUcs4();
    if (base.size() > 1 && base.first() != code) {
        if (m_glyphs.contains(base.first()))
            return base.first();
        const auto baseUpper = QString::fromUcs4(&base.first(), 1).toUpper().toUcs4();
        if (baseUpper.size() == 1 && m_glyphs.contains(baseUpper.first()))
            return baseUpper.first();
    }
    return code;
}

const DmdGlyph *DmdFont::glyphFor(uint code) const
{
    auto it = m_glyphs.constFind(glyphKey(code));
    if (it == m_glyphs.constEnd())
        it = m_glyphs.constFind('?');
    return it == m_glyphs.constEnd() ? nullptr : &it.value();
}

DmdFont::Metrics DmdFont::metricsFor(uint code) const
{
    const uint key = glyphKey(code);
    auto it = m_metrics.constFind(m_glyphs.contains(key) ? key : uint('?'));
    return it == m_metrics.constEnd() ? Metrics{ 0, m_cell.width(), false } : it.value();
}

int DmdFont::advance(uint code) const
{
    return metricsFor(code).advance;
}

int DmdFont::textWidth(const QString &text) const
{
    int width = 0;
    int trailing = 0;
    for (const uint code : text.toUcs4()) {
        const Metrics m = metricsFor(code);
        width += m.advance;
        trailing = m.lit ? letterSpacing : 0;
    }
    return width - trailing;
}

QStringList DmdFont::wrap(const QString &text, int widthDots) const
{
    QStringList lines;
    const QStringList paragraphs = text.split(QLatin1Char('\n'));
    for (const QString &paragraph : paragraphs) {
        QString line;
        const QStringList words = paragraph.split(QLatin1Char(' '), Qt::SkipEmptyParts);
        for (QString word : words) {
            while (textWidth(word) > widthDots && word.size() > 1) {
                int fit = 1;
                while (fit < word.size() - 1 && textWidth(word.left(fit + 1)) <= widthDots)
                    ++fit;
                if (!line.isEmpty()) {
                    lines.append(line);
                    line.clear();
                }
                lines.append(word.left(fit));
                word = word.mid(fit);
            }
            const QString candidate = line.isEmpty() ? word : line + QLatin1Char(' ') + word;
            if (line.isEmpty() || textWidth(candidate) <= widthDots) {
                line = candidate;
            } else {
                lines.append(line);
                line = word;
            }
        }
        lines.append(line);
    }
    while (lines.size() > 1 && lines.last().isEmpty())
        lines.removeLast();
    return lines;
}

QStringList DmdFont::paginate(const QString &text, int widthDots, int lines) const
{
    const QStringList wrapped = wrap(text, widthDots);
    const int perPage = std::max(1, lines);
    QStringList pages;
    for (int i = 0; i < wrapped.size(); i += perPage)
        pages.append(wrapped.mid(i, perPage).join(QLatin1Char('\n')));
    if (pages.isEmpty())
        pages.append(QString());
    return pages;
}

DmdBitmap DmdFont::render(const QString &text) const
{
    DmdBitmap bmp;
    bmp.width = textWidth(text);
    bmp.height = height();
    if (bmp.isEmpty())
        return DmdBitmap();
    bmp.bits = QByteArray(bmp.width * bmp.height, '\0');

    int x = 0;
    for (const uint code : text.toUcs4()) {
        const Metrics m = metricsFor(code);
        if (const DmdGlyph *g = glyphFor(code)) {
            for (int gy = 0; gy < std::min(g->height, bmp.height); ++gy) {
                for (int gx = m.first; gx < g->width; ++gx) {
                    const int dx = x + gx - m.first;
                    if (g->bits.at(gy * g->width + gx) && dx < bmp.width)
                        bmp.bits[gy * bmp.width + dx] = 1;
                }
            }
        }
        x += m.advance;
    }
    return bmp;
}

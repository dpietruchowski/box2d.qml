#include "gamelanguage.h"

#include "gamesettings.h"

#include <QCoreApplication>
#include <QQmlEngine>

namespace
{

struct Language
{
    const char *code;
    const char *name;
};

constexpr Language Languages[] = {
    { "id", "Bahasa Indonesia" },
    { "de", "Deutsch" },
    { "en", "English" },
    { "es", "Español" },
    { "fr", "Français" },
    { "it", "Italiano" },
    { "pl", "Polski" },
    { "pt", "Português" },
    { "tr", "Türkçe" },
    { "ru", "Русский" },
};

constexpr auto FallbackLanguage = "en";

}

GameLanguage::GameLanguage(GameSettings *settings, QObject *parent)
    : QObject(parent)
    , m_settings(settings)
{
    const QString saved = m_settings->language();
    apply(codes().contains(saved) ? saved : suggestedFor(QLocale::system().uiLanguages()));
}

GameLanguage::~GameLanguage()
{
    QCoreApplication::removeTranslator(&m_translator);
}

QStringList GameLanguage::codes()
{
    QStringList list;
    for (const Language &language : Languages)
        list.append(QString::fromLatin1(language.code));
    return list;
}

QString GameLanguage::translationFile(const QString &code)
{
    return QStringLiteral(":/i18n/pinball_%1.qm").arg(code);
}

QString GameLanguage::suggestedFor(const QStringList &uiLanguages)
{
    const QStringList known = codes();
    for (const QString &tag : uiLanguages) {
        const QString code = QLocale(tag).name().section(QLatin1Char('_'), 0, 0);
        if (known.contains(code))
            return code;
    }
    return QString::fromLatin1(FallbackLanguage);
}

bool GameLanguage::chosen() const
{
    return codes().contains(m_settings->language());
}

QVariantList GameLanguage::languages() const
{
    QVariantList list;
    for (const Language &language : Languages)
        list.append(QVariantMap{ { QStringLiteral("code"), QString::fromLatin1(language.code) },
                                 { QStringLiteral("name"), QString::fromUtf8(language.name) } });
    return list;
}

void GameLanguage::setEngine(QQmlEngine *engine)
{
    m_engine = engine;
    if (m_engine)
        m_engine->setUiLanguage(m_current);
}

void GameLanguage::preview(const QString &code)
{
    if (codes().contains(code))
        apply(code);
}

void GameLanguage::choose(const QString &code)
{
    if (!codes().contains(code))
        return;
    const bool wasChosen = chosen();
    apply(code);
    m_settings->setLanguage(code);
    if (!wasChosen)
        emit chosenChanged();
}

QString GameLanguage::upper(const QString &text) const
{
    return QLocale(m_current).toUpper(text);
}

void GameLanguage::apply(const QString &code)
{
    if (code == m_current)
        return;
    QCoreApplication::removeTranslator(&m_translator);
    if (code != QLatin1String(sourceLanguage)) {
        if (m_translator.load(translationFile(code)))
            QCoreApplication::installTranslator(&m_translator);
        else
            qWarning() << "missing translation" << translationFile(code);
    }
    QLocale::setDefault(QLocale(code));
    m_current = code;
    if (m_engine) {
        m_engine->setUiLanguage(code);
        m_engine->retranslate();
    }
    emit currentChanged();
}

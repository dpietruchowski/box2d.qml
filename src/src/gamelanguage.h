#pragma once

#include <QLocale>
#include <QObject>
#include <QPointer>
#include <QStringList>
#include <QTranslator>
#include <QVariantList>

class GameSettings;
class QQmlEngine;

class GameLanguage : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString current READ current NOTIFY currentChanged)
    Q_PROPERTY(bool chosen READ chosen NOTIFY chosenChanged)
    Q_PROPERTY(QVariantList languages READ languages CONSTANT)

public:
    static constexpr auto sourceLanguage = "pl";

    explicit GameLanguage(GameSettings *settings, QObject *parent = nullptr);
    ~GameLanguage() override;

    static QStringList codes();
    static QString translationFile(const QString &code);
    static QString suggestedFor(const QStringList &uiLanguages);

    QString current() const { return m_current; }
    bool chosen() const;
    QVariantList languages() const;
    void setEngine(QQmlEngine *engine);

    Q_INVOKABLE void preview(const QString &code);
    Q_INVOKABLE void choose(const QString &code);
    Q_INVOKABLE QString upper(const QString &text) const;

signals:
    void currentChanged();
    void chosenChanged();

private:
    void apply(const QString &code);

    GameSettings *m_settings;
    QPointer<QQmlEngine> m_engine;
    QTranslator m_translator;
    QString m_current;
};

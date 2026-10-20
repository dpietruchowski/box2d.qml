#pragma once

#include <QObject>
#include <QString>

#include <memory>

class GameMusic : public QObject
{
    Q_OBJECT
    Q_PROPERTY(qreal volume READ volume WRITE setVolume NOTIFY volumeChanged)
    Q_PROPERTY(QString current READ current NOTIFY currentChanged)

public:
    explicit GameMusic(QObject *parent = nullptr);
    ~GameMusic() override;

    Q_INVOKABLE void play(const QString &name);
    Q_INVOKABLE void stop();

    qreal volume() const;
    void setVolume(qreal volume);
    QString current() const;

signals:
    void volumeChanged();
    void currentChanged();

private:
    struct Backend;

    void suspend(bool suspended);

    std::unique_ptr<Backend> m_backend;
    QString m_current;
    qreal m_volume = 0.6;
    bool m_suspended = false;
};

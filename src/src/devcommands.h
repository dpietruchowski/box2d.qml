#pragma once

#include <QObject>
#include <QString>
#include <QTimer>

class DevCommands : public QObject
{
    Q_OBJECT

public:
    explicit DevCommands(QObject *parent = nullptr);

    void start();

signals:
    void received(const QString &command);

private:
    static constexpr int PollMs = 200;

    void poll();

    QString m_path;
    QTimer m_timer;
};

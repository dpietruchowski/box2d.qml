#include "devcommands.h"

#include <QDir>
#include <QFile>
#include <QLoggingCategory>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QtDebug>

DevCommands::DevCommands(QObject *parent)
    : QObject(parent)
{
    m_timer.setInterval(PollMs);
    connect(&m_timer, &QTimer::timeout, this, &DevCommands::poll);
}

void DevCommands::start()
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dir);
    m_path = dir + QStringLiteral("/dev_commands.txt");
    QFile::remove(m_path);
    m_timer.start();
    qInfo().noquote() << "DEV commands file" << m_path;
}

void DevCommands::poll()
{
    QFile file(m_path);
    if (!file.exists() || !file.open(QIODevice::ReadOnly))
        return;
    const QString text = QString::fromUtf8(file.readAll());
    file.close();
    file.remove();
    const QStringList commands = text.split(QRegularExpression(QStringLiteral("\\s+")), Qt::SkipEmptyParts);
    for (const QString &command : commands) {
        qInfo().noquote() << "DEV command" << command;
        if (command.startsWith(QStringLiteral("log:")))
            QLoggingCategory::setFilterRules(command.mid(4).replace(QLatin1Char(','), QLatin1Char('\n')));
        else
            emit received(command);
    }
}

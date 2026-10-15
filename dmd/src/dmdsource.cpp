#include "dmdsource.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>
#include <QUrl>

QString DmdSource::toLocalPath(const QString &pathOrUrl)
{
    if (pathOrUrl.startsWith(QLatin1String("qrc:")))
        return QLatin1Char(':') + QString(pathOrUrl.mid(4)).replace(QRegularExpression(QStringLiteral("^/+")), QStringLiteral("/"));
    if (pathOrUrl.startsWith(QLatin1String("file:")))
        return QUrl(pathOrUrl).toLocalFile();
    return pathOrUrl;
}

QString DmdSource::resolve(const QString &base, const QString &relative)
{
    const QString rel = toLocalPath(relative);
    if (rel.startsWith(QLatin1Char(':')) || QDir::isAbsolutePath(rel) || base.isEmpty())
        return rel;
    return QDir::cleanPath(QFileInfo(toLocalPath(base)).path() + QLatin1Char('/') + rel);
}

bool DmdSource::read(const QString &pathOrUrl, QString *text, QString *error)
{
    QFile file(toLocalPath(pathOrUrl));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        if (error)
            *error = QStringLiteral("cannot open '%1': %2").arg(pathOrUrl, file.errorString());
        return false;
    }
    *text = QString::fromUtf8(file.readAll());
    return true;
}

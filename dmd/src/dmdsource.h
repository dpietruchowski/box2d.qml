#pragma once

#include <QString>

namespace DmdSource {

QString toLocalPath(const QString &pathOrUrl);

QString resolve(const QString &base, const QString &relative);

bool read(const QString &pathOrUrl, QString *text, QString *error);

}

#include "dmdqmlmodule.h"

#include "dotmatrixdisplay.h"

#include <QtQml>

void DmdQmlModule::registerTypes()
{
    qmlRegisterType<DotMatrixDisplay>("Dmd", 1, 0, "DotMatrixDisplay");
}

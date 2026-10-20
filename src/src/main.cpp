#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QTextStream>
#include <QDateTime>
#include <QMutex>
#include <QQmlContext>
#include <QQuickWindow>
#include <QTimer>
#include <qb2qmlmodule.h>
#include <QtQml/qqml.h>
#include <dmdqmlmodule.h>
#include "devcommands.h"
#include "framemeter.h"
#include "gamesettings.h"
#include "gamehaptics.h"
#include "gamemusic.h"
#include "gamesound.h"
#include "glowimageprovider.h"
#include "queststate.h"
#include "tapsensor.h"
#include "qmlutils/coloredsvgprovider.h"

#ifdef QML_LIVE_ENABLED
#include <filewatcher.h>
#endif

static QFile *logFile = nullptr;
static QMutex logMutex;

void messageHandler(QtMsgType type, const QMessageLogContext &context, const QString &msg)
{
    QMutexLocker locker(&logMutex);

    QString timestamp = QDateTime::currentDateTime().toString("yyyy-MM-dd HH:mm:ss.zzz");
    QString typeStr;

    switch (type)
    {
    case QtDebugMsg:
        typeStr = "DEBUG";
        break;
    case QtInfoMsg:
        typeStr = "INFO";
        break;
    case QtWarningMsg:
        typeStr = "WARNING";
        break;
    case QtCriticalMsg:
        typeStr = "CRITICAL";
        break;
    case QtFatalMsg:
        typeStr = "FATAL";
        break;
    }

    QString formattedMsg = QString("[%1] [%2] %3").arg(timestamp, typeStr, msg);

    fprintf(stderr, "%s\n", formattedMsg.toLocal8Bit().constData());
    fflush(stderr);

    if (logFile && logFile->isOpen())
    {
        QTextStream stream(logFile);
        stream << formattedMsg << "\n";
        stream.flush();
    }

    if (type == QtFatalMsg)
    {
        abort();
    }
}

struct LogFileGuard
{
    ~LogFileGuard()
    {
        qInstallMessageHandler(nullptr);
        if (logFile)
        {
            logFile->close();
            delete logFile;
            logFile = nullptr;
        }
    }
};

int main(int argc, char *argv[])
{
    LogFileGuard logFileGuard;
#ifndef Q_OS_ANDROID
    logFile = new QFile("box2d_app.log");
#endif
    if (logFile && logFile->open(QIODevice::WriteOnly | QIODevice::Append | QIODevice::Text))
    {
        qInstallMessageHandler(messageHandler);
        qInfo() << "Application started";
    }

    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("box2dqml"));
    app.setApplicationName(QStringLiteral("Pinball"));
    app.setApplicationDisplayName(QStringLiteral("Pinball Tales"));

    QB2QmlModule::registerTypes();
    DmdQmlModule::registerTypes();

    qmlRegisterType<ColoredSvgProvider>("Pinball", 1, 0, "ColoredSvgProvider");

    GameSettings gameSettings;
    qmlRegisterSingletonInstance("Pinball", 1, 0, "GameSettings", &gameSettings);

    TapSensor tapSensor;
    tapSensor.setSensitivity(gameSettings.tapSensitivity());
    tapSensor.setEnabled(gameSettings.tapEnabled());
    QObject::connect(&gameSettings, &GameSettings::tapSensitivityChanged, &tapSensor,
                     [&gameSettings, &tapSensor]() { tapSensor.setSensitivity(gameSettings.tapSensitivity()); });
    QObject::connect(&gameSettings, &GameSettings::tapEnabledChanged, &tapSensor,
                     [&gameSettings, &tapSensor]() { tapSensor.setEnabled(gameSettings.tapEnabled()); });
    qmlRegisterSingletonInstance("Pinball", 1, 0, "TapSensor", &tapSensor);

    GameHaptics gameHaptics(&tapSensor);
    qmlRegisterSingletonInstance("Pinball", 1, 0, "GameHaptics", &gameHaptics);

    GameSound gameSound;
    qmlRegisterSingletonInstance("Pinball", 1, 0, "GameSound", &gameSound);

    GameMusic gameMusic;
    qmlRegisterSingletonInstance("Pinball", 1, 0, "GameMusic", &gameMusic);
    gameMusic.play(QStringLiteral("night_watch"));

    QuestState quest;
    if (!quest.loadData(QStringLiteral(":/story/floors.json"), QStringLiteral(":/story/texts_pl.json")))
        qCritical() << "story data failed to load";
    qmlRegisterSingletonInstance("Pinball", 1, 0, "Quest", &quest);

    FrameMeter frameMeter;
    qmlRegisterSingletonInstance("Pinball", 1, 0, "FrameMeter", &frameMeter);

    DevCommands devCommands;
#ifndef QT_NO_DEBUG
    devCommands.start();
    frameMeter.watchStalls();
#endif
    qmlRegisterSingletonInstance("Pinball", 1, 0, "DevCommands", &devCommands);

    QQmlApplicationEngine engine;
    engine.addImageProvider(QStringLiteral("glow"), new GlowImageProvider);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated, &frameMeter,
                     [&frameMeter](QObject *object, const QUrl &) { frameMeter.attach(qobject_cast<QQuickWindow *>(object)); });
#ifndef QT_NO_DEBUG
    engine.rootContext()->setContextProperty(QStringLiteral("devBuild"), true);
#else
    engine.rootContext()->setContextProperty(QStringLiteral("devBuild"), false);
#endif

    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, []()
                     { QCoreApplication::exit(-1); }, Qt::QueuedConnection);

#ifdef QML_LIVE_ENABLED
    const QString qmlDir = QStringLiteral(QML_SOURCE_DIR);
    const QString rootQml = qEnvironmentVariable("LIGHTHOUSE_ROOT", qmlDir + "/main.qml");
    engine.rootContext()->setContextProperty(QStringLiteral("harnessArgs"), qEnvironmentVariable("LIGHTHOUSE_ARGS"));
    QStringList symbolNames;
    const QStringList symbolFiles = QDir(QStringLiteral(":/symbols")).entryList({ QStringLiteral("*.svg") }, QDir::Files, QDir::Name);
    for (const QString &file : symbolFiles)
        symbolNames.append(QFileInfo(file).completeBaseName());
    engine.rootContext()->setContextProperty(QStringLiteral("symbolNames"), symbolNames);
    engine.load(QUrl::fromLocalFile(QFileInfo(rootQml).absoluteFilePath()));

    const QString grabPath = qEnvironmentVariable("LIGHTHOUSE_GRAB");
    if (!grabPath.isEmpty()) {
        bool hasDelay = false;
        const qint64 parsedDelay = qEnvironmentVariableIntValue("LIGHTHOUSE_GRAB_MS", &hasDelay);
        const int delayMs = hasDelay ? int(parsedDelay) : 1500;
        QTimer::singleShot(delayMs, &app, [&engine, &app, grabPath]() {
            auto *window = engine.rootObjects().isEmpty() ? nullptr : qobject_cast<QQuickWindow *>(engine.rootObjects().first());
            const bool saved = window && window->grabWindow().save(grabPath);
            app.exit(saved ? 0 : 1);
        });
    }

    auto *watcher = new FileWatcher([&engine]()
    {
        auto roots = engine.rootObjects();
        if (roots.isEmpty())
            return;
        QObject *loader = roots.first()->findChild<QObject *>("mainLoader");
        if (!loader)
            return;
        const QUrl source = loader->property("source").toUrl();
        engine.clearComponentCache();
        loader->setProperty("source", QUrl());
        loader->setProperty("source", source);
    }, &app);
    watcher->setDirectory(qmlDir);
    qInfo() << "QML live reload enabled, watching:" << qmlDir;
#else
    using namespace Qt::StringLiterals;
    engine.load(QUrl(u"qrc:/App/qml/main.qml"_s));
#endif

    int result = app.exec();

    qInfo() << "Application exiting";

    return result;
}

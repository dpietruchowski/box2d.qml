#include "gamemusic.h"

#include <QDebug>
#include <QGuiApplication>

#if defined(Q_OS_ANDROID)
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJniObject>
#include <QStandardPaths>
#elif defined(HAVE_QT_MULTIMEDIA)
#include <QAudioBuffer>
#include <QAudioDecoder>
#include <QAudioSink>
#include <QFile>
#include <QIODevice>
#include <QMediaDevices>
#endif

namespace
{

QString resourcePath(const QString &name)
{
    return QStringLiteral(":/music/%1.ogg").arg(name);
}

#if defined(Q_OS_ANDROID)

constexpr int UsageGame = 14;
constexpr int ContentTypeMusic = 2;

QString cachedFile(const QString &resource)
{
    const QString directory = QDir(QStandardPaths::writableLocation(QStandardPaths::CacheLocation))
                                  .filePath(QStringLiteral("music"));
    if (!QDir().mkpath(directory))
        return {};
    const QString target = QDir(directory).filePath(resource.section(QLatin1Char('/'), -1));
    if (QFileInfo(target).size() == QFileInfo(resource).size())
        return target;
    QFile::remove(target);
    if (!QFile::copy(resource, target))
        return {};
    return target;
}

#elif defined(HAVE_QT_MULTIMEDIA)

class LoopDevice : public QIODevice
{
public:
    QByteArray pcm;
    qint64 offset = 0;

    bool isSequential() const override { return true; }
    qint64 bytesAvailable() const override { return pcm.isEmpty() ? 0 : pcm.size() + QIODevice::bytesAvailable(); }

protected:
    qint64 readData(char *data, qint64 maxSize) override
    {
        if (pcm.isEmpty())
            return 0;
        qint64 done = 0;
        while (done < maxSize)
        {
            const qint64 chunk = qMin(maxSize - done, pcm.size() - offset);
            memcpy(data + done, pcm.constData() + offset, size_t(chunk));
            done += chunk;
            offset = (offset + chunk) % pcm.size();
        }
        return done;
    }

    qint64 writeData(const char *, qint64) override { return -1; }
};

#endif

}

#if defined(Q_OS_ANDROID)

struct GameMusic::Backend
{
    QJniObject player;

    ~Backend() { stop(); }

    void start(const QString &resource, qreal volume)
    {
        stop();
        const QString file = cachedFile(resource);
        if (file.isEmpty())
        {
            qWarning() << "music: cannot copy" << resource;
            return;
        }

        QJniObject attributesBuilder("android/media/AudioAttributes$Builder");
        attributesBuilder.callObjectMethod("setUsage", "(I)Landroid/media/AudioAttributes$Builder;",
                                           static_cast<jint>(UsageGame));
        attributesBuilder.callObjectMethod("setContentType", "(I)Landroid/media/AudioAttributes$Builder;",
                                           static_cast<jint>(ContentTypeMusic));
        const QJniObject attributes = attributesBuilder.callObjectMethod("build", "()Landroid/media/AudioAttributes;");

        player = QJniObject("android/media/MediaPlayer");
        if (!player.isValid())
            return;
        player.callMethod<void>("setAudioAttributes", "(Landroid/media/AudioAttributes;)V", attributes.object());
        player.callMethod<void>("setDataSource", "(Ljava/lang/String;)V",
                                QJniObject::fromString(file).object<jstring>());
        player.callMethod<void>("setLooping", "(Z)V", static_cast<jboolean>(true));
        player.callMethod<void>("prepare", "()V");
        setVolume(volume);
        player.callMethod<void>("start", "()V");
    }

    void stop()
    {
        if (!player.isValid())
            return;
        player.callMethod<void>("release", "()V");
        player = QJniObject();
    }

    void pause()
    {
        if (player.isValid())
            player.callMethod<void>("pause", "()V");
    }

    void resume()
    {
        if (player.isValid())
            player.callMethod<void>("start", "()V");
    }

    void setVolume(qreal volume)
    {
        if (player.isValid())
            player.callMethod<void>("setVolume", "(FF)V", static_cast<jfloat>(volume), static_cast<jfloat>(volume));
    }
};

#elif defined(HAVE_QT_MULTIMEDIA)

struct GameMusic::Backend
{
    QFile file;
    QAudioDecoder decoder;
    LoopDevice loop;
    QAudioFormat format;
    std::unique_ptr<QAudioSink> sink;
    qreal volume = 1.0;
    bool paused = false;

    Backend()
    {
        QAudioFormat wanted;
        wanted.setSampleRate(44100);
        wanted.setChannelCount(2);
        wanted.setSampleFormat(QAudioFormat::Int16);
        decoder.setAudioFormat(wanted);
        QObject::connect(&decoder, &QAudioDecoder::bufferReady, &decoder, [this]() {
            const QAudioBuffer buffer = decoder.read();
            format = buffer.format();
            loop.pcm.append(buffer.constData<char>(), buffer.byteCount());
        });
        QObject::connect(&decoder, &QAudioDecoder::finished, &decoder, [this]() { begin(); });
        QObject::connect(&decoder, qOverload<QAudioDecoder::Error>(&QAudioDecoder::error), &decoder,
                         [this](QAudioDecoder::Error) { qWarning() << "music decode error" << decoder.errorString(); });
    }

    void start(const QString &resource, qreal startVolume)
    {
        stop();
        volume = startVolume;
        file.setFileName(resource);
        if (!file.open(QIODevice::ReadOnly))
        {
            qWarning() << "music: cannot open" << resource;
            return;
        }
        decoder.setSourceDevice(&file);
        decoder.start();
    }

    void begin()
    {
        file.close();
        if (loop.pcm.isEmpty() || !format.isValid())
            return;
        qInfo() << "music decoded" << loop.pcm.size() / format.bytesPerFrame() << "frames at" << format.sampleRate();
        loop.offset = 0;
        loop.open(QIODevice::ReadOnly);
        sink = std::make_unique<QAudioSink>(QMediaDevices::defaultAudioOutput(), format);
        sink->setVolume(volume);
        sink->start(&loop);
        if (paused)
            sink->suspend();
    }

    void stop()
    {
        decoder.stop();
        if (sink)
            sink->stop();
        sink.reset();
        loop.close();
        loop.pcm.clear();
        file.close();
    }

    void pause()
    {
        paused = true;
        if (sink)
            sink->suspend();
    }

    void resume()
    {
        paused = false;
        if (sink)
            sink->resume();
    }

    void setVolume(qreal value)
    {
        volume = value;
        if (sink)
            sink->setVolume(value);
    }
};

#else

struct GameMusic::Backend
{
    void start(const QString &, qreal) {}
    void stop() {}
    void pause() {}
    void resume() {}
    void setVolume(qreal) {}
};

#endif

GameMusic::GameMusic(QObject *parent)
    : QObject(parent)
    , m_backend(std::make_unique<Backend>())
{
    connect(qGuiApp, &QGuiApplication::applicationStateChanged, this, [this](Qt::ApplicationState state) {
        if (state == Qt::ApplicationActive)
            suspend(false);
        else if (state == Qt::ApplicationSuspended || state == Qt::ApplicationHidden)
            suspend(true);
    });
}

GameMusic::~GameMusic() = default;

void GameMusic::play(const QString &name)
{
    static const bool silent = qEnvironmentVariable("QT_QPA_PLATFORM") == QLatin1String("offscreen");
    if (silent || name == m_current)
        return;
    m_current = name;
    m_backend->start(resourcePath(name), m_volume);
    if (m_suspended)
        m_backend->pause();
    emit currentChanged();
}

void GameMusic::stop()
{
    if (m_current.isEmpty())
        return;
    m_backend->stop();
    m_current.clear();
    emit currentChanged();
}

qreal GameMusic::volume() const
{
    return m_volume;
}

void GameMusic::setVolume(qreal volume)
{
    volume = qBound<qreal>(0.0, volume, 1.0);
    if (qFuzzyCompare(volume, m_volume))
        return;
    m_volume = volume;
    m_backend->setVolume(volume);
    emit volumeChanged();
}

QString GameMusic::current() const
{
    return m_current;
}

void GameMusic::suspend(bool suspended)
{
    if (suspended == m_suspended)
        return;
    m_suspended = suspended;
    if (m_current.isEmpty())
        return;
    if (suspended)
        m_backend->pause();
    else
        m_backend->resume();
}

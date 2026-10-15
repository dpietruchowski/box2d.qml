#include "tapsensor.h"

#include <QDateTime>
#include <QDir>
#include <QStandardPaths>

#include <algorithm>
#include <optional>

#ifdef Q_OS_ANDROID
#include <QGuiApplication>
#include <QJniObject>
#include <QtCore/qnativeinterface.h>
#include <atomic>
#include <jni.h>
#endif

namespace {

constexpr std::int64_t NsPerMs = 1000000;
constexpr std::int64_t RateWindowNs = 2000000000;

constexpr bool platformHasAccelerometer()
{
#ifdef Q_OS_ANDROID
    return true;
#else
    return false;
#endif
}

#ifdef Q_OS_ANDROID

constexpr char TapBridgeClass[] = "org/latarnik/tap/TapBridge";

std::atomic<TapSensor *> g_listener{nullptr};

#endif

}

TapSensor::TapSensor(QObject *parent)
    : QObject(parent)
{
    resetFilter();
    resetShake();
#ifdef Q_OS_ANDROID
    g_listener.store(this);
    connect(qGuiApp, &QGuiApplication::applicationStateChanged, this, &TapSensor::updateListening);
#endif
    updateListening();
}

TapSensor::~TapSensor()
{
#ifdef Q_OS_ANDROID
    TapSensor *self = this;
    g_listener.compare_exchange_strong(self, nullptr);
#endif
    stopListening();
    closeRecording();
}

bool TapSensor::available() const
{
    return m_available;
}

bool TapSensor::enabled() const
{
    return m_enabled;
}

void TapSensor::setEnabled(bool enabled)
{
    if (enabled == m_enabled)
        return;
    m_enabled = enabled;
    emit enabledChanged();
    updateListening();
}

int TapSensor::sampleRate() const
{
    return m_sampleRate;
}

double TapSensor::sensitivity() const
{
    return m_sensitivity;
}

void TapSensor::setSensitivity(double sensitivity)
{
    const double clamped = std::clamp(sensitivity, MinSensitivity, MaxSensitivity);
    if (clamped == m_sensitivity)
        return;
    m_sensitivity = clamped;
    resetFilter();
    emit sensitivityChanged();
}

double TapSensor::shakeThreshold() const
{
    return m_shakeThreshold;
}

void TapSensor::setShakeThreshold(double threshold)
{
    const double clamped = std::clamp(threshold, MinShakeThreshold, MaxShakeThreshold);
    if (clamped == m_shakeThreshold)
        return;
    m_shakeThreshold = clamped;
    resetShake();
    emit shakeThresholdChanged();
}

bool TapSensor::recording() const
{
    return m_recording;
}

void TapSensor::setRecording(bool recording)
{
    if (recording == m_recording)
        return;
    m_recording = recording;
    if (recording)
        openRecording();
    else
        closeRecording();
    emit recordingChanged();
}

void TapSensor::pushSample(std::int64_t timestampNs, double ax, double ay, double az)
{
    if (m_recording)
        writeRecord(timestampNs, ax, ay, az);
    if (!m_rateDone)
        measureRate(timestampNs);
    m_lastTimestampNs = timestampNs;

    const TapFilter::Event event = m_filter->feed(timestampNs, ax, ay, az);
    const std::optional<ShakeEvent> shake = m_shake->feed(timestampNs, ax, ay, az);
    if (shake) {
        m_filter->suppress(timestampNs + std::int64_t(m_shake->config().refractoryMs) * NsPerMs);
        emit shaken(shake->dx, shake->dy);
        return;
    }
    if (event == TapFilter::Event::Left)
        emit tapped(0);
    else if (event == TapFilter::Event::Right)
        emit tapped(1);
}

void TapSensor::suppress(int ms)
{
    if (ms <= 0)
        return;
    m_filter->suppress(m_lastTimestampNs + std::int64_t(ms) * NsPerMs);
}

void TapSensor::resetFilter()
{
    TapFilterConfig config;
    config.threshold = m_sensitivity;
    m_filter = std::make_unique<TapFilter>(config);
}

void TapSensor::resetShake()
{
    ShakeDetectorConfig config;
    config.threshold = m_shakeThreshold;
    m_shake = std::make_unique<ShakeDetector>(config);
}

void TapSensor::updateListening()
{
#ifdef Q_OS_ANDROID
    const bool wanted = m_enabled && QGuiApplication::applicationState() == Qt::ApplicationActive;
    if (wanted == m_listening)
        return;
    if (wanted)
        startListening();
    else
        stopListening();
#endif
}

void TapSensor::startListening()
{
#ifdef Q_OS_ANDROID
    QJniObject context = QNativeInterface::QAndroidApplication::context();
    m_listening = QJniObject::callStaticMethod<jboolean>(
        TapBridgeClass, "start", "(Landroid/content/Context;)Z", context.object<jobject>());
    if (m_listening) {
        resetMeasurement();
        return;
    }
    if (m_available) {
        m_available = false;
        emit availableChanged();
    }
#endif
}

void TapSensor::stopListening()
{
#ifdef Q_OS_ANDROID
    if (m_listening)
        QJniObject::callStaticMethod<void>(TapBridgeClass, "stop", "()V");
#endif
    m_listening = false;
}

void TapSensor::resetMeasurement()
{
    m_rateDone = false;
    m_rateCount = 0;
}

void TapSensor::measureRate(std::int64_t timestampNs)
{
    if (m_rateCount == 0)
        m_rateStartNs = timestampNs;
    ++m_rateCount;

    const std::int64_t elapsedNs = timestampNs - m_rateStartNs;
    if (elapsedNs < RateWindowNs)
        return;

    m_rateDone = true;
    const int rate = int(double(m_rateCount - 1) * 1e9 / double(elapsedNs));
    if (rate != m_sampleRate) {
        m_sampleRate = rate;
        emit sampleRateChanged();
    }

    const bool available = platformHasAccelerometer() && rate >= MinSampleRate;
    if (available != m_available) {
        m_available = available;
        emit availableChanged();
    }
    if (!m_available)
        stopListening();
}

void TapSensor::writeRecord(std::int64_t timestampNs, double ax, double ay, double az)
{
    if (!m_record.isOpen())
        return;
    const QString line = QStringLiteral("%1,%2,%3,%4\n")
                             .arg(qint64(timestampNs))
                             .arg(ax, 0, 'f', 4)
                             .arg(ay, 0, 'f', 4)
                             .arg(az, 0, 'f', 4);
    m_record.write(line.toUtf8());
}

void TapSensor::openRecording()
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dir);
    const QString name = QStringLiteral("tap-%1.csv")
                             .arg(QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd-HHmmss")));
    m_record.setFileName(QDir(dir).filePath(name));
    if (m_record.open(QIODevice::WriteOnly | QIODevice::Text))
        m_record.write("t,ax,ay,az\n");
}

void TapSensor::closeRecording()
{
    if (m_record.isOpen())
        m_record.close();
}

#ifdef Q_OS_ANDROID

extern "C" JNIEXPORT void JNICALL Java_org_latarnik_tap_TapBridge_onSample(
    JNIEnv *, jclass, jlong timestampNs, jfloat x, jfloat y, jfloat z)
{
    TapSensor *sensor = g_listener.load();
    if (sensor == nullptr)
        return;
    QMetaObject::invokeMethod(
        sensor,
        [sensor, timestampNs, x, y, z] { sensor->pushSample(timestampNs, x, y, z); },
        Qt::QueuedConnection);
}

#endif

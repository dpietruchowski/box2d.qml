#pragma once

#include <QFile>
#include <QObject>

#include <cstdint>
#include <memory>

#include "shakedetector.h"
#include "tapfilter.h"

class TapSensor : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)
    Q_PROPERTY(int sampleRate READ sampleRate NOTIFY sampleRateChanged)
    Q_PROPERTY(double sensitivity READ sensitivity WRITE setSensitivity NOTIFY sensitivityChanged)
    Q_PROPERTY(double shakeThreshold READ shakeThreshold WRITE setShakeThreshold NOTIFY shakeThresholdChanged)
    Q_PROPERTY(bool recording READ recording WRITE setRecording NOTIFY recordingChanged)

public:
    static constexpr double MinSensitivity = 1.5;
    static constexpr double MaxSensitivity = 6.0;
    static constexpr double MinShakeThreshold = 6.0;
    static constexpr double MaxShakeThreshold = 30.0;
    static constexpr int MinSampleRate = 100;

    explicit TapSensor(QObject *parent = nullptr);
    ~TapSensor() override;

    bool available() const;
    bool enabled() const;
    void setEnabled(bool enabled);
    int sampleRate() const;
    double sensitivity() const;
    void setSensitivity(double sensitivity);
    double shakeThreshold() const;
    void setShakeThreshold(double threshold);
    bool recording() const;
    void setRecording(bool recording);

    void pushSample(std::int64_t timestampNs, double ax, double ay, double az);

    Q_INVOKABLE void suppress(int ms);

signals:
    void availableChanged();
    void enabledChanged();
    void sampleRateChanged();
    void sensitivityChanged();
    void shakeThresholdChanged();
    void recordingChanged();
    void tapped(int side);
    void shaken(double dx, double dy);

private:
    void resetFilter();
    void resetShake();
    void updateListening();
    void startListening();
    void stopListening();
    void resetMeasurement();
    void measureRate(std::int64_t timestampNs);
    void writeRecord(std::int64_t timestampNs, double ax, double ay, double az);
    void openRecording();
    void closeRecording();

    bool m_available = false;
    bool m_enabled = true;
    bool m_listening = false;
    int m_sampleRate = 0;
    double m_sensitivity = 3.0;
    double m_shakeThreshold = 12.0;
    bool m_recording = false;
    bool m_rateDone = false;
    int m_rateCount = 0;
    std::int64_t m_rateStartNs = 0;
    std::int64_t m_lastTimestampNs = 0;
    std::unique_ptr<TapFilter> m_filter;
    std::unique_ptr<ShakeDetector> m_shake;
    QFile m_record;
};

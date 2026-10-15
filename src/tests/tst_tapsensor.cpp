#include <QtTest>

#include <cmath>

#include "tapsensor.h"

namespace {

constexpr std::int64_t MsNs = 1000000;
constexpr std::int64_t StepNs = 5 * MsNs;
constexpr double GravityMs2 = 9.81;

}

class TstTapSensor : public QObject
{
    Q_OBJECT

private slots:
    void tapEmitsSide();
    void suppressSilences();
    void sensitivityChangesThreshold();
    void unavailableOnDesktop();

private:
    void feed(TapSensor &sensor, std::int64_t fromNs, std::int64_t toNs, std::int64_t pulseNs = -1,
              double amplitude = 0.0) const;
};

void TstTapSensor::feed(TapSensor &sensor, std::int64_t fromNs, std::int64_t toNs, std::int64_t pulseNs,
                        double amplitude) const
{
    for (std::int64_t t = fromNs; t < toNs; t += StepNs) {
        double ax = 0.0;
        if (pulseNs >= 0) {
            const double dt = double(t - pulseNs) / MsNs;
            ax = amplitude * std::exp(-0.5 * dt * dt / 25.0);
        }
        sensor.pushSample(t, ax, 0.0, GravityMs2);
    }
}

void TstTapSensor::tapEmitsSide()
{
    TapSensor sensor;
    QSignalSpy spy(&sensor, &TapSensor::tapped);
    feed(sensor, 0, 1000 * MsNs, 500 * MsNs, 10.0);
    QCOMPARE(spy.count(), 1);
    QCOMPARE(spy.first().first().toInt(), 0);
}

void TstTapSensor::suppressSilences()
{
    TapSensor sensor;
    QSignalSpy spy(&sensor, &TapSensor::tapped);
    feed(sensor, 0, 1000 * MsNs);
    sensor.suppress(200);
    feed(sensor, 1000 * MsNs, 1300 * MsNs, 1100 * MsNs, 10.0);
    QCOMPARE(spy.count(), 0);
    feed(sensor, 1300 * MsNs, 2000 * MsNs, 1600 * MsNs, 10.0);
    QCOMPARE(spy.count(), 1);
}

void TstTapSensor::sensitivityChangesThreshold()
{
    TapSensor sensor;
    QSignalSpy spy(&sensor, &TapSensor::tapped);
    sensor.setSensitivity(6.0);
    QCOMPARE(sensor.sensitivity(), 6.0);
    feed(sensor, 0, 1000 * MsNs, 500 * MsNs, 5.0);
    QCOMPARE(spy.count(), 0);

    sensor.setSensitivity(3.0);
    feed(sensor, 1000 * MsNs, 2000 * MsNs, 1500 * MsNs, 5.0);
    QCOMPARE(spy.count(), 1);

    sensor.setSensitivity(0.5);
    QCOMPARE(sensor.sensitivity(), TapSensor::MinSensitivity);
}

void TstTapSensor::unavailableOnDesktop()
{
    TapSensor sensor;
    feed(sensor, 0, 3000 * MsNs);
    QVERIFY(!sensor.available());
}

QTEST_GUILESS_MAIN(TstTapSensor)

#include "tst_tapsensor.moc"

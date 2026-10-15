#include <QtTest>

#include <cmath>
#include <vector>

#include "shakedetector.h"

namespace {

constexpr std::int64_t MsNs = 1000000;
constexpr std::int64_t StepNs = 5 * MsNs;
constexpr double GravityMs2 = 9.81;
constexpr double Pi = 3.14159265358979323846;

}

class TstShakeDetector : public QObject
{
    Q_OBJECT

private slots:
    void shakesGiveDirection();
    void singleTapIgnored();
    void walkingIgnored();
    void refractoryDropsSecondShake();
    void shortPulseIgnored();

private:
    void feedShake(ShakeDetector &detector, std::vector<ShakeEvent> &events, std::int64_t startNs,
                   std::int64_t durationNs, double amplitudeX, double amplitudeY) const;
    void feedIdle(ShakeDetector &detector, std::vector<ShakeEvent> &events, std::int64_t fromNs,
                  std::int64_t toNs, double amplitude, double frequencyHz) const;
};

void TstShakeDetector::feedShake(ShakeDetector &detector, std::vector<ShakeEvent> &events, std::int64_t startNs,
                                 std::int64_t durationNs, double amplitudeX, double amplitudeY) const
{
    for (std::int64_t t = startNs; t < startNs + durationNs; t += StepNs) {
        const double phase = Pi * double(t - startNs) / double(durationNs);
        const double s = std::sin(phase);
        if (const auto event = detector.feed(t, amplitudeX * s, amplitudeY * s, GravityMs2))
            events.push_back(*event);
    }
}

void TstShakeDetector::feedIdle(ShakeDetector &detector, std::vector<ShakeEvent> &events, std::int64_t fromNs,
                                std::int64_t toNs, double amplitude, double frequencyHz) const
{
    for (std::int64_t t = fromNs; t < toNs; t += StepNs) {
        const double phase = 2.0 * Pi * frequencyHz * double(t) / 1e9;
        const double ax = amplitude * std::sin(phase);
        const double ay = amplitude * std::cos(phase);
        if (const auto event = detector.feed(t, ax, ay, GravityMs2))
            events.push_back(*event);
    }
}

void TstShakeDetector::shakesGiveDirection()
{
    ShakeDetector detector;
    std::vector<ShakeEvent> events;
    feedIdle(detector, events, 0, 1000 * MsNs, 0.0, 0.0);
    feedShake(detector, events, 1000 * MsNs, 200 * MsNs, -30.0, 0.0);
    feedIdle(detector, events, 1200 * MsNs, 3000 * MsNs, 0.0, 0.0);
    feedShake(detector, events, 3000 * MsNs, 200 * MsNs, 30.0, 0.0);
    feedIdle(detector, events, 3200 * MsNs, 5000 * MsNs, 0.0, 0.0);
    feedShake(detector, events, 5000 * MsNs, 200 * MsNs, 0.0, 30.0);
    feedIdle(detector, events, 5200 * MsNs, 7000 * MsNs, 0.0, 0.0);

    QCOMPARE(events.size(), std::size_t(3));
    QVERIFY(events[0].dx < -0.9);
    QVERIFY(std::abs(events[0].dy) < 0.1);
    QVERIFY(events[1].dx > 0.9);
    QVERIFY(std::abs(events[1].dy) < 0.1);
    QVERIFY(events[2].dy > 0.9);
    QVERIFY(std::abs(events[2].dx) < 0.1);
}

void TstShakeDetector::singleTapIgnored()
{
    ShakeDetector detector;
    std::vector<ShakeEvent> events;
    feedIdle(detector, events, 0, 1000 * MsNs, 0.0, 0.0);
    feedShake(detector, events, 1000 * MsNs, 40 * MsNs, 5.0, 0.0);
    feedIdle(detector, events, 1040 * MsNs, 3000 * MsNs, 0.0, 0.0);
    QCOMPARE(events.size(), std::size_t(0));
}

void TstShakeDetector::walkingIgnored()
{
    ShakeDetector detector;
    std::vector<ShakeEvent> events;
    feedIdle(detector, events, 0, 10000 * MsNs, 3.0, 2.0);
    feedIdle(detector, events, 10000 * MsNs, 15000 * MsNs, 3.0, 1.0);
    QCOMPARE(events.size(), std::size_t(0));
}

void TstShakeDetector::refractoryDropsSecondShake()
{
    ShakeDetector detector;
    std::vector<ShakeEvent> events;
    feedIdle(detector, events, 0, 1000 * MsNs, 0.0, 0.0);
    feedShake(detector, events, 1000 * MsNs, 200 * MsNs, 30.0, 0.0);
    feedShake(detector, events, 1300 * MsNs, 200 * MsNs, 30.0, 0.0);
    feedIdle(detector, events, 1500 * MsNs, 2500 * MsNs, 0.0, 0.0);
    feedShake(detector, events, 2500 * MsNs, 200 * MsNs, 30.0, 0.0);
    feedIdle(detector, events, 2700 * MsNs, 3500 * MsNs, 0.0, 0.0);
    QCOMPARE(events.size(), std::size_t(2));
}

void TstShakeDetector::shortPulseIgnored()
{
    ShakeDetector detector;
    std::vector<ShakeEvent> events;
    feedIdle(detector, events, 0, 1000 * MsNs, 0.0, 0.0);
    feedShake(detector, events, 1000 * MsNs, 20 * MsNs, 40.0, 0.0);
    feedIdle(detector, events, 1020 * MsNs, 2000 * MsNs, 0.0, 0.0);
    QCOMPARE(events.size(), std::size_t(0));
}

QTEST_GUILESS_MAIN(TstShakeDetector)

#include "tst_shakedetector.moc"

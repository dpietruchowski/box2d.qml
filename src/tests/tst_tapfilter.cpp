#include <QtTest>

#include <cmath>
#include <vector>

#include "tapfilter.h"

namespace {

constexpr std::int64_t StepNs = 5000000;
constexpr std::int64_t MsNs = 1000000;
constexpr double GravityMs2 = 9.81;
constexpr double TwoPi = 6.283185307179586;

struct Sample
{
    std::int64_t t;
    double ax;
    double ay;
    double az;
};

using Trace = std::vector<Sample>;

Trace gravity(std::int64_t fromNs, std::int64_t toNs)
{
    Trace trace;
    for (std::int64_t t = fromNs; t < toNs; t += StepNs)
        trace.push_back({t, 0.0, 0.0, GravityMs2});
    return trace;
}

double shape(std::int64_t offsetNs)
{
    const std::int64_t distance = offsetNs < 0 ? -offsetNs : offsetNs;
    if (distance == 0)
        return 1.0;
    if (distance <= 5 * MsNs)
        return 0.6;
    if (distance <= 10 * MsNs)
        return 0.2;
    return 0.0;
}

void addPulse(Trace &trace, std::int64_t centerNs, double ax, double ay, double az)
{
    for (auto &sample : trace) {
        const double weight = shape(sample.t - centerNs);
        sample.ax += weight * ax;
        sample.ay += weight * ay;
        sample.az += weight * az;
    }
}

void addWalk(Trace &trace)
{
    for (auto &sample : trace) {
        const double phase = TwoPi * 2.0 * double(sample.t) / 1e9;
        sample.ax += 4.0 * std::sin(phase);
        sample.ay += 6.0 * std::sin(phase);
        sample.az += 5.0 * std::cos(phase);
    }
}

std::vector<TapFilter::Event> run(TapFilter &filter, const Trace &trace)
{
    std::vector<TapFilter::Event> events;
    for (const auto &sample : trace) {
        const TapFilter::Event event = filter.feed(sample.t, sample.ax, sample.ay, sample.az);
        if (event != TapFilter::Event::None)
            events.push_back(event);
    }
    return events;
}

}

class TstTapFilter : public QObject
{
    Q_OBJECT

private slots:
    void leftTap();
    void rightTap();
    void screenTouch();
    void walking();
    void quickTaps();
    void suppressed();
    void flatIsSilent();
};

void TstTapFilter::leftTap()
{
    TapFilter filter;
    Trace trace = gravity(0, 1000 * MsNs);
    addPulse(trace, 500 * MsNs, 10.0, 0.0, 0.0);
    const auto events = run(filter, trace);
    QCOMPARE(int(events.size()), 1);
    QVERIFY(events.front() == TapFilter::Event::Left);
}

void TstTapFilter::rightTap()
{
    TapFilter filter;
    Trace trace = gravity(0, 1000 * MsNs);
    addPulse(trace, 500 * MsNs, -10.0, 0.0, 0.0);
    const auto events = run(filter, trace);
    QCOMPARE(int(events.size()), 1);
    QVERIFY(events.front() == TapFilter::Event::Right);
}

void TstTapFilter::screenTouch()
{
    TapFilter filter;
    Trace trace = gravity(0, 1000 * MsNs);
    addPulse(trace, 500 * MsNs, 6.0, 0.0, 12.0);
    QVERIFY(run(filter, trace).empty());
}

void TstTapFilter::walking()
{
    TapFilter filter;
    Trace trace = gravity(0, 3000 * MsNs);
    addWalk(trace);
    QVERIFY(run(filter, trace).empty());
}

void TstTapFilter::quickTaps()
{
    TapFilter filter;
    Trace trace = gravity(0, 1500 * MsNs);
    addPulse(trace, 500 * MsNs, 10.0, 0.0, 0.0);
    addPulse(trace, 600 * MsNs, 10.0, 0.0, 0.0);
    addPulse(trace, 1000 * MsNs, 10.0, 0.0, 0.0);
    const auto events = run(filter, trace);
    QCOMPARE(int(events.size()), 2);
    QVERIFY(events[0] == TapFilter::Event::Left);
    QVERIFY(events[1] == TapFilter::Event::Left);
}

void TstTapFilter::suppressed()
{
    TapFilter filter;
    filter.suppress(1000 * MsNs);

    Trace early = gravity(0, 800 * MsNs);
    addPulse(early, 500 * MsNs, 10.0, 0.0, 0.0);
    QVERIFY(run(filter, early).empty());

    Trace late = gravity(800 * MsNs, 1500 * MsNs);
    addPulse(late, 1200 * MsNs, 10.0, 0.0, 0.0);
    const auto events = run(filter, late);
    QCOMPARE(int(events.size()), 1);
    QVERIFY(events.front() == TapFilter::Event::Left);
}

void TstTapFilter::flatIsSilent()
{
    TapFilter filter;
    QVERIFY(run(filter, gravity(0, 2000 * MsNs)).empty());
}

QTEST_GUILESS_MAIN(TstTapFilter)

#include "tst_tapfilter.moc"

#include <QtTest>

#include <cmath>
#include <random>
#include <vector>

#include "tapfilter.h"

namespace {

constexpr std::int64_t MsNs = 1000000;
constexpr std::int64_t Step200Hz = 5 * MsNs;
constexpr std::int64_t Step100Hz = 10 * MsNs;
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
using Event = TapFilter::Event;

}

class TstTapFilter : public QObject
{
    Q_OBJECT

private slots:
    void leftTap();
    void rightTap();
    void biphasicLeft();
    void biphasicRight();
    void screenTouch();
    void walking();
    void heelStrikes();
    void tapDuringWalking();
    void quickTaps();
    void suppressed();
    void longPushRejected();
    void nearThreshold();
    void hundredHertz();
    void jitteredNoisyTap();
    void flatIsSilent();

private:
    Trace quiet(std::int64_t fromNs, std::int64_t toNs, std::int64_t stepNs = Step200Hz, std::int64_t jitterNs = 0);
    void addPulse(Trace &trace, std::int64_t centerNs, double ax, double ay, double az, double sigmaMs = 5.0);
    void addBiphasic(Trace &trace, std::int64_t centerNs, double sign, double amplitude = 10.0);
    void addPush(Trace &trace, std::int64_t fromNs, std::int64_t toNs, double ax);
    void addWalk(Trace &trace);
    void addHeelStrikes(Trace &trace, std::int64_t fromNs, std::int64_t toNs, std::int64_t periodNs);
    void addNoise(Trace &trace, double sigma);
    std::vector<Event> run(TapFilter &filter, const Trace &trace) const;
    void expectSingle(const std::vector<Event> &events, Event side) const;

    std::mt19937 m_rng{1234};
};

Trace TstTapFilter::quiet(std::int64_t fromNs, std::int64_t toNs, std::int64_t stepNs, std::int64_t jitterNs)
{
    std::uniform_int_distribution<std::int64_t> jitter(-jitterNs, jitterNs);
    Trace trace;
    std::int64_t t = fromNs;
    while (t < toNs) {
        trace.push_back({t, 0.0, 0.0, GravityMs2});
        t += stepNs + (jitterNs > 0 ? jitter(m_rng) : 0);
    }
    return trace;
}

void TstTapFilter::addPulse(Trace &trace, std::int64_t centerNs, double ax, double ay, double az, double sigmaMs)
{
    for (auto &sample : trace) {
        const double dt = double(sample.t - centerNs) / MsNs;
        const double weight = std::exp(-0.5 * dt * dt / (sigmaMs * sigmaMs));
        sample.ax += weight * ax;
        sample.ay += weight * ay;
        sample.az += weight * az;
    }
}

void TstTapFilter::addBiphasic(Trace &trace, std::int64_t centerNs, double sign, double amplitude)
{
    addPulse(trace, centerNs, sign * amplitude, 0.0, 0.0);
    addPulse(trace, centerNs + 30 * MsNs, -sign * amplitude * 0.5, 0.0, 0.0);
}

void TstTapFilter::addPush(Trace &trace, std::int64_t fromNs, std::int64_t toNs, double ax)
{
    for (auto &sample : trace) {
        if (sample.t >= fromNs && sample.t < toNs)
            sample.ax += ax;
    }
}

void TstTapFilter::addWalk(Trace &trace)
{
    for (auto &sample : trace) {
        const double phase = TwoPi * 2.0 * double(sample.t) / 1e9;
        sample.ax += 4.0 * std::sin(phase);
        sample.ay += 6.0 * std::sin(phase);
        sample.az += 5.0 * std::cos(phase);
    }
}

void TstTapFilter::addHeelStrikes(Trace &trace, std::int64_t fromNs, std::int64_t toNs, std::int64_t periodNs)
{
    std::uniform_real_distribution<double> strength(8.0, 15.0);
    std::uniform_real_distribution<double> side(-2.5, 2.5);
    for (std::int64_t center = fromNs; center < toNs; center += periodNs) {
        const double amplitude = strength(m_rng);
        addPulse(trace, center, side(m_rng), 0.8 * amplitude, -0.6 * amplitude, 8.0);
    }
}

void TstTapFilter::addNoise(Trace &trace, double sigma)
{
    std::normal_distribution<double> noise(0.0, sigma);
    for (auto &sample : trace) {
        sample.ax += noise(m_rng);
        sample.ay += noise(m_rng);
        sample.az += noise(m_rng);
    }
}

std::vector<Event> TstTapFilter::run(TapFilter &filter, const Trace &trace) const
{
    std::vector<Event> events;
    for (const auto &sample : trace) {
        const Event event = filter.feed(sample.t, sample.ax, sample.ay, sample.az);
        if (event != Event::None)
            events.push_back(event);
    }
    return events;
}

void TstTapFilter::expectSingle(const std::vector<Event> &events, Event side) const
{
    QCOMPARE(int(events.size()), 1);
    QVERIFY(events.front() == side);
}

void TstTapFilter::leftTap()
{
    TapFilter filter;
    Trace trace = quiet(0, 1000 * MsNs);
    addPulse(trace, 500 * MsNs, 10.0, 0.0, 0.0);
    expectSingle(run(filter, trace), Event::Left);
}

void TstTapFilter::rightTap()
{
    TapFilter filter;
    Trace trace = quiet(0, 1000 * MsNs);
    addPulse(trace, 500 * MsNs, -10.0, 0.0, 0.0);
    expectSingle(run(filter, trace), Event::Right);
}

void TstTapFilter::biphasicLeft()
{
    TapFilter filter;
    Trace trace = quiet(0, 1000 * MsNs);
    addBiphasic(trace, 500 * MsNs, 1.0);
    expectSingle(run(filter, trace), Event::Left);
}

void TstTapFilter::biphasicRight()
{
    TapFilter filter;
    Trace trace = quiet(0, 1000 * MsNs);
    addBiphasic(trace, 500 * MsNs, -1.0);
    expectSingle(run(filter, trace), Event::Right);
}

void TstTapFilter::screenTouch()
{
    TapFilter filter;
    Trace trace = quiet(0, 1000 * MsNs);
    addPulse(trace, 500 * MsNs, 6.0, 0.0, 12.0);
    QVERIFY(run(filter, trace).empty());
}

void TstTapFilter::walking()
{
    TapFilter filter;
    Trace trace = quiet(0, 3000 * MsNs);
    addWalk(trace);
    QVERIFY(run(filter, trace).empty());
}

void TstTapFilter::heelStrikes()
{
    TapFilter filter;
    Trace trace = quiet(0, 5000 * MsNs);
    addHeelStrikes(trace, 250 * MsNs, 5000 * MsNs, 500 * MsNs);
    QVERIFY(run(filter, trace).empty());
}

void TstTapFilter::tapDuringWalking()
{
    TapFilter filter;
    Trace trace = quiet(0, 3000 * MsNs);
    addHeelStrikes(trace, 250 * MsNs, 3000 * MsNs, 500 * MsNs);
    addBiphasic(trace, 1000 * MsNs, -1.0);
    expectSingle(run(filter, trace), Event::Right);
}

void TstTapFilter::quickTaps()
{
    TapFilter filter;
    Trace trace = quiet(0, 1500 * MsNs);
    addPulse(trace, 500 * MsNs, 10.0, 0.0, 0.0);
    addPulse(trace, 600 * MsNs, 10.0, 0.0, 0.0);
    addPulse(trace, 1000 * MsNs, 10.0, 0.0, 0.0);
    const auto events = run(filter, trace);
    QCOMPARE(int(events.size()), 2);
    QVERIFY(events[0] == Event::Left);
    QVERIFY(events[1] == Event::Left);
}

void TstTapFilter::suppressed()
{
    TapFilter filter;
    filter.suppress(1000 * MsNs);

    Trace early = quiet(0, 800 * MsNs);
    addPulse(early, 500 * MsNs, 10.0, 0.0, 0.0);
    QVERIFY(run(filter, early).empty());

    Trace late = quiet(800 * MsNs, 1500 * MsNs);
    addPulse(late, 1200 * MsNs, 10.0, 0.0, 0.0);
    expectSingle(run(filter, late), Event::Left);
}

void TstTapFilter::longPushRejected()
{
    TapFilter filter;
    Trace trace = quiet(0, 1000 * MsNs);
    addPush(trace, 500 * MsNs, 580 * MsNs, 10.0);
    QVERIFY(run(filter, trace).empty());
}

void TstTapFilter::nearThreshold()
{
    TapFilter weak;
    Trace below = quiet(0, 1000 * MsNs);
    addPulse(below, 500 * MsNs, 3.0, 0.0, 0.0);
    QVERIFY(run(weak, below).empty());

    TapFilter strong;
    Trace above = quiet(0, 1000 * MsNs);
    addPulse(above, 500 * MsNs, 5.0, 0.0, 0.0);
    expectSingle(run(strong, above), Event::Left);
}

void TstTapFilter::hundredHertz()
{
    TapFilter filter;
    Trace trace = quiet(0, 1000 * MsNs, Step100Hz);
    addBiphasic(trace, 500 * MsNs, 1.0);
    expectSingle(run(filter, trace), Event::Left);
}

void TstTapFilter::jitteredNoisyTap()
{
    TapFilter filter;
    Trace trace = quiet(0, 2000 * MsNs, Step200Hz, MsNs);
    addNoise(trace, 0.3);
    addBiphasic(trace, 1000 * MsNs, 1.0);
    expectSingle(run(filter, trace), Event::Left);

    TapFilter silent;
    Trace noiseOnly = quiet(0, 2000 * MsNs, Step200Hz, MsNs);
    addNoise(noiseOnly, 0.3);
    QVERIFY(run(silent, noiseOnly).empty());
}

void TstTapFilter::flatIsSilent()
{
    TapFilter filter;
    QVERIFY(run(filter, quiet(0, 2000 * MsNs)).empty());
}

QTEST_GUILESS_MAIN(TstTapFilter)

#include "tst_tapfilter.moc"

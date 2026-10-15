#include "tapfilter.h"

#include <algorithm>
#include <cmath>
#include <cstddef>

namespace {

constexpr double TwoPi = 6.283185307179586;
constexpr double NsPerSecond = 1e9;
constexpr std::int64_t NsPerMs = 1000000;

}

TapFilter::TapFilter(const TapFilterConfig &config)
    : m_config(config)
{
}

TapFilter::Event TapFilter::feed(std::int64_t timestampNs, double ax, double ay, double az)
{
    const std::array<double, 3> raw{ax, ay, az};
    if (!m_hasPrevious) {
        m_hasPrevious = true;
        m_lastTimestampNs = timestampNs;
        m_previous = raw;
        return Event::None;
    }
    if (timestampNs <= m_lastTimestampNs)
        return Event::None;

    const double dt = double(timestampNs - m_lastTimestampNs) / NsPerSecond;
    const double rc = 1.0 / (TwoPi * m_config.cutoffHz);
    const double alpha = rc / (rc + dt);
    m_lastTimestampNs = timestampNs;

    for (std::size_t i = 0; i < raw.size(); ++i) {
        m_filtered[i] = alpha * (m_filtered[i] + raw[i] - m_previous[i]);
    }
    m_previous = raw;

    const double lateral = m_filtered[0];
    const double strength = std::abs(lateral);
    const double otherStrength = std::max(std::abs(m_filtered[1]), std::abs(m_filtered[2]));
    const std::int64_t windowNs = std::int64_t(m_config.windowMs) * NsPerMs;
    const std::int64_t holdOffNs = std::int64_t(m_config.holdOffMs) * NsPerMs;
    const double release = m_config.threshold * m_config.releaseRatio;

    if (m_inStroke) {
        if (timestampNs - m_strokeStartNs > windowNs) {
            m_inStroke = false;
            m_armed = false;
            m_holdOffUntilNs = timestampNs + holdOffNs;
            return Event::None;
        }
        if (strength < release) {
            m_inStroke = false;
            m_holdOffUntilNs = timestampNs + holdOffNs;
            return classify();
        }
        if (strength > std::abs(m_lateralPeak))
            m_lateralPeak = lateral;
        m_otherPeak = std::max(m_otherPeak, otherStrength);
        return Event::None;
    }

    if (!m_armed) {
        if (strength < release)
            m_armed = true;
        return Event::None;
    }

    if (strength > m_config.threshold && timestampNs >= m_holdOffUntilNs) {
        m_inStroke = true;
        m_strokeStartNs = timestampNs;
        m_lateralPeak = lateral;
        m_otherPeak = otherStrength;
    }
    return Event::None;
}

void TapFilter::suppress(std::int64_t untilNs)
{
    if (untilNs > m_suppressedUntilNs)
        m_suppressedUntilNs = untilNs;
}

TapFilter::Event TapFilter::classify()
{
    if (std::abs(m_lateralPeak) < m_config.dominance * m_otherPeak)
        return Event::None;
    if (m_strokeStartNs < m_refractoryUntilNs || m_strokeStartNs < m_suppressedUntilNs)
        return Event::None;

    m_refractoryUntilNs = m_strokeStartNs + std::int64_t(m_config.refractoryMs) * NsPerMs;
    return m_lateralPeak > 0.0 ? Event::Left : Event::Right;
}

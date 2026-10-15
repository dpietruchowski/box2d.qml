#include "shakedetector.h"

#include <cmath>
#include <cstddef>

namespace {

constexpr double TwoPi = 6.283185307179586;
constexpr double NsPerSecond = 1e9;
constexpr std::int64_t NsPerMs = 1000000;

}

ShakeDetector::ShakeDetector(const ShakeDetectorConfig &config)
    : m_config(config)
{
}

const ShakeDetectorConfig &ShakeDetector::config() const
{
    return m_config;
}

std::optional<ShakeEvent> ShakeDetector::feed(std::int64_t timestampNs, double ax, double ay, double az)
{
    const std::array<double, 3> raw{ax, ay, az};
    if (!m_hasPrevious) {
        m_hasPrevious = true;
        m_lastTimestampNs = timestampNs;
        m_previous = raw;
        return std::nullopt;
    }
    if (timestampNs <= m_lastTimestampNs)
        return std::nullopt;

    const double dt = double(timestampNs - m_lastTimestampNs) / NsPerSecond;
    const double rc = 1.0 / (TwoPi * m_config.cutoffHz);
    const double alpha = rc / (rc + dt);
    m_lastTimestampNs = timestampNs;

    for (std::size_t i = 0; i < raw.size(); ++i)
        m_filtered[i] = alpha * (m_filtered[i] + raw[i] - m_previous[i]);
    m_previous = raw;

    const double x = m_filtered[0];
    const double y = m_filtered[1];
    const double magnitude = std::hypot(x, y);
    const std::int64_t gapNs = std::int64_t(m_config.gapMs) * NsPerMs;
    const std::int64_t minDurationNs = std::int64_t(m_config.minDurationMs) * NsPerMs;

    if (m_inCandidate && timestampNs - m_lastAboveNs > gapNs)
        m_inCandidate = false;

    if (magnitude > m_config.threshold) {
        if (!m_inCandidate) {
            m_inCandidate = true;
            m_candidateStartNs = timestampNs;
            m_peakMagnitude = 0.0;
        }
        m_lastAboveNs = timestampNs;
        if (magnitude > m_peakMagnitude) {
            m_peakMagnitude = magnitude;
            m_peakX = x;
            m_peakY = y;
        }
    }

    if (!m_inCandidate || m_lastAboveNs - m_candidateStartNs < minDurationNs)
        return std::nullopt;

    m_inCandidate = false;
    if (timestampNs < m_refractoryUntilNs)
        return std::nullopt;

    m_refractoryUntilNs = timestampNs + std::int64_t(m_config.refractoryMs) * NsPerMs;
    return ShakeEvent{m_peakX / m_peakMagnitude, m_peakY / m_peakMagnitude};
}

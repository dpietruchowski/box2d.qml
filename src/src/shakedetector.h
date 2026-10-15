#pragma once

#include <array>
#include <cstdint>
#include <optional>

struct ShakeDetectorConfig
{
    double threshold = 12.0;
    int minDurationMs = 60;
    int gapMs = 30;
    int refractoryMs = 800;
    double cutoffHz = 1.0;
};

struct ShakeEvent
{
    double dx = 0.0;
    double dy = 0.0;
};

class ShakeDetector
{
public:
    explicit ShakeDetector(const ShakeDetectorConfig &config = {});

    std::optional<ShakeEvent> feed(std::int64_t timestampNs, double ax, double ay, double az);
    const ShakeDetectorConfig &config() const;

private:
    ShakeDetectorConfig m_config;
    bool m_hasPrevious = false;
    std::int64_t m_lastTimestampNs = 0;
    std::array<double, 3> m_previous{};
    std::array<double, 3> m_filtered{};
    bool m_inCandidate = false;
    std::int64_t m_candidateStartNs = 0;
    std::int64_t m_lastAboveNs = 0;
    double m_peakMagnitude = 0.0;
    double m_peakX = 0.0;
    double m_peakY = 0.0;
    std::int64_t m_refractoryUntilNs = 0;
};

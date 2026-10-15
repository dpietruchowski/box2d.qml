#pragma once

#include <array>
#include <cstdint>

struct TapFilterConfig
{
    double threshold = 3.0;
    int refractoryMs = 150;
    int windowMs = 40;
    int holdOffMs = 80;
    double releaseRatio = 0.5;
    double dominance = 2.0;
    double cutoffHz = 5.0;
};

class TapFilter
{
public:
    enum class Event { None, Left, Right };

    explicit TapFilter(const TapFilterConfig &config = {});

    Event feed(std::int64_t timestampNs, double ax, double ay, double az);
    void suppress(std::int64_t untilNs);

private:
    Event classify();

    TapFilterConfig m_config;
    bool m_hasPrevious = false;
    std::int64_t m_lastTimestampNs = 0;
    std::array<double, 3> m_previous{};
    std::array<double, 3> m_filtered{};
    bool m_inStroke = false;
    bool m_armed = true;
    std::int64_t m_strokeStartNs = 0;
    double m_lateralPeak = 0.0;
    double m_otherPeak = 0.0;
    std::int64_t m_holdOffUntilNs = 0;
    std::int64_t m_refractoryUntilNs = 0;
    std::int64_t m_suppressedUntilNs = 0;
};

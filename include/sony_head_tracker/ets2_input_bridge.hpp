#pragma once

#include "sony_head_tracker/types.hpp"
#include <chrono>
#include <cstddef>
#include <span>

namespace sony {

struct Ets2HeadPose {
    float yaw{};
    float pitch{};
    float roll{};
    bool active{};
};

class Ets2PoseState {
public:
    using Clock = std::chrono::steady_clock;

    explicit Ets2PoseState(
        Clock::duration staleTimeout = std::chrono::milliseconds(500));

    [[nodiscard]] bool update(
        std::span<const std::byte> datagram,
        Clock::time_point receivedAt = Clock::now());

    [[nodiscard]] Ets2HeadPose snapshot(
        Clock::time_point now = Clock::now()) const;

    void recenter(Clock::time_point now = Clock::now());

private:
    Quaternion latestOrientation_{};
    Quaternion center_{};
    bool centered_{};
    bool resetFilter_{};
    Clock::duration staleTimeout_;
    Ets2HeadPose pose_{};
    Clock::time_point lastSample_{};
    bool hasSample_{};
};

} // namespace sony

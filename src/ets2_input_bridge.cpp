#include "sony_head_tracker/ets2_input_bridge.hpp"

#include "sony_head_tracker/math.hpp"
#include <numbers>
#include <algorithm>
#include <array>
#include <bit>
#include <cmath>
#include <cstring>

namespace sony {
namespace {

constexpr std::size_t kValueCount = 6;
constexpr std::size_t kPacketSize = kValueCount * sizeof(double);
constexpr double kDegreesAtFullScale = 180.0;
constexpr float kAxisMinimum = -1.0F;
constexpr float kAxisMaximum = 1.0F;
constexpr float kStabilizerDeadband = 0.2F / 180.0F;

float normalizedInput(const double degrees) {
    return static_cast<float>(degrees / kDegreesAtFullScale);
}

float stabilizedAbsoluteAxis(
    const float input,
    const float output,
    const float minimum,
    const float maximum) {
    const float delta = input - output;
    if (std::abs(delta) <= kStabilizerDeadband) {
        return output;
    }

    // Preserve the pre-anti-windup absolute mapping while retaining the
    // 0.2-degree noise stabilizer. Motion outside the output range is not
    // consumed, so the input must return inside the range before output moves.
    return std::clamp(
        input - std::copysign(kStabilizerDeadband, delta),
        minimum,
        maximum);
}

} // namespace

Ets2PoseState::Ets2PoseState(const Clock::duration staleTimeout)
    : staleTimeout_(staleTimeout) {}

bool Ets2PoseState::update(
    const std::span<const std::byte> datagram,
    const Clock::time_point receivedAt) {
    if constexpr (std::endian::native != std::endian::little) {
        return false;
    }

    if (datagram.size() != kPacketSize) {
        return false;
    }

    std::array<double, kValueCount> values{};
    std::memcpy(values.data(), datagram.data(), datagram.size());
    if (!std::all_of(values.begin(), values.end(), [](const double value) {
            return std::isfinite(value);
        })) {
        return false;
    }

    const double halfRadians = std::numbers::pi / 360.0;
    const auto cy = std::cos(values[3] * halfRadians), sy = std::sin(values[3] * halfRadians);
    const auto cp = std::cos(values[4] * halfRadians), sp = std::sin(values[4] * halfRadians);
    const auto cr = std::cos(values[5] * halfRadians), sr = std::sin(values[5] * halfRadians);
    latestOrientation_ = {cr*cp*cy + sr*sp*sy, sr*cp*cy - cr*sp*sy,
                          cr*sp*cy + sr*cp*sy, cr*cp*sy - sr*sp*cy};
    if (centered_) {
        const auto relative = quaternionToEulerDegrees(multiply(conjugate(center_), latestOrientation_));
        values[3] = relative.yaw;
        values[4] = relative.pitch;
        values[5] = relative.roll;
    }
    // Packet order is x, y, z, yaw, pitch, roll. Translation remains unused.
    const Ets2HeadPose input{
        normalizedInput(values[3]),
        normalizedInput(values[4]),
        normalizedInput(values[5]),
        true,
    };

    const bool resetStabilizer = resetFilter_ || !hasSample_ || receivedAt < lastSample_ ||
        receivedAt - lastSample_ > staleTimeout_;
    if (resetStabilizer) {
        pose_ = {
            std::clamp(input.yaw, kAxisMinimum, kAxisMaximum),
            std::clamp(input.pitch, kAxisMinimum, kAxisMaximum),
            std::clamp(input.roll, kAxisMinimum, kAxisMaximum),
            true,
        };
    } else {
        pose_.yaw = stabilizedAbsoluteAxis(
            input.yaw,
            pose_.yaw,
            kAxisMinimum,
            kAxisMaximum);
        pose_.pitch = stabilizedAbsoluteAxis(
            input.pitch,
            pose_.pitch,
            kAxisMinimum,
            kAxisMaximum);
        pose_.roll = stabilizedAbsoluteAxis(
            input.roll,
            pose_.roll,
            kAxisMinimum,
            kAxisMaximum);
        pose_.active = true;
    }
    resetFilter_ = false;
    lastSample_ = receivedAt;
    hasSample_ = true;
    return true;
}

void Ets2PoseState::recenter(const Clock::time_point now) {
    if (!snapshot(now).active) return;
    center_ = latestOrientation_;
    centered_ = true;
    resetFilter_ = true;
    pose_ = {0, 0, 0, true};
}

Ets2HeadPose Ets2PoseState::snapshot(const Clock::time_point now) const {
    if (!hasSample_ || now < lastSample_ || now - lastSample_ > staleTimeout_) {
        return {};
    }
    return pose_;
}

} // namespace sony

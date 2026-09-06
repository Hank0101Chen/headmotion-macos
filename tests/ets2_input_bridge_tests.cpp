#include "test_framework.hpp"
#include "sony_head_tracker/ets2_input_bridge.hpp"

#include <array>
#include <chrono>
#include <cstddef>
#include <cstring>
#include <limits>
#include <span>

using namespace sony;
using namespace std::chrono_literals;

namespace {

std::array<std::byte, 48> packet(const std::array<double, 6>& values) {
    std::array<std::byte, 48> bytes{};
    std::memcpy(bytes.data(), values.data(), bytes.size());
    return bytes;
}

} // namespace

TEST(ets2_pose_maps_degrees_to_normalized_absolute_axes) {
    Ets2PoseState state;
    const auto now = Ets2PoseState::Clock::time_point{1s};
    const auto bytes = packet({0.0, 0.0, 0.0, 90.0, -45.0, 18.0});

    CHECK(state.update(bytes, now));
    const auto pose = state.snapshot(now);
    CHECK(pose.active);
    CHECK_NEAR(pose.yaw, 0.5, 1e-6);
    CHECK_NEAR(pose.pitch, -0.25, 1e-6);
    CHECK_NEAR(pose.roll, 0.1, 1e-6);
}

TEST(ets2_pose_clamps_axes_to_device_range) {
    Ets2PoseState state;
    const auto now = Ets2PoseState::Clock::time_point{1s};
    const auto bytes = packet({0.0, 0.0, 0.0, 240.0, -200.0, 180.0});

    CHECK(state.update(bytes, now));
    const auto pose = state.snapshot(now);
    CHECK_NEAR(pose.yaw, 1.0, 1e-6);
    CHECK_NEAR(pose.pitch, -1.0, 1e-6);
    CHECK_NEAR(pose.roll, 1.0, 1e-6);
}

TEST(ets2_pose_rejects_truncated_and_non_finite_packets) {
    Ets2PoseState state;
    const auto now = Ets2PoseState::Clock::time_point{1s};
    const auto valid = packet({0.0, 0.0, 0.0, 1.0, 2.0, 3.0});
    const auto invalid = packet({0.0, 0.0, 0.0,
        std::numeric_limits<double>::quiet_NaN(), 2.0, 3.0});

    CHECK(!state.update(std::span(valid).first(47), now));
    CHECK(!state.update(invalid, now));
    CHECK(!state.snapshot(now).active);
}

TEST(ets2_pose_becomes_inactive_after_stale_timeout) {
    Ets2PoseState state{500ms};
    const auto received = Ets2PoseState::Clock::time_point{1s};
    const auto bytes = packet({0.0, 0.0, 0.0, 30.0, 20.0, 10.0});

    CHECK(state.update(bytes, received));
    CHECK(state.snapshot(received + 500ms).active);
    const auto stale = state.snapshot(received + 501ms);
    CHECK(!stale.active);
    CHECK_NEAR(stale.yaw, 0.0, 1e-6);
    CHECK_NEAR(stale.pitch, 0.0, 1e-6);
    CHECK_NEAR(stale.roll, 0.0, 1e-6);
}

TEST(ets2_pose_stabilizer_holds_sub_deadband_sensor_noise) {
    Ets2PoseState state;
    const auto start = Ets2PoseState::Clock::time_point{1s};
    const auto initial = packet({0.0, 0.0, 0.0, 30.0, -10.0, 5.0});
    const auto noise = packet({0.0, 0.0, 0.0, 30.1, -9.9, 4.9});

    CHECK(state.update(initial, start));
    const auto before = state.snapshot(start);
    CHECK(state.update(noise, start + 17ms));
    const auto after = state.snapshot(start + 17ms);
    CHECK_NEAR(after.yaw, before.yaw, 1e-7);
    CHECK_NEAR(after.pitch, before.pitch, 1e-7);
    CHECK_NEAR(after.roll, before.roll, 1e-7);
}

TEST(ets2_pose_stabilizer_follows_real_movement_with_soft_edge) {
    Ets2PoseState state;
    const auto start = Ets2PoseState::Clock::time_point{1s};
    const auto initial = packet({0.0, 0.0, 0.0, 0.0, 0.0, 0.0});
    const auto moved = packet({0.0, 0.0, 0.0, 10.0, -10.0, 5.0});

    CHECK(state.update(initial, start));
    for (int index = 1; index <= 40; ++index) {
        CHECK(state.update(moved, start + index * 17ms));
    }
    const auto pose = state.snapshot(start + 40 * 17ms);
    CHECK(pose.active);
    CHECK_NEAR(pose.yaw * 180.0, 9.8, 0.01);
    CHECK_NEAR(pose.pitch * 180.0, -9.8, 0.01);
    CHECK_NEAR(pose.roll * 180.0, 4.8, 0.01);
}

TEST(ets2_pose_absolute_mapping_keeps_upper_overshoot) {
    Ets2PoseState state;
    const auto start = Ets2PoseState::Clock::time_point{1s};

    CHECK(state.update(
        packet({0.0, 0.0, 0.0, 180.0, 0.0, 0.0}), start));
    CHECK(state.update(
        packet({0.0, 0.0, 0.0, 200.0, 0.0, 0.0}), start + 17ms));
    CHECK(state.update(
        packet({0.0, 0.0, 0.0, 240.0, 0.0, 0.0}), start + 34ms));
    CHECK_NEAR(state.snapshot(start + 34ms).yaw, 1.0, 1e-6);

    CHECK(state.update(
        packet({0.0, 0.0, 0.0, 239.0, 0.0, 0.0}), start + 51ms));
    CHECK_NEAR(state.snapshot(start + 51ms).yaw, 1.0, 1e-6);

    CHECK(state.update(
        packet({0.0, 0.0, 0.0, 179.0, 0.0, 0.0}), start + 68ms));
    CHECK_NEAR(state.snapshot(start + 68ms).yaw * 180.0, 179.2, 0.01);
}

TEST(ets2_pose_absolute_mapping_keeps_lower_overshoot) {
    Ets2PoseState state;
    const auto start = Ets2PoseState::Clock::time_point{1s};

    CHECK(state.update(
        packet({0.0, 0.0, 0.0, -180.0, 0.0, 0.0}), start));
    CHECK(state.update(
        packet({0.0, 0.0, 0.0, -220.0, 0.0, 0.0}), start + 17ms));
    CHECK(state.update(
        packet({0.0, 0.0, 0.0, -240.0, 0.0, 0.0}), start + 34ms));
    CHECK_NEAR(state.snapshot(start + 34ms).yaw, -1.0, 1e-6);

    CHECK(state.update(
        packet({0.0, 0.0, 0.0, -239.0, 0.0, 0.0}), start + 51ms));
    CHECK_NEAR(state.snapshot(start + 51ms).yaw, -1.0, 1e-6);

    CHECK(state.update(
        packet({0.0, 0.0, 0.0, -179.0, 0.0, 0.0}), start + 68ms));
    CHECK_NEAR(state.snapshot(start + 68ms).yaw * 180.0, -179.2, 0.01);
}

TEST(ets2_pose_absolute_mapping_follows_euler_wrap) {
    Ets2PoseState state;
    const auto start = Ets2PoseState::Clock::time_point{1s};

    CHECK(state.update(
        packet({0.0, 0.0, 0.0, 179.0, 0.0, 0.0}), start));
    CHECK(state.update(
        packet({0.0, 0.0, 0.0, -179.0, 0.0, 0.0}), start + 17ms));
    CHECK_NEAR(state.snapshot(start + 17ms).yaw * 180.0, -178.8, 0.01);
}

TEST(ets2_pose_stabilizer_resets_after_stale_reconnect) {
    Ets2PoseState state{500ms};
    const auto start = Ets2PoseState::Clock::time_point{1s};
    const auto initial = packet({0.0, 0.0, 0.0, 20.0, 10.0, 5.0});
    const auto reconnected = packet({0.0, 0.0, 0.0, -30.0, -15.0, -6.0});

    CHECK(state.update(initial, start));
    CHECK(state.update(reconnected, start + 1s));
    const auto pose = state.snapshot(start + 1s);
    CHECK_NEAR(pose.yaw * 180.0, -30.0, 1e-5);
    CHECK_NEAR(pose.pitch * 180.0, -15.0, 1e-5);
    CHECK_NEAR(pose.roll * 180.0, -6.0, 1e-5);
}

TEST(recenter_zeroes_combined_rotation_and_is_repeatable) {
    Ets2PoseState state;
    const auto now = Ets2PoseState::Clock::time_point{1s};
    const auto pose = packet({0, 0, 0, 70, 25, -20});
    CHECK(state.update(pose, now));
    state.recenter(now);
    CHECK(state.update(pose, now + 10ms));
    CHECK_NEAR(state.snapshot(now + 10ms).yaw, 0, 1e-6);
    CHECK_NEAR(state.snapshot(now + 10ms).pitch, 0, 1e-6);
    CHECK_NEAR(state.snapshot(now + 10ms).roll, 0, 1e-6);
    state.recenter(now + 10ms);
    CHECK(state.update(pose, now + 20ms));
    CHECK_NEAR(state.snapshot(now + 20ms).yaw, 0, 1e-6);
}

TEST(recenter_handles_yaw_wrap_without_camera_jump) {
    Ets2PoseState state;
    const auto now = Ets2PoseState::Clock::time_point{1s};
    CHECK(state.update(packet({0, 0, 0, 179, 0, 0}), now));
    state.recenter(now);
    CHECK(state.update(packet({0, 0, 0, -179, 0, 0}), now + 10ms));
    CHECK_NEAR(state.snapshot(now + 10ms).yaw * 180, 2, 1e-5);
}

TEST(recenter_ignores_missing_or_stale_tracking) {
    Ets2PoseState state;
    const auto now = Ets2PoseState::Clock::time_point{1s};
    state.recenter(now);
    CHECK(state.update(packet({0, 0, 0, 90, 0, 0}), now));
    state.recenter(now + 1s);
    CHECK(!state.snapshot(now + 1s).active);
    CHECK(state.update(packet({0, 0, 0, 90, 0, 0}), now + 2s));
    CHECK_NEAR(state.snapshot(now + 2s).yaw, 0.5, 1e-6);
}

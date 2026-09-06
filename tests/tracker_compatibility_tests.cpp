#include "test_framework.hpp"
#include "sony_head_tracker/ets2_input_bridge.hpp"
#include "sony_head_tracker/protocol.hpp"
#include <span>

TEST(original_tracker_output_is_accepted_by_standalone_plugin) {
    sony::MotionSample sample{};
    sample.euler.yaw = 90.0;
    sample.euler.pitch = -45.0;
    sample.euler.roll = 18.0;
    const auto packet = sony::toOpenTrackPose(sample);
    sony::Ets2PoseState receiver;
    CHECK(receiver.update(std::as_bytes(std::span(packet))));
    const auto pose = receiver.snapshot();
    CHECK(pose.active);
    CHECK_NEAR(pose.yaw, 0.5, 1e-6);
    CHECK_NEAR(pose.pitch, -0.25, 1e-6);
    CHECK_NEAR(pose.roll, 0.1, 1e-6);
}

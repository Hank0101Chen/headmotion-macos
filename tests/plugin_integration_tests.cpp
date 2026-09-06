#include "test_framework.hpp"
#include <thread>
#include "../src/ets2/ets2_input_plugin.cpp"

namespace {
scs_input_device_t registered{};
SCSAPI_RESULT captureDevice(const scs_input_device_t* device) {
    registered = *device;
    return SCS_RESULT_ok;
}
void sendPacket(int fd, uint16_t port, const void* data, size_t count) {
    sockaddr_in address{};
    address.sin_family = AF_INET;
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    address.sin_port = htons(port);
    CHECK(sendto(fd, data, count, 0, reinterpret_cast<sockaddr*>(&address), sizeof(address))
          == static_cast<ssize_t>(count));
}
float nextFrameYaw() {
    scs_input_event_t event{};
    CHECK(registered.input_event_callback(&event, SCS_INPUT_EVENT_CALLBACK_FLAG_first_in_frame,
          nullptr) == SCS_RESULT_ok);
    return event.value_float.value;
}
void expectYaw(float expected) {
    const auto deadline = std::chrono::steady_clock::now() + std::chrono::seconds(1);
    float actual{};
    do {
        actual = nextFrameYaw();
        if (std::abs(actual - expected) < 1e-6) break;
        std::this_thread::sleep_for(std::chrono::milliseconds(1));
    } while (std::chrono::steady_clock::now() < deadline);
    CHECK_NEAR(actual, expected, 1e-6);
}
}
TEST(plugin_receives_udp_pose_and_external_recenter) {
    scs_input_init_params_v100_t params{};
    params.common.game_id = SCS_GAME_ID_EUT2;
    params.register_device = captureDevice;
    const auto result = scs_input_init(SCS_INPUT_VERSION_1_00, &params);
    CHECK(result == SCS_RESULT_ok);
    if (result != SCS_RESULT_ok) return; // Do not interfere with an existing receiver.
    const int fd = socket(AF_INET, SOCK_DGRAM, 0);
    const std::array<double, 6> pose{0, 0, 0, 90, -20, 10};
    sendPacket(fd, 4242, pose.data(), sizeof(pose));
    expectYaw(0.5);
    const char invalid[] = "not a recenter command";
    sendPacket(fd, sony::kControlPort, invalid, sizeof(invalid));
    expectYaw(0.5);
    sendPacket(fd, sony::kControlPort, sony::kRecenterCommand.data(), sony::kRecenterCommand.size());
    expectYaw(0);
    sendPacket(fd, 4242, pose.data(), sizeof(pose));
    expectYaw(0);
    close(fd);
    scs_input_shutdown();
}

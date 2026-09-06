#include "sony_head_tracker/ets2_input_bridge.hpp"
#include "sony_head_tracker/control.hpp"

#include "eurotrucks2/scssdk_eut2.h"
#include "eurotrucks2/scssdk_input_eut2.h"
#include "scssdk_input.h"

#include <arpa/inet.h>
#include <cerrno>
#include <cstddef>
#include <cstring>
#include <fcntl.h>
#include <netinet/in.h>
#include <span>
#include <sys/socket.h>
#include <unistd.h>

#include <array>
#include <cstdio>

namespace {

constexpr uint16_t kInputPort = 4242;
constexpr std::size_t kInputCount = 4;

enum InputIndex : scs_u32_t {
    kYaw = 0,
    kPitch = 1,
    kRoll = 2,
    kActive = 3,
};

struct PluginState {
    int socket{-1};
    int controlSocket{-1};
    sony::Ets2PoseState pose{};
    sony::Ets2HeadPose framePose{};
    scs_u32_t nextInput{};
    scs_log_t log{};
};

PluginState gState;

void logMessage(const scs_log_type_t type, const char* const message) {
    if (gState.log) {
        gState.log(type, message);
    }
}

void closeSocket() {
    if (gState.controlSocket >= 0) { close(gState.controlSocket); gState.controlSocket = -1; }
    if (gState.socket >= 0) {
        close(gState.socket);
        gState.socket = -1;
    }
}

bool openSocket() {
    closeSocket();

    const int socketFd = socket(AF_INET, SOCK_DGRAM, 0);
    if (socketFd < 0) {
        logMessage(SCS_LOG_TYPE_error, "Sony Head Tracker: unable to create UDP socket");
        return false;
    }

    const int flags = fcntl(socketFd, F_GETFL, 0);
    if (flags < 0 || fcntl(socketFd, F_SETFL, flags | O_NONBLOCK) < 0) {
        close(socketFd);
        logMessage(SCS_LOG_TYPE_error, "Sony Head Tracker: unable to make UDP socket non-blocking");
        return false;
    }

    sockaddr_in address{};
    address.sin_family = AF_INET;
    address.sin_port = htons(kInputPort);
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (bind(socketFd, reinterpret_cast<const sockaddr*>(&address), sizeof(address)) != 0) {
        char message[192]{};
        std::snprintf(
            message,
            sizeof(message),
            "Sony Head Tracker: unable to bind UDP 127.0.0.1:%u (%s). Stop any other receiver using this port.",
            static_cast<unsigned>(kInputPort),
            std::strerror(errno));
        close(socketFd);
        logMessage(SCS_LOG_TYPE_error, message);
        return false;
    }

    gState.socket = socketFd;
    gState.controlSocket = socket(AF_INET, SOCK_DGRAM, 0);
    const int controlFlags = fcntl(gState.controlSocket, F_GETFL, 0);
    address.sin_port = htons(sony::kControlPort);
    if (gState.controlSocket < 0 || controlFlags < 0 ||
        fcntl(gState.controlSocket, F_SETFL, controlFlags | O_NONBLOCK) < 0 ||
        bind(gState.controlSocket, reinterpret_cast<const sockaddr*>(&address), sizeof(address)) != 0) {
        logMessage(SCS_LOG_TYPE_error, "Sony Head Tracker: cannot bind recenter control port 4244");
        closeSocket();
        return false;
    }
    return true;
}

void receiveNewestPose() {
    std::array<std::byte, 256> buffer{};
    for (int count = 0; count < 4096; ++count) {
        const ssize_t size = recv(gState.socket, buffer.data(), buffer.size(), 0);
        if (size < 0) {
            if (errno != EAGAIN && errno != EWOULDBLOCK) {
                logMessage(SCS_LOG_TYPE_warning, "Sony Head Tracker: UDP receive failed; retaining the stale timeout safeguard");
            }
            break;
        }
        if (size == 0) {
            break;
        }

        (void)gState.pose.update(
            std::span<const std::byte>(buffer.data(), static_cast<std::size_t>(size)));
    }
    // Commands are processed after fresh poses, on the game's input callback thread.
    for (int count = 0; count < 64; ++count) {
        const auto size = recv(gState.controlSocket, buffer.data(), buffer.size(), 0);
        if (size < 0) break;
        if (size == static_cast<ssize_t>(sony::kRecenterCommand.size()) &&
            std::memcmp(buffer.data(), sony::kRecenterCommand.data(), size) == 0) {
            gState.pose.recenter();
        }
    }
    gState.framePose = gState.pose.snapshot();
}

SCSAPI_VOID inputActiveCallback(
    const scs_u8_t active,
    const scs_context_t /* context */) {
    logMessage(
        SCS_LOG_TYPE_message,
        active ? "Sony Head Tracker input activated" : "Sony Head Tracker input deactivated");
}

SCSAPI_RESULT inputEventCallback(
    scs_input_event_t* const event,
    const scs_u32_t flags,
    const scs_context_t /* context */) {
    if (flags & SCS_INPUT_EVENT_CALLBACK_FLAG_first_in_frame) {
        receiveNewestPose();
        gState.nextInput = 0;
    }

    if (gState.nextInput >= kInputCount) {
        return SCS_RESULT_not_found;
    }

    event->input_index = gState.nextInput;
    switch (gState.nextInput) {
    case kYaw:
        event->value_float.value = gState.framePose.yaw;
        break;
    case kPitch:
        event->value_float.value = gState.framePose.pitch;
        break;
    case kRoll:
        event->value_float.value = gState.framePose.roll;
        break;
    case kActive:
        event->value_bool.value = gState.framePose.active ? 1 : 0;
        break;
    default:
        return SCS_RESULT_not_found;
    }

    ++gState.nextInput;
    return SCS_RESULT_ok;
}

} // namespace

SCSAPI_RESULT scs_input_init(
    const scs_u32_t version,
    const scs_input_init_params_t* const params) {
    if (version != SCS_INPUT_VERSION_1_00) {
        return SCS_RESULT_unsupported;
    }

    const auto* const init = static_cast<const scs_input_init_params_v100_t*>(params);
    gState.log = init->common.log;

    if (std::strcmp(init->common.game_id, SCS_GAME_ID_EUT2) != 0) {
        logMessage(SCS_LOG_TYPE_error, "Sony Head Tracker input supports Euro Truck Simulator 2 only");
        return SCS_RESULT_unsupported;
    }
    if (!openSocket()) {
        return SCS_RESULT_generic_error;
    }

    const scs_input_device_input_t inputs[] = {
        {"yaw", "Head Yaw", SCS_VALUE_TYPE_float, 0},
        {"pitch", "Head Pitch", SCS_VALUE_TYPE_float, 0},
        {"roll", "Head Roll", SCS_VALUE_TYPE_float, 0},
        {"active", "Tracker Active", SCS_VALUE_TYPE_bool, 0},
    };

    scs_input_device_t device{};
    device.name = "sony_head_tracker";
    device.display_name = "Sony Head Tracker";
    device.type = SCS_INPUT_DEVICE_TYPE_generic;
    device.input_count = static_cast<scs_u32_t>(kInputCount);
    device.inputs = inputs;
    device.callback_context = &gState;
    device.input_active_callback = inputActiveCallback;
    device.input_event_callback = inputEventCallback;

    const scs_result_t result = init->register_device(&device);
    if (result != SCS_RESULT_ok) {
        closeSocket();
        logMessage(SCS_LOG_TYPE_error, "Sony Head Tracker: ETS2 rejected input device registration");
        return result;
    }

    logMessage(SCS_LOG_TYPE_message, "Sony Head Tracker: absolute input device registered with anti-windup disabled on UDP 127.0.0.1:4242");
    return SCS_RESULT_ok;
}

SCSAPI_VOID scs_input_shutdown(void) {
    closeSocket();
    gState = {};
}

__attribute__((destructor)) static void unloadPlugin() {
    closeSocket();
}

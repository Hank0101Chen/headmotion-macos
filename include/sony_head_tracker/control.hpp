#pragma once
#include <cstdint>
#include <string_view>
namespace sony {
inline constexpr uint16_t kControlPort = 4244;
inline constexpr std::string_view kRecenterCommand = "SHT_RECENTER_V1";
}

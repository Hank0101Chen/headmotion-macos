cmake_minimum_required(VERSION 3.25)
set(CMAKE_OSX_DEPLOYMENT_TARGET "14.0")
project(headmotion LANGUAGES CXX OBJCXX)
set(CMAKE_OBJCXX_STANDARD 20)
if(NOT APPLE)
    message(FATAL_ERROR "HeadMotion supports macOS only")
endif()
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
include(CTest)
# Old deployments can still rebuild the standalone bridge. The app does not use it.
option(BUILD_LEGACY_ETS2 "Build the pre-0.3 ETS2 input plugin and its tests" OFF)
if(BUILD_LEGACY_ETS2)
    add_library(sony_head_tracker_ets2 MODULE
        src/ets2/ets2_input_plugin.cpp src/ets2_input_bridge.cpp src/math.cpp)
    target_include_directories(sony_head_tracker_ets2 PRIVATE
        include third_party/scs-sdk-1.14/include)
    target_compile_options(sony_head_tracker_ets2 PRIVATE -Wall -Wextra -Wpedantic)
    set_target_properties(sony_head_tracker_ets2 PROPERTIES
        PREFIX "" SUFFIX ".dylib" OSX_ARCHITECTURES "x86_64"
        OSX_DEPLOYMENT_TARGET "10.13")
    if(BUILD_TESTING)
        add_executable(plugin_integration_tests tests/test_main.cpp tests/plugin_integration_tests.cpp
            src/ets2_input_bridge.cpp src/math.cpp)
        target_include_directories(plugin_integration_tests PRIVATE include third_party/scs-sdk-1.14/include)
        set_target_properties(plugin_integration_tests PROPERTIES OSX_ARCHITECTURES "x86_64")
        add_test(NAME plugin-integration COMMAND plugin_integration_tests)
        set_tests_properties(plugin-integration PROPERTIES RUN_SERIAL TRUE)
        add_executable(ets2_bridge_tests tests/test_main.cpp
            tests/ets2_input_bridge_tests.cpp src/ets2_input_bridge.cpp src/math.cpp)
        target_include_directories(ets2_bridge_tests PRIVATE include)
        add_test(NAME profile-install-roundtrip COMMAND bash "${CMAKE_CURRENT_SOURCE_DIR}/tests/profile_test.sh")
        add_test(NAME ets2-bridge COMMAND ets2_bridge_tests)

        target_sources(ets2_bridge_tests PRIVATE tests/tracker_compatibility_tests.cpp src/protocol.cpp)
    endif()
endif()

if(BUILD_TESTING)
    add_executable(tracker_tests tests/test_main.cpp tests/c_api_tests.cpp
        tests/macos_persistence_tests.cpp tests/math_tests.cpp tests/config_tests.cpp
        tests/orientation_tests.cpp tests/protocol_tests.cpp tests/descriptor_tests.cpp
        tests/diagnostics_tests.cpp tests/macos_support_tests.cpp
        src/math.cpp src/app_config.cpp src/diagnostics.cpp src/hid_descriptor.cpp
        src/orientation.cpp src/protocol.cpp macos/Bridge/sony_head_tracker_c.mm
        src/macos/app_config_store_macos.cpp src/macos/audio_wake_macos.cpp
        src/macos/bluetooth_recovery_macos.mm src/macos/hid_backend_macos.cpp
        src/macos/logger_macos.cpp src/macos/output_udp_posix.cpp)
    target_include_directories(tracker_tests PRIVATE include macos/Bridge)
    target_link_libraries(tracker_tests PRIVATE "-framework AudioToolbox" "-framework AudioUnit"
        "-framework CoreAudio" "-framework CoreFoundation" "-framework Foundation"
        "-framework IOBluetooth" "-framework IOKit")
    add_test(NAME tracker COMMAND tracker_tests)
endif()

cmake_minimum_required(VERSION 3.25)
project(sony_head_tracker_ets2 LANGUAGES CXX OBJCXX)
if(NOT APPLE)
    message(FATAL_ERROR "This plugin supports macOS only")
endif()
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
add_library(sony_head_tracker_ets2 MODULE
    src/ets2/ets2_input_plugin.cpp src/ets2_input_bridge.cpp src/math.cpp)
target_include_directories(sony_head_tracker_ets2 PRIVATE
    include third_party/scs-sdk-1.14/include)
target_compile_options(sony_head_tracker_ets2 PRIVATE -Wall -Wextra -Wpedantic)
set_target_properties(sony_head_tracker_ets2 PROPERTIES
    PREFIX "" SUFFIX ".dylib" OSX_ARCHITECTURES "x86_64"
    OSX_DEPLOYMENT_TARGET "10.13")
include(CTest)
if(BUILD_TESTING)
    add_executable(plugin_integration_tests tests/test_main.cpp tests/plugin_integration_tests.cpp
        src/ets2_input_bridge.cpp src/math.cpp)
    target_include_directories(plugin_integration_tests PRIVATE include third_party/scs-sdk-1.14/include)
    set_target_properties(plugin_integration_tests PROPERTIES OSX_ARCHITECTURES "x86_64")
    add_test(NAME plugin-integration COMMAND plugin_integration_tests)
    set_tests_properties(plugin-integration PROPERTIES RUN_SERIAL TRUE)
endif()
if(BUILD_TESTING)
    add_executable(ets2_bridge_tests tests/test_main.cpp
        tests/ets2_input_bridge_tests.cpp src/ets2_input_bridge.cpp src/math.cpp)
    target_include_directories(ets2_bridge_tests PRIVATE include)
    add_test(NAME profile-install-roundtrip COMMAND bash "${CMAKE_CURRENT_SOURCE_DIR}/tests/profile_test.sh")
    add_test(NAME ets2-bridge COMMAND ets2_bridge_tests)
    set(SHT_TRACKER_SOURCE "" CACHE PATH "Optional tracker source for protocol compatibility tests")
    if(SHT_TRACKER_SOURCE)
        target_sources(ets2_bridge_tests PRIVATE tests/tracker_compatibility_tests.cpp
            "${SHT_TRACKER_SOURCE}/src/protocol.cpp")
        target_include_directories(ets2_bridge_tests PRIVATE "${SHT_TRACKER_SOURCE}/include")
    endif()
endif()

add_executable(ETS2Companion MACOSX_BUNDLE src/companion/main.mm)
target_include_directories(ETS2Companion PRIVATE include)
target_compile_options(ETS2Companion PRIVATE -fobjc-arc -Wall -Wextra)
target_link_libraries(ETS2Companion PRIVATE "-framework Cocoa" "-framework Carbon")
set_target_properties(ETS2Companion PROPERTIES
    OBJCXX_STANDARD 20 OBJCXX_STANDARD_REQUIRED YES
    OSX_ARCHITECTURES "arm64;x86_64" OSX_DEPLOYMENT_TARGET "14.0"
    MACOSX_BUNDLE_INFO_PLIST "${CMAKE_CURRENT_SOURCE_DIR}/src/companion/Info.plist")

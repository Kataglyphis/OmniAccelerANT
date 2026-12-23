cmake_minimum_required(VERSION 3.14)
project(runner LANGUAGES CXX)

# Define the application target. To change its name, change BINARY_NAME in the
# top-level CMakeLists.txt, not the value here, or `flutter run` will no longer
# work.
#
# Any new source files that you add to the application should be added here.
add_executable(
  ${BINARY_NAME} WIN32
  "flutter_window.cpp"
  "main.cpp"
  "utils.cpp"
  "win32_window.cpp"
  "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc"
  "Runner.rc"
  "runner.exe.manifest")

# Apply the standard set of build settings. This can be removed for applications
# that need different build settings.
apply_standard_settings(${BINARY_NAME})

include("${CMAKE_CURRENT_SOURCE_DIR}/ort_device.cmake")
omni_windows_ort_device(_ort_device "${CMAKE_SOURCE_DIR}/../third_party/OxidANT")
# auto leaves the device to the core; cpu pins it without marking a GPU package.
if(NOT
   _ort_device
   STREQUAL
   "auto")
  target_compile_definitions(${BINARY_NAME} PRIVATE "OMNI_WINDOWS_ORT_DEVICE=L\"${_ort_device}\"")
endif()
if(_ort_device MATCHES "^(cuda|directml)$")
  target_compile_definitions(${BINARY_NAME}
                             PRIVATE "OMNI_WINDOWS_ORT_MARKER=\"OMNI_ACCELERANT_GPU_VARIANT_${_ort_device}_V1\"")
endif()

# Add preprocessor definitions for the build version.
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION=\"${FLUTTER_VERSION}\"")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MAJOR=${FLUTTER_VERSION_MAJOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MINOR=${FLUTTER_VERSION_MINOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_PATCH=${FLUTTER_VERSION_PATCH}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_BUILD=${FLUTTER_VERSION_BUILD}")

# Disable Windows macros that collide with C++ standard library functions.
target_compile_definitions(${BINARY_NAME} PRIVATE "NOMINMAX")

# Add dependency libraries and include directories. Add any application-specific
# dependencies here.
target_link_libraries(${BINARY_NAME} PRIVATE flutter flutter_wrapper_app)
target_link_libraries(${BINARY_NAME} PRIVATE "dwmapi.lib")
target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}")

# The hub's hardening, as the plugin has it: Windows checks indirect calls only when the program itself has CFG.
include("${CMAKE_SOURCE_DIR}/../third_party/ANTfrastructure/cmake/Hardening.cmake")
add_library(omni_hardening INTERFACE)
myproject_enable_hardening(omni_hardening OFF FALSE)
# No shadow stack until the app has started on a CET-capable machine (owner D8).
get_target_property(_hardening_link_options omni_hardening INTERFACE_LINK_OPTIONS)
list(REMOVE_ITEM _hardening_link_options /CETCOMPAT)
set_property(TARGET omni_hardening PROPERTY INTERFACE_LINK_OPTIONS "${_hardening_link_options}")
target_link_libraries(${BINARY_NAME} PRIVATE "$<$<NOT:$<CONFIG:Debug>>:omni_hardening>")

# Run the Flutter tool portions of the build. This must not be removed.
add_dependencies(${BINARY_NAME} flutter_assemble)

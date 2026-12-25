cmake_minimum_required(VERSION 3.10)

# Project-level configuration.
set(PROJECT_NAME "oxidant")
project(${PROJECT_NAME} LANGUAGES CXX)

# REALPATH: the kernel resolves the ephemeral symlink before "..", so a count from it overshoots (AGENTS.md § 4).
get_filename_component(MANIFEST_ABS "${CMAKE_SOURCE_DIR}/../third_party/OxidANT" ABSOLUTE)
get_filename_component(PLUGIN_LINUX_REAL "${CMAKE_CURRENT_SOURCE_DIR}" REALPATH)
file(
  RELATIVE_PATH
  MANIFEST_REL
  "${PLUGIN_LINUX_REAL}"
  "${MANIFEST_ABS}")

# A GPU package's core starts on this device and takes no other but the CPU; the CPU package's takes any.
include("${CMAKE_CURRENT_SOURCE_DIR}/ort-device.cmake")
omni_linux_ort_device(_ort_provider "${MANIFEST_ABS}")
set(_package_device "${_ort_provider}")
if(_package_device STREQUAL "cpu")
  set(_package_device "")
endif()
set(CARGOKIT_EXTRA_ENV "KATAGLYPHIS_PACKAGE_ORT_DEVICE=${_package_device}")

include("../cargokit/cmake/cargokit.cmake")
apply_cargokit(
  ${PROJECT_NAME}
  "${MANIFEST_REL}"
  oxidant
  "")

# ort dlopens ORT, so no ELF dependency bundles it. See docs/source/camera-native.md § Relocatable Linux bundles
set(oxidant_extra_bundled_libraries "")
if(DEFINED ENV{ORT_LIB_LOCATION}
   AND NOT
       "$ENV{ORT_LIB_LOCATION}"
       STREQUAL
       "")
  set(ORT_CHAIN_LIB_DIR "$ENV{ORT_LIB_LOCATION}")
else()
  set(ORT_CHAIN_LIB_DIR "/usr/local/lib/onnxruntime-cpu/lib")
endif()
unset(ONNXRUNTIME_LIB CACHE)
find_library(
  ONNXRUNTIME_LIB
  NAMES onnxruntime
  PATHS "${ORT_CHAIN_LIB_DIR}"
  NO_DEFAULT_PATH)
if(NOT ONNXRUNTIME_LIB)
  message(
    FATAL_ERROR
      "The chain-built libonnxruntime.so is not in ${ORT_CHAIN_LIB_DIR}. Build inside the family image; no other ONNX Runtime may be bundled."
  )
endif()
# The real file: install(FILES) on the distro symlink would copy a link that dangles in the bundle.
get_filename_component(ONNXRUNTIME_REAL "${ONNXRUNTIME_LIB}" REALPATH)
# ORT embeds its source path via __FILE__, so a foreign ORT that ORT_LIB_LOCATION names is refused.
file(
  STRINGS "${ONNXRUNTIME_REAL}" _ort_chain_hit
  LIMIT_COUNT 1
  REGEX "/opt/onnxruntime/onnxruntime/core/")
if(NOT _ort_chain_hit)
  message(
    FATAL_ERROR
      "${ONNXRUNTIME_REAL} is not the family's chain-built ONNX Runtime (no /opt/onnxruntime/onnxruntime/core/ source path in it). ORT_LIB_LOCATION may only name the image's chain build."
  )
endif()
# The bare soname alone: ort dlopens it, and no ELF in the bundle needs .so.1 since the plugin left AccelerANTgine.
set(_ort_staged "${CMAKE_CURRENT_BINARY_DIR}/libonnxruntime.so")
configure_file("${ONNXRUNTIME_REAL}" "${_ort_staged}" COPYONLY)
list(APPEND oxidant_extra_bundled_libraries "${_ort_staged}")
message(STATUS "Bundling ONNX Runtime: ${ONNXRUNTIME_REAL}")

# OxidANT dlopens GenAI beside liboxidant.so after loading the chain ORT; llguidance is linked into it.
if(DEFINED ENV{ONNX_GENAI_ROOT}
   AND NOT
       "$ENV{ONNX_GENAI_ROOT}"
       STREQUAL
       "")
  set(GENAI_CHAIN_LIB "$ENV{ONNX_GENAI_ROOT}/lib/libonnxruntime-genai.so")
else()
  set(GENAI_CHAIN_LIB "/usr/local/lib/onnxruntime-genai/lib/libonnxruntime-genai.so")
endif()
if(NOT EXISTS "${GENAI_CHAIN_LIB}")
  message(FATAL_ERROR "The chain-built GenAI is not at ${GENAI_CHAIN_LIB}. Build inside the family image.")
endif()
file(
  STRINGS "${GENAI_CHAIN_LIB}" _genai_chain_hit
  LIMIT_COUNT 1
  REGEX "/opt/onnxruntime-genai/build/")
if(NOT _genai_chain_hit)
  message(
    FATAL_ERROR
      "${GENAI_CHAIN_LIB} is not the family's chain-built GenAI (no /opt/onnxruntime-genai/build/ path in it).")
endif()
set(_genai_staged "${CMAKE_CURRENT_BINARY_DIR}/libonnxruntime-genai.so")
configure_file("${GENAI_CHAIN_LIB}" "${_genai_staged}" COPYONLY)
list(APPEND oxidant_extra_bundled_libraries "${_genai_staged}")
message(STATUS "Bundling ONNX Runtime GenAI: ${GENAI_CHAIN_LIB}")

# GPU modules are loaded by ORT at runtime and are not visible to the ELF dependency walk.
get_filename_component(_ort_hub_dir "${CMAKE_SOURCE_DIR}/../third_party/ANTfrastructure" ABSOLUTE)
omni_linux_ort_modules(
  _ort_modules
  "${_ort_provider}"
  "${ORT_CHAIN_LIB_DIR}"
  "${_ort_hub_dir}")
# GenAI dlopens its CUDA half from beside itself.
if(_ort_provider STREQUAL "cuda")
  get_filename_component(_genai_dir "${GENAI_CHAIN_LIB}" DIRECTORY)
  list(APPEND _ort_modules "${_genai_dir}/libonnxruntime-genai-cuda.so")
endif()
foreach(_ort_source IN LISTS _ort_modules)
  if(NOT EXISTS "${_ort_source}" OR IS_DIRECTORY "${_ort_source}")
    message(FATAL_ERROR "${_ort_provider} ONNX Runtime provider is missing ${_ort_source}")
  endif()
  get_filename_component(_ort_name "${_ort_source}" NAME)
  set(_ort_staged "${CMAKE_CURRENT_BINARY_DIR}/${_ort_name}")
  configure_file("${_ort_source}" "${_ort_staged}" COPYONLY)
  list(APPEND oxidant_extra_bundled_libraries "${_ort_staged}")
endforeach()

# Absolute paths of the libraries bundled with the plugin.
set(oxidant_bundled_libraries
    "${${PROJECT_NAME}_cargokit_lib}" ${oxidant_extra_bundled_libraries}
    PARENT_SCOPE)
